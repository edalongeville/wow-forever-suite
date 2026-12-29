-- Optional: the QuestieDB addon, when the player has it, through its public API (docs/api.md in its
-- repository). Read at run time, never copied or shipped: see SPEC.md "Where the data comes from".
-- Without it every function here returns nil and the addon works with what the game says.
local ADDON, ns = ...
local Read, Try = ns.Read, ns.Try

local Questie = {}
ns.Questie = Questie

local CONTRACT = 6 -- the oldest version of its API that has GetLibQuestieDB

local lib -- nil: not asked yet; false: not there
local function Lib()
  if lib == nil then
    lib = type(GetLibQuestieDB) == "function" and Try(GetLibQuestieDB, CONTRACT, ADDON) or false
  end
  return lib or nil
end

function Questie.Installed() return Lib() ~= nil end

local function Field(entity, name, id)
  local db = Lib()
  db = db and db[entity]
  return db and Try(db[name], id)
end

local function Each(list, fn)
  for _, v in pairs(type(list) == "table" and list or {}) do fn(v) end
end

---------------------------------------------------------------------------
-- Where a quest takes place
---------------------------------------------------------------------------
local areaToMap -- [area ID] = map ID
local function AreaToMap()
  if areaToMap then return areaToMap end
  areaToMap = {}
  local zones = Try(Lib().Support.Get, "ZoneDB")
  local source = zones and zones.private and zones.private.areaIdToUiMapId
  local chunk = type(source) == "string" and loadstring(source)
  areaToMap = type(source) == "table" and source or chunk and Try(chunk) or areaToMap
  return areaToMap
end

-- The zones of the quest's current goal, as a set: of its objectives, or of whoever takes it back
-- once they are done. nil when nothing is known.
function Questie.Zones(questID, ready)
  if not Lib() then return nil end
  local zones = {}
  local function add(entity)
    return function(id)
      if type(id) == "table" then id = id[1] end
      for area in pairs(Field(entity, "spawns", id) or {}) do
        local zone = ns.Zones.Of(AreaToMap()[area])
        if zone then zones[zone] = true end
      end
    end
  end
  if ready then
    local by = Field("Quest", "finishedBy", questID) or {}
    Each(by[1], add("Npc"))
    Each(by[2], add("Object"))
  else
    local goals = Field("Quest", "objectives", questID) or {}
    Each(goals[1], add("Npc"))
    Each(goals[2], add("Object"))
    Each(goals[3], function(item)
      Each(Field("Item", "npcDrops", item[1]), add("Npc"))
      Each(Field("Item", "objectDrops", item[1]), add("Object"))
    end)
    Each(goals[5], function(credit) Each(credit[1], add("Npc")) end)
    local trigger = Field("Quest", "triggerEnd", questID)
    for area in pairs(trigger and trigger[2] or {}) do
      local zone = ns.Zones.Of(AreaToMap()[area])
      if zone then zones[zone] = true end
    end
  end
  return next(zones) and zones or nil
end

---------------------------------------------------------------------------
-- What an item is for
---------------------------------------------------------------------------
-- Is bit in the mask? Masks go past 32 bits on Forever, so no bit library.
local function Has(mask, bit) return math.floor(mask / bit) % 2 == 1 end

-- Can this character ever have the quest? (An item often belongs to one quest per faction.)
local function ForMe(questID)
  local races = Field("Quest", "requiredRaces", questID) or 0
  local race = select(3, Try(UnitRace, "player"))
  local raceMasks = Lib().Enum and Lib().Enum.raceMaskById
  local mine = raceMasks and raceMasks[race]
  if races ~= 0 and mine and not Has(races, mine) then return false end
  local classes = Field("Quest", "requiredClasses", questID) or 0
  local class = select(3, Try(UnitClass, "player"))
  if classes ~= 0 and class and not Has(classes, 2 ^ (class - 1)) then return false end
  -- the other choice of an either-or: never available again once one is turned in
  for _, other in pairs(Field("Quest", "exclusiveTo", questID) or {}) do
    if Read(C_QuestLog.IsQuestFlaggedCompleted, other) then return false end
  end
  return true
end

-- QuestieDB says which items a quest uses, but hardly ever which quests an item is for: the other way
-- round is worked out once per session, a few quests at a time so that the game does not stutter.
local itemQuests = {} -- [item ID] = { quest ID, ... }
local BATCH, PAUSE = 100, 0.05

local function Index(questID)
  local function use(item)
    if type(item) == "table" then item = item[1] end
    if not item or item == 0 then return end
    itemQuests[item] = itemQuests[item] or {}
    table.insert(itemQuests[item], questID)
  end
  local goals = Field("Quest", "objectives", questID)
  Each(goals and goals[3], use)                             -- asked for
  Each(Field("Quest", "requiredSourceItems", questID), use) -- needed on the way (a chest's key)
  use(Field("Quest", "sourceItemId", questID))              -- given with the quest
end

function Questie.BuildIndex()
  local ids = Lib() and Try(Lib().Quest.GetAllIds)
  if not ids then return end
  local at = 1
  local function step()
    for i = at, math.min(at + BATCH - 1, #ids) do Index(ids[i]) end
    at = at + BATCH
    if at <= #ids then C_Timer.After(PAUSE, step) end
  end
  step()
end

-- The quests an item is used for, as a set, and the quest it starts. nil when nothing is known.
function Questie.ItemQuests(itemID)
  if not Lib() then return nil end
  local starts = Field("Item", "startQuest", itemID)
  if starts == 0 then starts = nil end
  local quests = {}
  local function add(id)
    if id ~= starts and ForMe(id) then quests[id] = true end
  end
  Each(itemQuests[itemID], add)
  Each(Field("Item", "relatedQuests", itemID), add)
  if not starts and not next(quests) then return nil end
  return quests, starts
end

-- Can the quest be done again and again? Its items are then never useless.
function Questie.Repeatable(questID)
  return Has(Field("Quest", "specialFlags", questID) or 0, 1)
end

function Questie.Title(questID) return Field("Quest", "name", questID) end

function Questie.Level(questID)
  local level = Field("Quest", "questLevel", questID)
  return level and level > 0 and level or nil
end
