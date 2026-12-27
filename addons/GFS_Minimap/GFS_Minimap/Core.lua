-- Events, saved settings and /gfsminimap.
local ADDON, ns = ...
local L = ns.L

local function initDB()
  GFS_MinimapDB = GFS_MinimapDB or {}
  if GFS_MinimapDB.tight == nil then GFS_MinimapDB.tight = true end
  ns.db = GFS_MinimapDB
end

local events = {}

function events.ADDON_LOADED(name)
  if name == "Blizzard_TimeManager" and ns.ready then ns.Layout.PlaceClock() end -- loaded on demand
  if ns.ready then ns.Buttons.Find() end -- an addon loaded on demand may bring its button
  if name ~= ADDON then return end
  initDB()
  ns.Options.Build()
end

function events.PLAYER_LOGIN()
  ns.Layout.Build()
  ns.ready = true
end

function events.PLAYER_REGEN_ENABLED()
  if ns.ready then ns.Layout.CombatEnded() end
end

local frame = CreateFrame("Frame")
frame:SetScript("OnEvent", function(_, event, ...) events[event](...) end)
for event in pairs(events) do frame:RegisterEvent(event) end

-- A click on the addon's entry in the game's add-on menu by the minimap (## AddonCompartmentFunc
-- in the .toc, which can only name a global).
function GFS_Minimap_OnAddonCompartmentClick()
  ns.Options.Open()
end

SLASH_GFSMINIMAP1 = "/gfsminimap"
SlashCmdList.GFSMINIMAP = function(msg)
  local cmd = (msg or ""):lower():match("^%s*(%S*)")
  if cmd == "" then ns.Options.Open() else ns.Print("\n" .. L.HELP) end
end
