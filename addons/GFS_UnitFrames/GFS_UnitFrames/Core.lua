-- Events, saved settings and /gfsunitframes.
local ADDON, ns = ...
local L = ns.L

-- Per character: the spells depend on the class. For the account: the alert sound and the debuffs
-- it knows, { [spellID] = type }.
local function initDB()
  GFS_UnitFramesDB = GFS_UnitFramesDB or {}
  GFS_UnitFramesDB.debuffs = GFS_UnitFramesDB.debuffs or {}
  if GFS_UnitFramesDB.sound == nil then GFS_UnitFramesDB.sound = true end
  ns.account = GFS_UnitFramesDB
  GFS_UnitFramesCharDB = GFS_UnitFramesCharDB or {}
  GFS_UnitFramesCharDB.spells = GFS_UnitFramesCharDB.spells or {}
  GFS_UnitFramesCharDB.buffs = GFS_UnitFramesCharDB.buffs or {}
  GFS_UnitFramesCharDB.cures = GFS_UnitFramesCharDB.cures or {} -- debuff types seen to be removable
  local party = GFS_UnitFramesCharDB.party or {} -- the party's frames, see Party.lua
  party.mode, party.buffs = party.mode or "original", party.buffs or "right"
  party.portrait, party.noOwn = party.portrait == true, party.noOwn == true
  GFS_UnitFramesCharDB.party = party
  -- the mini frames: on, solo = false for not while alone, at = { point, point of the screen, x, y } once moved
  GFS_UnitFramesCharDB.mini = GFS_UnitFramesCharDB.mini or {}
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
  if not ready then return end
  ns.Frames.Update()
  ns.Alert.Update()
end

function events.PLAYER_LOGIN()
  ready = true
  ns.PlayerNameText.Build()
  ns.Target.Build()
  update()
  -- the game sets its party frames up again each time they show
  if PartyFrame then PartyFrame:HookScript("OnShow", update) end
end

events.PLAYER_ENTERING_WORLD = update
events.GROUP_ROSTER_UPDATE = update
events.PLAYER_ROLES_ASSIGNED = update -- the tank has a button more
function events.PLAYER_FOCUS_CHANGED()
  if ready then ns.Frames.UpdateUnits() end
end
function events.UNIT_CONNECTION()
  if ready then ns.Frames.ConnectionChanged() end
end
events.SPELLS_CHANGED = update -- a spell was learned
function events.UNIT_PET(unit) -- a warlock's dispel is the felhunter's
  if unit == "player" then update() end
end

function events.PLAYER_REGEN_DISABLED()
  ns.Trace.CombatStarted()
  ns.Mini.Drop()
end
function events.GLOBAL_MOUSE_UP() ns.Trace.MouseUp() end
function events.UI_ERROR_MESSAGE(...) ns.Trace.Error(...) end

function events.PLAYER_REGEN_ENABLED()
  if not ready then return end
  ns.Frames.CombatEnded()
  ns.Alert.Update()
end

-- the game allows or forbids again to read auras and to hand it sounds
function events.ADDON_RESTRICTION_STATE_CHANGED()
  if ready then ns.Alert.Update() end
end

function events.UNIT_AURA(...)
  if ready then ns.Alert.AurasChanged(...) end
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
  if cmd == "" then
    ns.Options.Open()
  elseif cmd == "range" then
    ns.Guard.Report()
  elseif cmd == "clicks" then
    ns.Trace.Report()
  else
    ns.Print("\n" .. L.HELP)
  end
end
