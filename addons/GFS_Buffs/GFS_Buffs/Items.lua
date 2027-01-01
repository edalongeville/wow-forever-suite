-- Consumables: food, flasks, elixirs, scrolls, and what goes on a weapon.
--
-- No list of items here: the addon learns from the player. Once they used something from their bags
-- that left a long buff, or an enchantment on a weapon, it is suggested again when that is gone and
-- there is more of it in the bags.
--
-- An effect is the buff's name, or "weapon16" and "weapon17" for the hands. What gives it is kept as
-- the spell of the item used: several items may have the same.
local _, ns = ...
local L = ns.L
local Try, Plain, Read, Book, Auras = ns.Try, ns.Plain, ns.Read, ns.Book, ns.Auras

local Items = {}
ns.Items = Items

local LONG = 600 -- seconds: a shorter buff is for a fight, not to keep on
local WATCH = 40 -- seconds after a use during which its effect may come: food takes its time
local TRIES = 3 -- clicks without effect before giving up: a stronger buff is there
local LAST_BAG, WEAPON, FISHING_POLE = 4, 2, 20
local HANDS = { weapon16 = 16, weapon17 = 17 }

local inBags -- [spell] = an item in the bags whose use casts it, nil to look again
local isUse = {} -- [spell] = true for those of every item seen: the last one used is not in the bags
local used -- what was just used: { spell, when to stop watching }
local before -- what state() answered at the last look
local tries = {} -- [effect] = clicks since it was last on

function Items.LookAgain() inBags = nil end

local function bags()
  if inBags then return inBags end
  inBags = {}
  for bag = 0, LAST_BAG do
    for slot = 1, Read(C_Container.GetContainerNumSlots, bag) or 0 do
      local id = Read(C_Container.GetContainerItemID, bag, slot)
      local spell = id and select(2, Read(C_Item.GetItemSpell, id))
      if spell then inBags[spell], isUse[spell] = id, true end
    end
  end
  return inBags
end

-- Whether a hand holds a weapon, a fishing pole aside: a lure is not for the next fight.
local function armed(slot)
  local id = Read(GetInventoryItemID, "player", slot)
  if not id then return false end
  local class, subclass = select(6, Try(C_Item.GetItemInfoInstant, id))
  return class == WEAPON and subclass ~= FISHING_POLE
end

-- What is on the player that an item may have put there: [effect] = a mark that changes when it is
-- put on again. nil while the game hides the buffs.
local function state()
  local auras = Auras.Of("player")
  if not auras then return nil end
  local on = {}
  for name, aura in pairs(auras) do
    if aura.mine and aura.duration >= LONG and not Book.Has(name) then on[name] = aura.expires end
  end
  for effect, slot in pairs(HANDS) do
    local enchant = armed(slot) and ns.Own.Enchant(slot)
    if enchant then on[effect] = "enchant" .. enchant end
  end
  return on
end

local function learn(effect, spell, on)
  local kept = ns.char.items
  -- gone although it had time left: this one took its place, and the two would chase each other
  for other in pairs(kept) do
    local expires = before[other]
    if type(expires) == "number" and expires > GetTime() and not on[other] then kept[other] = nil end
  end
  local entry = kept[effect] or { spells = {} }
  for i = #entry.spells, 1, -1 do
    if entry.spells[i] == spell then table.remove(entry.spells, i) end
  end
  table.insert(entry.spells, 1, spell) -- the last one used first
  kept[effect] = entry
end

-- Twice a second out of combat: whether what was just used did something.
function Items.Look()
  if not inBags then bags() end
  local on = not InCombatLockdown() and state() or nil
  if used and (not on or GetTime() > used[2]) then used = nil end
  if used and before then
    for effect, mark in pairs(on) do
      if used and before[effect] ~= mark then
        learn(effect, used[1], on)
        used = nil
      end
    end
  end
  before = on
end

-- The player cast a spell, an item's included.
function Items.Cast(spell)
  if isUse[spell] then
    used = { spell, GetTime() + WATCH }
  elseif Book.Knows(spell) then
    used = nil -- a meal cut short
  end
end

-- { effect, entry } for each, by name.
function Items.Kept()
  local list = {}
  for effect, entry in pairs(ns.char.items) do list[#list + 1] = { effect, entry } end
  table.sort(list, function(a, b) return a[1] < b[1] end)
  return list
end

-- As the options show it.
function Items.Label(effect, entry)
  local slot = HANDS[effect]
  return slot and L["HAND_" .. slot]:format(Book.Name(entry.spells[1]) or "?") or effect
end

-- true, false, or nil for what cannot be told or does not apply.
local function isOn(effect, auras)
  local slot = HANDS[effect]
  if not slot then return auras[effect] ~= nil end
  if not armed(slot) then return nil end
  local enchant = ns.Own.Enchant(slot)
  if enchant == nil then return nil end
  return enchant ~= false
end

-- A meal on the move is wasted.
local function wasted(spell)
  return Book.Name(spell) == Book.Name(ns.FOOD) and (Plain(Try(GetUnitSpeed, "player")) or 0) > 0
end

function Items.Pressed(effect) tries[effect] = (tries[effect] or 0) + 1 end

function Items.Collect(add)
  local auras = Auras.Of("player")
  if not auras then return end
  for _, one in ipairs(Items.Kept()) do
    local effect, entry = one[1], one[2]
    local on = isOn(effect, auras)
    if on then tries[effect] = nil end
    if on == false and not entry.off and (tries[effect] or 0) < TRIES then
      for _, spell in ipairs(entry.spells) do
        local item = bags()[spell]
        if item and not wasted(spell) then
          local slot = HANDS[effect]
          add({ key = "item:" .. effect, unit = "player", spell = spell, item = item, effect = effect, rank = "item",
            macro = slot and "/use item:" .. item .. "\n/use " .. slot or "/use [@player] item:" .. item })
          break
        end
      end
    end
  end
end

-- For /gfsbuffs status.
function Items.Describe(effect, entry)
  local auras, item = Auras.Of("player"), nil
  for _, spell in ipairs(entry.spells) do item = item or bags()[spell] end
  return ("on: %s, in the bags: %s, clicks without effect: %d%s"):format(tostring(auras and isOn(effect, auras)),
    item and Read(C_Item.GetItemNameByID, item) or "-", tries[effect] or 0, entry.off and ", off" or "")
end
