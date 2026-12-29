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
local function InZone(quest, zone, onMap, zoneName)
  if onMap[quest.id] then return true, "map" end
  local where = Zones.Of(Read(GetQuestUiMapID, quest.id, true))
  if where then return where == zone, "map" end
  local ready = QuestLog.Status(quest.id) == "ready"
  local zones = QuestData.Zones(quest.id, ready)
  if zones then return zones[zone] == true, "data" end
  return zoneName ~= nil and quest.header == zoneName, "log"
end

-- The quests of the log with whether they are to be done here, and the zone.
function Tracking.Look()
  local map, zone = Zones.Current()
  if not zone then return nil end
  local onMap, name = QuestsOnMap(map, zone), Zones.Name(zone)
  local quests = QuestLog.List()
  for _, q in ipairs(quests) do q.here, q.source = InZone(q, zone, onMap, name) end
  return quests, zone, name
end

-- Returns how many quests are tracked, or nil when nothing changed because there is none here:
-- an empty list disappears from the screen, with the button in its title bar.
local function Apply(quests)
  local want, count = {}, 0
  for _, q in ipairs(quests) do
    if q.here then
      want[q.id] = true
      count = count + 1
    end
  end
  if count == 0 then return nil end
  local tracked = QuestLog.Tracked()
  for id in pairs(tracked) do
    if not want[id] then Try(C_QuestLog.RemoveQuestWatch, id) end
  end
  for _, q in ipairs(quests) do -- in the log's order
    if q.here and not tracked[q.id] then Try(C_QuestLog.AddQuestWatch, q.id) end
  end
  return count
end

-- The player's click: always says what it did.
function Tracking.TrackZone()
  local quests, zone, name = Tracking.Look()
  if not quests then return ns.Print(L.NO_ZONE) end
  ns.char.zone = zone
  local count = Apply(quests)
  name = name or "?"
  if not count then
    ns.Print(L.NO_QUEST:format(name))
  elseif count == 1 then
    ns.Print(L.TRACKED_ONE:format(name))
  else
    ns.Print(L.TRACKED:format(name, count))
  end
end

---------------------------------------------------------------------------
-- Automatic mode
---------------------------------------------------------------------------
function Tracking.Auto() return ns.db.auto end

function Tracking.SetAuto(on)
  ns.db.auto = on and true or false
  if ns.Button then ns.Button.Refresh() end
  ns.Print(on and L.AUTO_ON or L.AUTO_OFF)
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
