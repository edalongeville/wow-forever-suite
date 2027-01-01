-- A hunter's pet: call it, revive it, feed it. The game hides its health from addons, so nothing is
-- offered to heal it.
local _, ns = ...
local Try, Plain, Read, Book = ns.Try, ns.Plain, ns.Read, ns.Book

local Pet = {}
ns.Pet = Pet

local HAPPY = 3 -- as C_PetInfo.GetPetHappiness counts: 1 unhappy, 2 content, 3 happy
local LOWER = 10 -- a food that many levels under the pet's is worth little to it
local LAST_BAG = 4
local QUEST, CONSUMABLE = 12, 0 -- item classes
local ANSWER = 1.5 -- seconds after a click during which the game's error is about it

local out = false -- alive, the last time it was looked at
local refused = {} -- [item ID] = the pet's level when the game refused that food
local pressed, pressedAt, pressedItem
local food -- the item found in the bags, false for none, nil until looked for

function Pet.IsHunter()
  local _, class = Read(UnitClass, "player")
  return class == "HUNTER"
end

-- Notes what became of the pet, for when the game no longer shows it.
local function look()
  local state = ns.char.pet
  local exists = Read(UnitExists, "pet") == true
  local dead = exists and Read(UnitIsDead, "pet") == true
  if dead then
    state.none, state.dead = false, true
  elseif exists then
    state.none, state.dead = false, false
    if not out then state.away = false end -- it just came: no longer dismissed
  end
  out = exists and not dead
  return exists, dead
end

-- The food of the bags the pet eats: the plainest one that still suits its level.
local function findFood()
  local level = Read(UnitLevel, "pet") or 0
  local best
  local function better(a, b)
    if not b then return true end
    if a.suits ~= b.suits then return a.suits end
    if a.plain ~= b.plain then return a.plain end -- raw meat and fish are also for cooking
    if a.level == b.level then return a.id < b.id end
    if a.suits then return a.level < b.level end
    return a.level > b.level
  end
  for bag = 0, LAST_BAG do
    for slot = 1, Read(C_Container.GetContainerNumSlots, bag) or 0 do
      local id = Read(C_Container.GetContainerItemID, bag, slot)
      if id and refused[id] ~= level and Read(C_PetInfo.CanPetEatItem, id) == true then
        local class = Plain((select(6, Try(C_Item.GetItemInfoInstant, id))))
        local itemLevel = Plain((select(4, Try(C_Item.GetItemInfo, id)))) or 0
        if class ~= QUEST then
          local item = { id = id, level = itemLevel, plain = class == CONSUMABLE, suits = itemLevel >= level - LOWER }
          if better(item, best) then best = item end
        end
      end
    end
  end
  return best and best.id
end

function Pet.Food()
  if food == nil then food = findFood() or false end
  return food or nil
end
-- The bags, the pet or its level changed.
function Pet.LookAgain() food = nil end

local function offer(add, what, item)
  local id = Book.Rank(ns.PET[what])
  if not id then return end
  local macro
  if item then macro = "/cast " .. Book.Name(id) .. "\n/use item:" .. item end
  add({ key = "pet:" .. what, unit = "pet", pet = what, spell = id, item = item, macro = macro,
    reason = "PET_" .. what:upper(), rank = what == "feed" and "feed" or "pet" })
end

function Pet.Collect(add)
  if not Pet.IsHunter() then return end
  local exists, dead = look()
  local state = ns.char.pet
  if dead or (not exists and state.dead) then return offer(add, "revive") end
  if not exists then
    if not state.none and not state.away then offer(add, "call") end
    return
  end
  local happiness = Read(C_PetInfo.GetPetHappiness)
  if not happiness or happiness < 1 or happiness >= HAPPY then return end
  local auras = ns.Auras.Of("pet")
  if not auras or auras[Book.Name(ns.PET.fed) or ""] then return end
  local item = Pet.Food()
  if item then offer(add, "feed", item) end
end

-- For /gfsbuffs status.
function Pet.Describe()
  if not Pet.IsHunter() then return "-" end
  local state = ns.char.pet
  return ("out %s, dead %s, dismissed %s, none %s, Call Pet known %s"):format(
    tostring(out), tostring(state.dead == true),
    tostring(state.away == true), tostring(state.none == true), tostring(Book.Knows(ns.PET.call)))
end

-- The player cast a spell: a pet they sent away stays away until they call it.
function Pet.Cast(id)
  local name = Book.Name(id)
  if name and name == Book.Name(ns.PET.dismiss) then ns.char.pet.away = true end
end

function Pet.Pressed(what, item) pressed, pressedAt, pressedItem = what, GetTime(), item end

-- The game's errors right after a click: what the addon believed about the pet was wrong.
local ERRORS = {
  PETTAME_DEAD = "dead", ERR_PET_SPELL_DEAD = "dead",
  PETTAME_NOTDEAD = "alive",
  ERR_NO_PET = "none", SPELL_FAILED_NO_PET = "none", PETTAME_NOPETAVAILABLE = "none",
  SPELL_FAILED_WRONG_PET_FOOD = "food", SPELL_FAILED_FOOD_LOWLEVEL = "food",
}

function Pet.Error(message)
  message = Plain(message)
  if not message or not pressed or GetTime() - pressedAt > ANSWER then return end
  for global, what in pairs(ERRORS) do
    if _G[global] == message then
      local state = ns.char.pet
      if what == "dead" then state.dead = true
      elseif what == "alive" then state.dead = false
      elseif what == "none" then state.none, state.dead = true, false
      elseif pressedItem then
        refused[pressedItem] = Read(UnitLevel, "pet") or 0
        Pet.LookAgain()
      end
      pressed = nil
      return
    end
  end
end
