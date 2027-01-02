-- The spells the character knows, by name: one name covers every rank.
local _, ns = ...
local Try, Read = ns.Try, ns.Read

local Book = {}
ns.Book = Book

local HIGHER = 10 -- the game refuses a buff on someone more than ten levels under the rank's own
local known = {} -- [name] = { { id =, level = }, ... }

-- Each look at the group needs dozens of names: the game is asked once for each, until SPELLS_CHANGED.
local names = {} -- [spell ID] = name, once the game gives it
function Book.Name(id)
  if not id then return nil end
  local name = names[id]
  if not name then
    name = Read(C_Spell.GetSpellName, id) or nil
    names[id] = name
  end
  return name
end
function Book.Icon(id) return Try(C_Spell.GetSpellTexture, id) end

local function add(id, name)
  if not id or not name then return end
  known[name] = known[name] or {}
  table.insert(known[name], { id = id, level = Read(C_Spell.GetSpellLevelLearned, id) or 0 })
end

-- After SPELLS_CHANGED.
function Book.Refresh()
  known, names = {}, {}
  local book, bank, types = C_SpellBook, Enum.SpellBookSpellBank.Player, Enum.SpellBookItemType
  for line = 1, Try(book.GetNumSpellBookSkillLines) or 0 do
    local info = Try(book.GetSpellBookSkillLineInfo, line)
    if info and not info.offSpecID then
      for slot = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
        local item = Try(book.GetSpellBookItemInfo, slot, bank)
        if item and item.itemType == types.Spell and not item.isPassive then
          add(item.spellID or item.actionID, item.name)
        elseif item and item.itemType == types.Flyout then
          local _, _, count = Try(GetFlyoutInfo, item.actionID)
          for i = 1, count or 0 do
            local id, _, isKnown, name = Try(GetFlyoutSlotInfo, item.actionID, i)
            if isKnown then add(id, name or Book.Name(id)) end
          end
        end
      end
    end
  end
end

-- Whether any rank of that spell is known.
function Book.Knows(id)
  local name = Book.Name(id)
  return name ~= nil and known[name] ~= nil
end

-- Whether a spell of that name is known.
function Book.Has(name) return known[name] ~= nil end

-- The highest rank known that someone of that level can receive, as a spell ID; nil when there is
-- none. Without a level (nil, or -1 for the game's "??"), the highest.
function Book.Rank(id, level)
  local best
  for _, rank in ipairs(known[Book.Name(id) or ""] or {}) do
    local fits = not level or level < 1 or rank.level <= level + HIGHER
    if fits and (not best or rank.level > best.level or (rank.level == best.level and rank.id > best.id)) then
      best = rank
    end
  end
  return best and best.id
end

-- How a macro names an exact rank: "Arcane Intellect(Rank 2)"; the plain name while the game has no
-- words for the rank.
function Book.MacroName(id)
  local name, rank = Book.Name(id), Read(C_Spell.GetSpellSubtext, id)
  if not name then return nil end
  if rank and rank ~= "" then return name .. "(" .. rank .. ")" end
  return name
end

-- Whether the game says the spell cannot be cast now (mana, rage, form). Unknown is no.
function Book.Unusable(id) return Read(C_Spell.IsSpellUsable, id) == false end
-- Whether it says that it can, its reagent in the bags included. Unknown is no.
function Book.Usable(id) return Read(C_Spell.IsSpellUsable, id) == true end
