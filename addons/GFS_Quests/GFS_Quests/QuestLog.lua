-- What the game says about the player's quests.
local _, ns = ...
local Read, Try, Plain = ns.Read, ns.Try, ns.Plain

local QuestLog = {}
ns.QuestLog = QuestLog

-- The quests of the log, in its order: { id, title, level, header, index }. header is the log's
-- heading the quest is under (often a zone's name).
function QuestLog.List()
  local out, header = {}, nil
  for i = 1, Read(C_QuestLog.GetNumQuestLogEntries) or 0 do
    local info = Try(C_QuestLog.GetInfo, i)
    if info and info.isHeader then
      header = Plain(info.title)
    elseif info and not info.isHidden and not info.isTask and not info.isBounty then
      out[#out + 1] = { id = info.questID, title = Plain(info.title), level = Plain(info.level), header = header,
        index = i }
    end
  end
  return out
end

-- "active", "ready" (its objectives are done), "done" (turned in) or "none" (not in the log).
function QuestLog.Status(questID)
  if Read(C_QuestLog.IsOnQuest, questID) then
    if Read(C_QuestLog.ReadyForTurnIn, questID) or Read(C_QuestLog.IsComplete, questID) then return "ready" end
    return "active"
  end
  return Read(C_QuestLog.IsQuestFlaggedCompleted, questID) and "done" or "none"
end

-- Does the game mark the quest "Dungeon" or "Raid" (Enum.QuestTag), as it writes after its title?
local INSTANCED = { [81] = true, [85] = true, [62] = true, [88] = true, [89] = true }
function QuestLog.ForInstance(questID)
  local tag = Try(C_QuestLog.GetQuestTagInfo, questID)
  return INSTANCED[tag and Plain(tag.tagID) or 0] == true
end

-- The tracked quests, as a set and a count.
function QuestLog.Tracked()
  local set, n = {}, 0
  for i = 1, Read(C_QuestLog.GetNumQuestWatches) or 0 do
    local id = Read(C_QuestLog.GetQuestIDForQuestWatchIndex, i)
    if id and not set[id] then
      set[id] = true
      n = n + 1
    end
  end
  return set, n
end
