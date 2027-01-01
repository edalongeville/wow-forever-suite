-- What the player keeps on: armour, aura, aspect, shield, weapon, tracking...
--
-- By default ("auto"), any spell of a family is fine, and the one suggested when there is none is the
-- last the player used. Once one is chosen in the options, only that one is.
local _, ns = ...
local Try, Read, Book, Auras = ns.Try, ns.Read, ns.Book, ns.Auras

local Own = {}
ns.Own = Own

local MAIN_HAND, PERMANENT = 16, 1

function Own.Families()
  local list = {}
  for _, family in ipairs(ns.Class().own or {}) do list[#list + 1] = family end
  list[#list + 1] = ns.TRACKING
  return list
end

-- "auto", "none" or a spell's key.
function Own.Choice(family)
  return ns.char.own[family.key] or (family.off and "none" or "auto")
end

function Own.Known(family)
  local known = {}
  for _, spell in ipairs(family.spells) do
    if Book.Knows(spell[2]) then known[#known + 1] = spell end
  end
  return known
end

local function find(family, key)
  for _, spell in ipairs(Own.Known(family)) do
    if spell[1] == key then return spell end
  end
end

-- The spell to suggest when none is on.
local function wanted(family, choice)
  if choice ~= "auto" then return find(family, choice) end
  local last = find(family, ns.char.last[family.key])
  if last or family.learned then return last end
  return Own.Known(family)[1]
end

local function remember(family, spell)
  if not spell.travel then ns.char.last[family.key] = spell[1] end
end

-- The player cast a spell: from now on it is the usual one of its family.
function Own.Cast(id)
  local name = Book.Name(id)
  if not name then return end
  for _, family in ipairs(Own.Families()) do
    for _, spell in ipairs(family.spells) do
      if Book.Name(spell[2]) == name then remember(family, spell) end
    end
  end
end

-- Each of these answers what is on: the aura or true, false for nothing, nil when the game does not
-- tell. only: the one spell that counts, nil for any of the family.
local ON = {}

function ON.aura(family, only)
  local auras = Auras.Of("player")
  if not auras then return nil end
  for _, spell in ipairs(family.spells) do
    local aura = Auras.Find(auras, spell[2])
    if aura and aura.mine then
      remember(family, spell)
      if not only or only == spell then return aura end
    end
  end
  return false
end

-- The passing enchantment of the weapon in a hand, as the game numbers it: false for none, nil when
-- the game does not tell. The enchanters' own do not count.
function Own.Enchant(slot)
  local hands = Enum.WeaponSlot
  local list = Try(C_Item.GetWeaponEnchantInfo, slot == MAIN_HAND and hands.MainHand or hands.OffHand)
  if type(list) ~= "table" then return nil end
  for _, enchant in pairs(list) do
    local has = ns.Plain(enchant.hasEnchant)
    if has == nil then return nil end
    if has and ns.Plain(enchant.enchantType) ~= PERMANENT then return ns.Plain(enchant.enchantID) or 0 end
  end
  return false
end

-- Which enchantment it is does not matter: any will do.
function ON.weapon()
  if not Read(GetInventoryItemID, "player", MAIN_HAND) then return true end -- nothing to enchant
  local enchant = Own.Enchant(MAIN_HAND)
  if enchant == nil then return nil end
  return enchant ~= false
end

function ON.tracking(family, only)
  local count = Read(C_Minimap.GetNumTrackingTypes)
  if not count then return nil end
  local active = {}
  for i = 1, count do
    local info = Try(C_Minimap.GetTrackingInfo, i)
    if info and info.active and info.spellID then active[Book.Name(info.spellID) or ""] = true end
  end
  for _, spell in ipairs(family.spells) do
    if active[Book.Name(spell[2]) or false] then
      remember(family, spell)
      if not only or only == spell then return true end
    end
  end
  return false
end

-- Calls add(offer) for each family with something to cast.
function Own.Collect(add)
  for _, family in ipairs(Own.Families()) do
    local choice = Own.Choice(family)
    if choice ~= "none" then
      local only = choice ~= "auto" and find(family, choice) or nil
      local on = ON[family.kind or "aura"](family, only)
      local spell = wanted(family, choice)
      local soon = type(on) == "table" and Auras.EndsSoon(on)
      if spell and (on == false or soon) then
        local id = Book.Rank(spell[2])
        if id and not Book.Unusable(id) then
          add({ key = "own:" .. family.key, unit = "player", spell = id, rank = "own", soon = soon })
        end
      end
    end
  end
end
