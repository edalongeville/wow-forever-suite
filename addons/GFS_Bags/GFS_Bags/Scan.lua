-- Reads what the logged-in character owns and saves it for the others (Characters.lua): bags and
-- keyring, equipment, bank, money. The guild bank has its own file.
-- Only on the game's events; the bank only while it is open, the game does not show it otherwise.
local _, ns = ...
local Try, Plain, Container = ns.Try, ns.Plain, ns.Container

local Scan = {}
ns.Scan = Scan

local FIRST_SLOT, LAST_SLOT = 1, 19 -- worn slots; not 0, the ammunition: it is still in the bags
local bankOpen = false

-- "PvE", "PvP", "RP", "RPPvP" or "HC"; nil when the game does not say (never a guess).
local function Ruleset()
  local rules = type(Enum) == "table" and Enum.GameRule
  if type(rules) ~= "table" or type(C_GameRules) ~= "table" then return nil end
  local function active(rule)
    if rules[rule] == nil then return nil end
    return Plain(Try(C_GameRules.IsGameRuleActive, rules[rule]))
  end
  if active("HardcoreRuleset") then return "HC" end
  local pvp, rp = active("PvPRuleset"), active("RPRuleset")
  if pvp == nil or rp == nil then return nil end
  return pvp and rp and "RPPvP" or pvp and "PvP" or rp and "RP" or "PvE"
end

-- The logged-in character's entry, nil before the game knows its GUID.
function Scan.Current()
  return ns.guid and ns.db.characters[ns.guid] or nil
end

function Scan.Identity()
  ns.guid = Plain(Try(UnitGUID, "player"))
  if not ns.guid then return end
  local all = ns.db.characters
  local char = all[ns.guid] or {}
  all[ns.guid] = char
  -- a character of Forever has a surname, the second value; other clients give a realm or nothing
  local name, surname = Try(UnitName, "player")
  name, surname = Plain(name), Plain(surname)
  if name then char.name = surname and surname ~= "" and (name .. " " .. surname) or name end
  char.class = Plain((select(2, Try(UnitClass, "player")))) or char.class
  char.race = Plain((select(2, Try(UnitRace, "player")))) or char.race
  char.sex = Plain(Try(UnitSex, "player")) or char.sex
  char.ruleset = Ruleset() or char.ruleset
end

-- Adds a container's items to counts; returns its number of slots.
local function AddContainer(counts, bag)
  local size = ns.NumSlots(bag)
  for slot = 1, size do
    local info = ns.ContainerItemInfo(bag, slot)
    local id = Plain(ns.ItemID(info))
    if id then counts[id] = (counts[id] or 0) + (Plain(info.stackCount) or 1) end
  end
  return size
end

function Scan.Bags()
  local char = Scan.Current()
  if not char then return end
  local counts, slots = {}, 0
  for _, bag in ipairs(ns.BAGS) do slots = slots + AddContainer(counts, bag) end
  if slots == 0 then return end -- not loaded yet: keep what was saved
  if ns.KeyringSize() > 0 then AddContainer(counts, ns.KEYRING) end
  char.bags = counts
end

-- Worn items and the bags themselves.
function Scan.Equipment()
  local char = Scan.Current()
  if not char or type(GetInventoryItemID) ~= "function" then return end
  local counts = {}
  local function add(slot)
    local id = slot and Plain(Try(GetInventoryItemID, "player", slot))
    if id then counts[id] = (counts[id] or 0) + 1 end
  end
  for slot = FIRST_SLOT, LAST_SLOT do add(slot) end
  for _, bag in ipairs(ns.BAGS) do
    if bag > 0 then add(Try(Container("ContainerIDToInventoryID"), bag)) end
  end
  char.equipped = counts
end

function Scan.Bank()
  local char = Scan.Current()
  local index = type(Enum) == "table" and Enum.BagIndex
  if not char or not bankOpen or not index or not index.CharacterBankTab_1 then return end
  local counts, slots = {}, 0
  local tab = 1
  while index["CharacterBankTab_" .. tab] do -- the first tab is the bank's own slots, then its bags
    slots = slots + AddContainer(counts, index["CharacterBankTab_" .. tab])
    tab = tab + 1
  end
  if slots == 0 then return end
  if index.Characterbanktab then AddContainer(counts, index.Characterbanktab) end -- the bags themselves
  char.bank = counts
end

function Scan.Money()
  local char = Scan.Current()
  local money = Plain(Try(GetMoney))
  if char and money then char.money = money end
end

-- Reads the bags and the bank again shortly after a change. During the event itself the game may still
-- give what was there before (an item just sent by mail), and no other event may follow: the
-- character would then keep that item for the others until its next login.
local SETTLE = 0.3
local pending = false

local function settled()
  if not pending then return end -- already read, at logout
  pending = false
  Scan.Bags()
  Scan.Bank()
end

function Scan.Later()
  if pending then return end
  pending = true
  C_Timer.After(SETTLE, settled)
end

-- What is saved is written to the disk at logout: a read still waiting is done now. Only then: the
-- bags are not known to be complete at that moment, so they are not read again without a reason.
Scan.Logout = settled

function Scan.BankOpened(open)
  bankOpen = open
  Scan.Bank()
end

function Scan.All()
  Scan.Identity()
  ns.GuildBank.Guild()
  Scan.Bags()
  Scan.Equipment()
  Scan.Money()
end
