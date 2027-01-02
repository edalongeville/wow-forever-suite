-- What the game does not say about quests and items, from Data.lua (derived from QuestieDB, GPL-3.0:
-- see NOTICE.md). Every function returns nil for a quest or item that is not in it.
local _, ns = ...
local Read, Try = ns.Read, ns.Try
local Data = ns.Data

local QuestData = {}
ns.QuestData = QuestData

local function Numbers(text)
  local out = {}
  for n in (text or ""):gmatch("%d+") do out[#out + 1] = tonumber(n) end
  return out
end

-- The fields of a quest's line (their order is in Data.lua). The last quest read is kept: each one is
-- asked about several times in a row (its level, who can have it, its other choices).
local lastID, last
local function Quest(questID)
  if questID ~= nil and questID == lastID then return last end
  local line = Data.quests[questID]
  if not line then return nil end
  local level, goals, turnIn, races, classes, repeatable, exclusive =
    line:match("^(%d+);([%d,]*);([%d,]*);(%d+);(%d+);(%d);([%d,]*)$")
  lastID = questID
  last = { level = tonumber(level), goals = goals, turnIn = turnIn, races = tonumber(races),
    classes = tonumber(classes), repeatable = repeatable == "1", exclusive = exclusive }
  return last
end

-- The zones of the quest's current goal, as a set: of its objectives, or of whoever takes it back
-- once they are done or when there is none to do (a message to deliver).
function QuestData.Zones(questID, ready)
  local quest = Quest(questID)
  local zones = {}
  for _, map in ipairs(Numbers(quest and ((ready or quest.goals == "") and quest.turnIn or quest.goals))) do
    local zone = ns.Zones.Of(map)
    if zone then zones[zone] = true end
  end
  return next(zones) and zones or nil
end

-- Is bit in the mask? The masks of races go past 32 bits on Forever, so no bit library.
local function Has(mask, bit) return math.floor(mask / bit) % 2 == 1 end

-- The other choices of an either-or: taking one closes the rest.
function QuestData.Exclusive(questID)
  local quest = Quest(questID)
  return Numbers(quest and quest.exclusive)
end

-- Can this character ever have the quest? (An item often belongs to one quest per faction.)
function QuestData.ForMe(questID)
  local quest = Quest(questID)
  if not quest then return true end
  local race = Data.races[select(3, Try(UnitRace, "player")) or 0]
  if quest.races ~= 0 and race and not Has(quest.races, race) then return false end
  local class = select(3, Try(UnitClass, "player"))
  if quest.classes ~= 0 and class and not Has(quest.classes, 2 ^ (class - 1)) then return false end
  -- the other choice of an either-or: never available again once one is turned in
  for _, other in ipairs(QuestData.Exclusive(questID)) do
    if Read(C_QuestLog.IsQuestFlaggedCompleted, other) then return false end
  end
  return true
end

-- The quests an item is used for, as a set, and the quest it starts.
function QuestData.ItemQuests(itemID)
  local starts, quests = Data.starts[itemID], {}
  for _, id in ipairs(Numbers(Data.items[itemID])) do
    if id ~= starts and QuestData.ForMe(id) then quests[id] = true end
  end
  if not starts and not next(quests) then return nil end
  return quests, starts
end

-- Can the quest be done again and again? Its items are then never useless.
function QuestData.Repeatable(questID)
  local quest = Quest(questID)
  return quest ~= nil and quest.repeatable
end

function QuestData.Level(questID)
  local quest = Quest(questID)
  return quest and quest.level > 0 and quest.level or nil
end
