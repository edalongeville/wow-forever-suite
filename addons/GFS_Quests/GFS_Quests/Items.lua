-- Which quests an item is for, and whether it is still of any use.
local _, ns = ...
local Read, Try, Plain = ns.Read, ns.Try, ns.Plain
local QuestLog, QuestData = ns.QuestLog, ns.QuestData

local Items = {}
ns.Items = Items

local QUEST_CLASS, KEY_CLASS = 12, 13 -- Enum.ItemClass
local BIND_QUEST = 4                  -- Enum.ItemBind

-- An item with no other use than its quests: a quest item or a key, not cloth asked for by a quest.
local function OnlyForQuests(itemID)
  local get = C_Item.GetItemInfo
  local class = select(6, Try(C_Item.GetItemInfoInstant, itemID))
  local bind = select(14, Try(get, itemID))
  return class == QUEST_CLASS or class == KEY_CLASS or bind == BIND_QUEST
end

---------------------------------------------------------------------------
-- Learnt from the game: the items asked for by the objectives of the quests in the log, and the
-- item a quest gives to use. It completes Data.lua, for quests that are not in it. The game no
-- longer says it once the quest is turned in, so it is saved for all the characters:
-- GFS_QuestsDB.items[itemID][questID] = true.
---------------------------------------------------------------------------
local function Learn(itemID, quest)
  local quests = ns.db.items[itemID] or {}
  ns.db.items[itemID] = quests
  quests[quest.id] = true
  ns.db.quests[quest.id] = { title = quest.title, level = quest.level }
end

-- "Crâne de kobold : 3/8", "3/8 Kobold Skull": the name, whichever side the count is.
function Items.ObjectiveName(text)
  text = Plain(text)
  if type(text) ~= "string" then return nil end
  local name = text:match("^%s*%d+/%d+%s+(.-)%s*$") or text:match("^(.-)%s*:%s*%d+/%d+%s*$")
  -- a French client puts a no-break space before the colon
  name = name and name:gsub("\194\160$", ""):gsub("%s+$", "")
  return name ~= "" and name or nil
end

local function BagItems()
  local out = {}
  for bag = 0, NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4 do
    for slot = 1, Read(C_Container.GetContainerNumSlots, bag) or 0 do
      local id = Read(C_Container.GetContainerItemID, bag, slot)
      if id then out[id] = true end
    end
  end
  return out
end

-- The game only knows the names of quests it has met: ask for those of the items carried, so that
-- they are there when the mouse comes.
local asked = {}
local function AskTitles(bags)
  for item in pairs(bags) do
    for id in pairs(OnlyForQuests(item) and QuestData.ItemQuests(item) or {}) do
      if not asked[id] and not Read(C_QuestLog.GetTitleForQuestID, id) then
        asked[id] = true
        Try(C_QuestLog.RequestLoadQuestByID, id)
      end
    end
  end
end

function Items.Scan()
  local bags = BagItems()
  AskTitles(bags)
  local wanted = {} -- [item name] = { quest, ... }
  local any = false
  for _, quest in ipairs(QuestLog.List()) do
    local link = Try(GetQuestLogSpecialItemInfo, quest.index)
    local special = type(link) == "string" and tonumber(link:match("item:(%d+)"))
    if special then Learn(special, quest) end
    for _, objective in ipairs(Try(C_QuestLog.GetQuestObjectives, quest.id) or {}) do
      local name = objective.type == "item" and Items.ObjectiveName(objective.text)
      if name then
        wanted[name] = wanted[name] or {}
        table.insert(wanted[name], quest)
        any = true
      end
    end
  end
  if not any then return end
  for id in pairs(bags) do
    local name = Read(C_Item.GetItemNameByID, id)
    for _, quest in ipairs(name and wanted[name] or {}) do Learn(id, quest) end
  end
end

-- Bags and quest log events come in bursts: one scan for all of them.
local pending = false
function Items.ScanSoon()
  if pending then return end
  pending = true
  C_Timer.After(1, function()
    pending = false
    Items.Scan()
  end)
end

---------------------------------------------------------------------------
-- What to say about an item
---------------------------------------------------------------------------
local function Describe(questID, starts)
  local saved = ns.db.quests[questID]
  return {
    id = questID, starts = starts, status = QuestLog.Status(questID),
    title = Read(C_QuestLog.GetTitleForQuestID, questID) or saved and saved.title,
    level = Read(C_QuestLog.GetQuestDifficultyLevel, questID),
    savedLevel = QuestData.Level(questID) or saved and saved.level,
  }
end

local ORDER = { ready = 1, active = 2, none = 3, done = 4 }

-- Cloth, meat and the like are asked for by dozens of quests: only those in the log are told.
local function Worth(quest, questItem) return questItem or quest.status == "active" or quest.status == "ready" end

-- The quests of an item, those in the log first, and whether the item is useless: it only serves
-- quests, and all of them are turned in. A quest not taken yet, abandoned or repeatable keeps it.
function Items.Look(itemID)
  local ids, starts = QuestData.ItemQuests(itemID)
  ids = ids or {}
  for id in pairs(ns.db.items[itemID] or {}) do ids[id] = true end
  local out, open, questItem = {}, false, OnlyForQuests(itemID)
  local function add(id, isStart)
    local q = Describe(id, isStart)
    if isStart or Worth(q, questItem) then out[#out + 1] = q end
    if q.status ~= "done" or QuestData.Repeatable(id) then open = true end
  end
  for id in pairs(ids) do add(id, false) end
  if starts then add(starts, true) end
  table.sort(out, function(a, b)
    if a.status ~= b.status then return ORDER[a.status] < ORDER[b.status] end
    return a.id < b.id
  end)
  return out, #out > 0 and not open and questItem
end
