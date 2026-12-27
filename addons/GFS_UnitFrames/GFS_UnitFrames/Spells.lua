-- The player's spells: the ones that can go on a click, and the ones that dispel an ally.
local _, ns = ...
local Try = ns.Try

local Spells = {}
ns.Spells = Spells

-- The clicks, in the order of the settings page: the key saved, and the button's number in the
-- game's secure attributes.
Spells.CLICKS = { { key = "left", n = 1 }, { key = "middle", n = 3 }, { key = "right", n = 2 } }

-- Class spells that remove a debuff from an ally, by click on the badge. In each list, the best
-- spell first: the first one the character knows is used. An addon cannot read a debuff's type in
-- combat, so a class with two spells has one per click instead of an automatic choice.
Spells.DISPELS = {
  PALADIN = { left = { 4987, 1152 } }, -- Cleanse, Purify
  MAGE = { left = { 475 } }, -- Remove Lesser Curse
  PRIEST = { left = { 988, 527 }, right = { 552, 528 } }, -- Dispel Magic; Abolish, Cure Disease
  DRUID = { left = { 2782 }, right = { 2893, 8946 } }, -- Remove Curse; Abolish, Cure Poison
  SHAMAN = { left = { 526 }, right = { 2870 } }, -- Cure Poison; Cure Disease
}

-- The debuff types of the right click's spell, for the classes with two.
Spells.RIGHT_TYPES = {
  PRIEST = { Disease = true },
  DRUID = { Poison = true },
  SHAMAN = { Disease = true },
}

function Spells.Name(id)
  return id and Try(C_Spell and C_Spell.GetSpellName, id) or nil
end

function Spells.Known(id)
  return Try(C_SpellBook and C_SpellBook.IsSpellKnown, id) == true
end

-- { left = spellID, right = spellID }: what the badge casts for this character; nil when the
-- character cannot dispel anything.
function Spells.Dispels()
  local _, class = Try(UnitClass, "player")
  local found
  for click, ids in pairs(Spells.DISPELS[class] or {}) do
    for _, id in ipairs(ids) do
      if Spells.Known(id) then
        found = found or {}
        found[click] = id
        break
      end
    end
  end
  return found
end

-- Calls add(spellID, name, rank text) for every spell of the player's spellbook, those inside
-- flyouts included.
local function eachSpell(add)
  local book, bank = C_SpellBook, Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
  local types = Enum and Enum.SpellBookItemType
  if not book or not bank or not types then return end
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

-- Spells that heal an ally or hurt an enemy: the game does not call them helpful. One rank of each,
-- the others have the same name.
Spells.HEAL_OR_HARM = { 20473, 402174 } -- Holy Shock, Penance

-- Whether a spell is cast on an ally: helpful, and with a range. The game also calls helpful the
-- spells for oneself (auras, seals, shields), whose range is 0.
local function onAlly(id, name)
  for _, dual in ipairs(Spells.HEAL_OR_HARM) do
    if name == Spells.Name(dual) then return true end
  end
  if Try(C_Spell.IsSpellHelpful, id) ~= true then return false end
  local info = Try(C_Spell.GetSpellInfo, id)
  local range = info and ns.Plain(info.maxRange)
  return range == nil or range > 0
end

-- The spells that can be cast on an ally, but the blessing slot's, sorted by name:
-- { { name =, id =, ranks = { { id =, text = }, ... } }, ... }. ranks has every rank the spellbook
-- lists, lowest first.
function Spells.Helpful()
  local byName, list, seen = {}, {}, {}
  eachSpell(function(id, name, rank)
    if not id or not name or seen[id] or not onAlly(id, name) or ns.Blessings.Has(id) then return end
    seen[id] = true
    local spell = byName[name]
    if not spell then
      spell = { name = name, id = id, ranks = {} }
      byName[name] = spell
      list[#list + 1] = spell
    end
    spell.ranks[#spell.ranks + 1] = { id = id, text = rank or "" }
  end)
  for _, spell in ipairs(list) do
    table.sort(spell.ranks, function(a, b)
      local ra, rb = tonumber(a.text:match("%d+")) or 0, tonumber(b.text:match("%d+")) or 0
      if ra ~= rb then return ra < rb end
      return a.id < b.id
    end)
  end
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
