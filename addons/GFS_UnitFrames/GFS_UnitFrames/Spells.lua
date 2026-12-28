-- The player's class and spellbook.
local _, ns = ...
local Try = ns.Try

local Spells = {}
ns.Spells = Spells

-- The clicks, in the order of the settings page: the key saved, and the button's number in the
-- game's secure attributes.
Spells.CLICKS = { { key = "left", n = 1 }, { key = "middle", n = 3 }, { key = "right", n = 2 } }

function Spells.Name(id) return id and Try(C_Spell.GetSpellName, id) or nil end
function Spells.Texture(id) return Try(C_Spell.GetSpellTexture, id) end

-- pet: looks in the pet's spellbook.
function Spells.Known(id, pet)
  return Try(C_SpellBook.IsSpellKnown, id, pet and Enum.SpellBookSpellBank.Pet or nil) == true
end

-- The first spell of ids that is known, nil for none.
function Spells.FirstKnown(ids, pet)
  for _, id in ipairs(ids) do
    if Spells.Known(id, pet) then return id end
  end
end

-- What the player's class does for its allies, see Classes.lua.
function Spells.Class()
  local _, class = Try(UnitClass, "player")
  return ns.Classes[class] or {}
end

-- Calls add(spellID, name, rank text) for every spell of the player's spellbook, those inside
-- flyouts included.
local function eachSpell(add)
  local book, bank, types = C_SpellBook, Enum.SpellBookSpellBank.Player, Enum.SpellBookItemType
  for line = 1, Try(book.GetNumSpellBookSkillLines) or 0 do
    local info = Try(book.GetSpellBookSkillLineInfo, line)
    if info and not info.offSpecID then
      for slot = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
        local item = Try(book.GetSpellBookItemInfo, slot, bank)
        if item and item.itemType == types.Spell and not item.isPassive then
          add(item.spellID or item.actionID, item.name, item.subName)
        elseif item and item.itemType == types.Flyout then
          local _, _, count = Try(GetFlyoutInfo, item.actionID)
          for i = 1, count or 0 do
            local id, _, isKnown, name = Try(GetFlyoutSlotInfo, item.actionID, i)
            if id and isKnown then add(id, name or Spells.Name(id), Try(C_Spell.GetSpellSubtext, id)) end
          end
        end
      end
    end
  end
end

-- Names, not IDs: one covers every rank.
local function addNames(set, ids)
  for _, id in ipairs(ids or {}) do
    local name = Spells.Name(id)
    if name then set[name] = true end
  end
end

-- The names of the spells left out of the clicks on the bars: the pet's, and those that have their
-- own button, the dispels, the buffs and the focus frame's.
local function excluded()
  local set, class = {}, Spells.Class()
  addNames(set, ns.PET_ONLY)
  for _, dispel in pairs(class.dispels or {}) do addNames(set, dispel.spells) end
  addNames(set, class.focus and class.focus.ids)
  for _, slot in ipairs(class.buffs or {}) do
    for _, buff in ipairs(slot.buffs) do
      addNames(set, buff.ids)
      addNames(set, buff.group)
    end
  end
  return set
end

-- Whether a spell is cast on an ally: helpful, and with a range. The game also calls helpful the
-- spells for oneself (auras, seals, shields), whose range is 0.
local function onAlly(id)
  if Try(C_Spell.IsSpellHelpful, id) ~= true then return false end
  local info = Try(C_Spell.GetSpellInfo, id)
  local range = info and ns.Plain(info.maxRange)
  return range == nil or range > 0
end

local function byRank(a, b)
  local ra, rb = tonumber(a.text:match("%d+")) or 0, tonumber(b.text:match("%d+")) or 0
  if ra ~= rb then return ra < rb end
  return a.id < b.id
end

-- The spells offered for the clicks on the bars, sorted by name:
-- { { name =, id =, ranks = { { id =, text = }, ... } }, ... }. ranks has every rank the spellbook
-- lists, lowest first.
function Spells.Helpful()
  local byName, list, seen = {}, {}, {}
  local without, healOrHarm = excluded(), {}
  addNames(healOrHarm, ns.HEAL_OR_HARM)
  eachSpell(function(id, name, rank)
    if not id or not name or seen[id] or without[name] then return end
    if not healOrHarm[name] and not onAlly(id) then return end
    seen[id] = true
    local spell = byName[name]
    if not spell then
      spell = { name = name, id = id, ranks = {} }
      byName[name] = spell
      list[#list + 1] = spell
    end
    spell.ranks[#spell.ranks + 1] = { id = id, text = rank or "" }
  end)
  for _, spell in ipairs(list) do table.sort(spell.ranks, byRank) end
  table.sort(list, function(a, b) return a.name < b.name end)
  return list
end

-- A choice saved for a click is { id = spellID, rank = true when that exact rank was picked }.
-- Returns what the secure button casts: the ID for an exact rank, else the name, which the game
-- casts at the highest rank known.
function Spells.Cast(choice)
  if not choice then return nil end
  if choice.rank then return choice.id end
  return Spells.Name(choice.id) or choice.id
end
