-- Events, saved settings and /gfsunitframes.
local ADDON, ns = ...
local L = ns.L

-- Per character: the spells depend on the class.
local function initDB()
  GFS_UnitFramesCharDB = GFS_UnitFramesCharDB or {}
  GFS_UnitFramesCharDB.spells = GFS_UnitFramesCharDB.spells or {}
  GFS_UnitFramesCharDB.buffs = GFS_UnitFramesCharDB.buffs or {}
  ns.db = GFS_UnitFramesCharDB
end

local events = {}
local ready = false

function events.ADDON_LOADED(name)
  if name ~= ADDON then return end
  initDB()
  ns.Options.Build()
end

local function update()
  if ready then ns.Frames.Update() end
end

function events.PLAYER_LOGIN()
  ready = true
  ns.PlayerNameText.Build()
  update()
  -- the game sets its party frames up again each time they show
  if PartyFrame then PartyFrame:HookScript("OnShow", update) end
end

events.PLAYER_ENTERING_WORLD = update
events.GROUP_ROSTER_UPDATE = update
events.SPELLS_CHANGED = update -- a spell was learned
function events.UNIT_PET(unit) -- a warlock's dispel is the felhunter's
  if unit == "player" then update() end
end

function events.PLAYER_REGEN_ENABLED()
  if ready then ns.Frames.CombatEnded() end
end

local frame = CreateFrame("Frame")
frame:SetScript("OnEvent", function(_, event, ...) events[event](...) end)
for event in pairs(events) do frame:RegisterEvent(event) end

-- A click on the addon's entry in the game's add-on menu by the minimap (## AddonCompartmentFunc
-- in the .toc, which can only name a global).
function GFS_UnitFrames_OnAddonCompartmentClick()
  ns.Options.Open()
end

SLASH_GFSUNITFRAMES1 = "/gfsunitframes"
SlashCmdList.GFSUNITFRAMES = function(msg)
  local cmd = (msg or ""):lower():match("^%s*(%S*)")
  if cmd == "" then ns.Options.Open() else ns.Print("\n" .. L.HELP) end
end
