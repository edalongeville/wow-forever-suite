-- Events, saved settings and /gfsquests.
local ADDON, ns = ...
local L = ns.L

local DEFAULTS = {
  auto = false,     -- track the zone's quests at each change of zone
  textDelta = 0,    -- text size of the list, against the game's
  alphaRest = 100,  -- opacity of the list, in %
  alphaHover = 100, -- and with the mouse over it
  offers = false,   -- the quests to take, on the world map
  offersGrey = false, -- with the grey ones
}

local function initDB()
  GFS_QuestsDB = GFS_QuestsDB or {}
  local db = GFS_QuestsDB
  for k, v in pairs(DEFAULTS) do
    if db[k] == nil then db[k] = v end
  end
  db.items = db.items or {}   -- [item ID][quest ID] = true (Items.lua)
  db.quests = db.quests or {} -- [quest ID] = { title, level }, of those items
  GFS_QuestsCharDB = GFS_QuestsCharDB or {} -- zone: the last one the quests were tracked for
  ns.db, ns.char = db, GFS_QuestsCharDB
end

local events = {}

function events.ADDON_LOADED(name)
  if name ~= ADDON then return end
  initDB()
  ns.Options.Build()
  ns.Tooltip.Hook()
end

function events.PLAYER_ENTERING_WORLD()
  -- the game fills its list on this same event
  C_Timer.After(0, function() ns.Try(ns.List.SetUp) end)
  ns.Try(ns.MapQuests.SetUp)
  ns.Tracking.ZoneChanged()
end

events.ZONE_CHANGED_NEW_AREA = ns.Tracking.ZoneChanged
events.PLAYER_CONTROL_GAINED = ns.Tracking.ZoneChanged -- the end of a flight
events.BAG_UPDATE_DELAYED = ns.Items.ScanSoon
function events.QUEST_LOG_UPDATE()
  ns.Items.ScanSoon()
  ns.MapQuests.RefreshSoon()
end
events.PLAYER_LEVEL_UP = ns.MapQuests.RefreshSoon
events.QUEST_DATA_LOAD_RESULT = ns.MapQuests.TitleLoaded

local frame = CreateFrame("Frame")
frame:SetScript("OnEvent", function(_, event, ...) events[event](...) end)
for event in pairs(events) do frame:RegisterEvent(event) end

-- A click on the addon's entry in the game's add-on menu by the minimap (## AddonCompartmentFunc
-- in the .toc, which can only name a global).
function GFS_Quests_OnAddonCompartmentClick()
  ns.Options.Open()
end

-- What the addon sees, for a bug report.
local function Status()
  local quests, zone, name = ns.Tracking.Look()
  ns.Print(("version %s, zone %s (%s)"):format(ns.Options.Version(),
    tostring(name), tostring(zone)))
  for _, q in ipairs(quests or {}) do
    ns.Print(("  %s %d %s [%s, %s]"):format(q.here and "+" or "-", q.id, q.title or "?", q.source,
      ns.QuestLog.Status(q.id)))
  end
  ns.Print(ns.List.Describe())
end

local commands = {
  [""] = function() ns.Options.Open() end,
  zone = function() ns.Tracking.TrackZone() end,
  auto = function() ns.Tracking.SetAuto(not ns.db.auto) end,
  map = function() ns.MapQuests.Set(not ns.db.offers) end,
  status = Status,
}

SLASH_GFSQUESTS1 = "/gfsquests"
SlashCmdList.GFSQUESTS = function(msg)
  local run = commands[(msg or ""):lower():match("^%s*(%S*)")]
  if run then run() else ns.Print("\n" .. L.HELP) end
end
