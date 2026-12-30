-- Tracks the quests of the zone the player is in, and stops tracking the others.
local _, ns = ...
local L, Read, Try = ns.L, ns.Read, ns.Try
local Zones, QuestLog, QuestData = ns.Zones, ns.QuestLog, ns.QuestData

local Tracking = {}
ns.Tracking = Tracking

-- The quests whose marker (current objective, or who takes the quest back) is on the player's map.
-- The game also returns those of the maps around it: they are left out.
local function QuestsOnMap(map, zone)
  local set = {}
  if not map then return set end -- a dungeon without a map has no marker
  local maps = map == zone and { map } or { map, zone }
  for _, m in ipairs(maps) do
    for _, poi in ipairs(Try(C_QuestLog.GetQuestsOnMap, m) or {}) do
      local where = ns.Plain(poi.mapID)
      if not where or where == 0 or Zones.Of(where) == zone then set[poi.questID] = true end
    end
  end
  return set
end

-- Is the quest to be done in zone? Returns the answer and where it comes from:
--  "map"     the game shows its marker here, or says on which other map it is
--  "data"    the game has no marker for it: the addon's own data (QuestData.lua)
--  "log"     neither: the quest log files it under this zone's name
-- In a dungeon without a map the game's marker is at the entrance, outside: the data and the log come first.
local function InZone(quest, zone, onMap, names)
  if onMap[quest.id] then return true, "map" end
  if zone < 0 then
    local ready = QuestLog.Status(quest.id) == "ready"
    local zones = QuestData.Zones(quest.id, ready)
    if zones and zones[zone] then return true, "data" end
    -- the log says which dungeon a quest is about, not that it is taken back there
    if not ready and names[quest.header or ""] then return true, "log" end
    return false, zones and "data" or "log"
  end
  local where = Zones.Of(Read(GetQuestUiMapID, quest.id, true))
  if where then return where == zone, "map" end
  local ready = QuestLog.Status(quest.id) == "ready"
  local zones = QuestData.Zones(quest.id, ready)
  if zones then return zones[zone] == true, "data" end
  return names[quest.header or ""] == true, "log"
end

-- The quests of the log with whether they are to be done here, and the zone.
function Tracking.Look()
  local map, zone, names = Zones.Current()
  if not zone then return nil end
  local onMap, named = QuestsOnMap(map, zone), {}
  for _, name in ipairs(names) do named[name] = true end
  local quests = QuestLog.List()
  for _, q in ipairs(quests) do q.here, q.source = InZone(q, zone, onMap, named) end
  return quests, zone, names[1]
end

-- Returns whether there are quests to track here. Nothing changes when there is none:
-- an empty list disappears from the screen, with the button in its title bar.
local function Apply(quests)
  local want, any = {}, false
  for _, q in ipairs(quests) do
    if q.here then
      want[q.id] = true
      any = true
    end
  end
  if not any then return false end
  local tracked = QuestLog.Tracked()
  for id in pairs(tracked) do
    if not want[id] then Try(C_QuestLog.RemoveQuestWatch, id) end
  end
  for _, q in ipairs(quests) do -- in the log's order
    if q.here and not tracked[q.id] then Try(C_QuestLog.AddQuestWatch, q.id) end
  end
  return true
end

-- The player's click. The list shows what it did; only a click that changes nothing says why.
function Tracking.TrackZone()
  local quests, zone, name = Tracking.Look()
  if not quests then return ns.Warn(L.NO_ZONE) end
  ns.char.zone = zone
  if not Apply(quests) then ns.Warn(L.NO_QUEST:format(name or "?")) end
end

---------------------------------------------------------------------------
-- Automatic mode
---------------------------------------------------------------------------
function Tracking.Auto() return ns.db.auto end

function Tracking.SetAuto(on)
  ns.db.auto = on and true or false
  if ns.Button then ns.Button.Refresh() end
  if on then Tracking.TrackZone() end
end

-- The zone may have changed: tracks its quests, once per zone. The game gives the new map a little
-- after its event, and a flight crosses zones the player does not stop in.
local pending = false
function Tracking.ZoneChanged()
  if not ns.db.auto or pending then return end
  pending = true
  C_Timer.After(1, function()
    pending = false
    if not ns.db.auto or Try(UnitOnTaxi, "player") then return end
    local quests, zone = Tracking.Look()
    if not quests or zone == ns.char.zone then return end
    ns.char.zone = zone
    Apply(quests)
  end)
end
