-- The game's events and Blizzard's nameplate driver.

local addonName, ns = ...
local Core = ns.Core
local P = ns.Plate

local Compact, DriveAlpha, Enabled, Field, Flag = P.Compact, P.DriveAlpha, P.Enabled, P.Field, P.Flag
local FloatingNames, FollowBar, Forget, GuildLine = P.FloatingNames, P.FollowBar, P.Forget, P.GuildLine
local HealthAlpha, hidden, Info, IsNameplateUnit = P.HealthAlpha, P.hidden, P.Info, P.IsNameplateUnit
local Level, marks, ModeSettings, NoticeOnce = P.Level, P.marks, P.ModeSettings, P.NoticeOnce
local OnUpdateName, PlateForUnit, Print, Readable = P.OnUpdateName, P.PlateForUnit, P.Print, P.Readable
local Refresh, RefreshAll, SafeCall, unitAPI = P.Refresh, P.RefreshAll, P.SafeCall, P.unitAPI
local UnitFrameOf = P.UnitFrameOf

local db -- GFS_NameplatesDB once ADDON_LOADED ran

local function FriendlyPlatesOff()
  return P.ReadCVar("nameplateShowFriends") == "0"
end

-- ---------------------------------------------------------------------------------------
-- Blizzard's nameplate driver
--
-- The NAME_PLATE_UNIT_ADDED / REMOVED handlers alone cannot follow the pooled UnitFrames:
-- they run before or after Blizzard's own (event order between frames is not guaranteed), so
-- at REMOVED the plate may have already given its UnitFrame back (nothing to clean: it goes to
-- the pool with Blizzard's name still faded) and at ADDED it may not have one yet. And
-- Blizzard does not call CompactUnitFrame_UpdateName when it gives a UnitFrame a unit
-- (CompactUnitFrame_UpdateAll skips it for units), so a clean-up in that hook did not
-- always run: enemies without a name again, until the next RefreshAll. Post-hooks on the
-- driver run at the right moment:
--   - ReleaseUnitFrame(base): the driver gives base.UnitFrame back to the pool (base keeps it
--     until the driver returns): everything of ours on it is undone first;
--   - OnNamePlateAdded(token): the plate has acquired its UnitFrame and set the unit: its mode
--     is applied, which also undoes anything left on that UnitFrame.

local function OnUnitFrameReleased(base)
  local uf = UnitFrameOf(base)
  if uf then
    Forget(uf)
  end
end

local function OnNamePlateAdded(token)
  token = Readable(token)
  if IsNameplateUnit(token) then
    Refresh(PlateForUnit(token), token, false)
  end
end

-- driverHooks: which driver hooks are installed, and how often each ran (for /gfsnameplates debug: if
-- a name goes missing again, this tells whether they run on the Forever client at all).
local driverHooks = { release = false, added = false, releaseCalls = 0, addedCalls = 0 }

local function HookDriver()
  local driver = _G.NamePlateDriverFrame
  if type(hooksecurefunc) ~= "function" or type(driver) ~= "table" then
    return
  end
  if type(Field(driver, "ReleaseUnitFrame")) == "function" then
    hooksecurefunc(driver, "ReleaseUnitFrame", function(_, base)
      driverHooks.releaseCalls = driverHooks.releaseCalls + 1
      SafeCall("ReleaseUnitFrame hook", OnUnitFrameReleased, base)
    end)
    driverHooks.release = true
  end
  if type(Field(driver, "OnNamePlateAdded")) == "function" then
    hooksecurefunc(driver, "OnNamePlateAdded", function(_, token)
      driverHooks.addedCalls = driverHooks.addedCalls + 1
      SafeCall("OnNamePlateAdded hook", OnNamePlateAdded, token)
    end)
    driverHooks.added = true
  end
end

-- ---------------------------------------------------------------------------------------
-- Events

local handlers = {}

function handlers.ADDON_LOADED(name)
  if name ~= addonName then
    return
  end
  GFS_NameplatesDB = Core.InitDB(GFS_NameplatesDB)
  db = GFS_NameplatesDB
  for _, ready in ipairs(P.onReady) do
    ready(db)
  end
  SafeCall("options panel", P.BuildPanel)
  if type(hooksecurefunc) == "function" and type(CompactUnitFrame_UpdateName) == "function" then
    hooksecurefunc("CompactUnitFrame_UpdateName", function(frame)
      SafeCall("CompactUnitFrame_UpdateName hook", OnUpdateName, frame)
    end)
  end
  SafeCall("nameplate driver hooks", HookDriver)
end

function handlers.PLAYER_ENTERING_WORLD()
  P.Stacking.ApplyDefault(db)
  P.Pets.ApplyDefault(db)
  if FriendlyPlatesOff() then
    NoticeOnce("friendsoff", "friendly player nameplates are off (V / Shift+V): group members cannot be marked")
  end
  -- Said once per install (the setting is the player's): the friendly NPC options need NPC plates.
  if type(db) == "table" and (Flag("npcicons") or Flag("npccompact")) and P.NpcPlates.Get() == false
    and not db.npcplatesnoticed then
    db.npcplatesnoticed = true
    Print("the friendly NPC options (role icons above flight masters, vendors...) need friendly NPC nameplates, "
      .. "which are off: /gfsnameplates npcplates on")
  end
  RefreshAll()
end

-- The game's own option, or another addon, turned the friendly players' health bars off again.
function handlers.CVAR_UPDATE(name)
  if Readable(name) == P.FriendlyBars.cvar then
    P.FriendlyBars.Sync()
  end
end

-- Entering or leaving a capital changes the other players' plates.
function handlers.ZONE_CHANGED_NEW_AREA()
  RefreshAll()
end
handlers.ZONE_CHANGED = handlers.ZONE_CHANGED_NEW_AREA
handlers.ZONE_CHANGED_INDOORS = handlers.ZONE_CHANGED_NEW_AREA

-- The setting is the player's: never left off once logged out.
function handlers.PLAYER_LOGOUT()
  FloatingNames.Restore()
end

function handlers.GROUP_ROSTER_UPDATE()
  RefreshAll()
end

-- Leaving combat: one more chance for any name whose SetAlpha(1) failed (see RestoreName).
function handlers.PLAYER_REGEN_ENABLED()
  P.Stacking.ApplyDefault(db)
  P.Pets.ApplyDefault(db)
  RefreshAll()
end

-- The target's plate is looked at again: the game redraws it.
function handlers.PLAYER_TARGET_CHANGED()
  RefreshAll()
end

function handlers.NAME_PLATE_UNIT_ADDED(unit)
  unit = Readable(unit)
  -- A recycled plate may still be marked for the unit it showed before: never restore that
  -- unit's colour over the new one.
  Refresh(PlateForUnit(unit), unit, false)
end

-- A compact plate shows its health bar while the unit is hurt. With the health curve, its
-- alpha (which may be secret, so it cannot be compared with the last one) is applied again on
-- every health event, and so are the alphas of the name with and without the "(level)" suffix
-- (FollowBar); if the curve fails now, the plate is compacted again (fallback). With the
-- readable-health fallback, the plate is re-checked when the health crosses "full" either way
-- (nothing to do for other plates, or no change), which also switches the suffix (Compact).
local function OnHealth(unit)
  unit = Readable(unit)
  if not Enabled() or not IsNameplateUnit(unit) then
    return
  end
  local plate = PlateForUnit(unit)
  local uf = type(plate) == "table" and UnitFrameOf(plate)
  local rec = uf and hidden[uf]
  if not rec or rec.light then
    return
  end
  if rec.curve then
    local ok, alpha = HealthAlpha(unit)
    if ok and rec.unit == unit then
      local driven, barDriven = false, true
      for _, part in ipairs(rec.list) do
        if rec.drive[part] then
          driven = true
          if not DriveAlpha(part, alpha) then
            barDriven = false
          end
        end
      end
      -- The "(level)" suffix follows the bar (its alpha cannot be compared with the last one).
      FollowBar(uf, unit, true, alpha, barDriven and driven, false)
      return
    end
  elseif rec.hurt == Core.HealthMissing(unitAPI, unit) then
    return
  end
  local info = Info(unit)
  local mode = Core.PlateMode(info, ModeSettings())
  if mode == "compact" or mode == "member" then
    Compact(uf, unit, Level(unit, info), rec.bar, GuildLine(unit, info))
  elseif mode == "npc" and Flag("npccompact") and marks[uf] then
    Compact(uf, unit, nil, Core.DEFAULT_FACTOR)
  end
end

handlers.UNIT_HEALTH = OnHealth
handlers.UNIT_MAXHEALTH = OnHealth

-- The level shown after a friendly player's name: re-applied when it changes (a level-up, or
-- the client learning a level it reported as unknown).
function handlers.UNIT_LEVEL(unit)
  unit = Readable(unit)
  if not Enabled() or not IsNameplateUnit(unit) then
    return
  end
  Refresh(PlateForUnit(unit), unit, true)
end

-- Friend lists: the plates are re-checked when the character or Battle.net friends list
-- changes. BN_FRIEND_INFO_CHANGED can fire often, so a burst gives one RefreshAll, at most
-- every FRIEND_REFRESH_DELAY seconds (C_Timer.After; without it, at once).
local FRIEND_REFRESH_DELAY = 0.2
local friendRefreshPending = false

local function FriendRefreshNow()
  friendRefreshPending = false
  SafeCall("friend list refresh", RefreshAll)
end

local function ScheduleFriendRefresh()
  if friendRefreshPending then
    return
  end
  local after = Field(C_Timer, "After")
  if type(after) == "function" then
    friendRefreshPending = true
    if pcall(after, FRIEND_REFRESH_DELAY, FriendRefreshNow) then
      return
    end
    friendRefreshPending = false
  end
  RefreshAll()
end

for _, event in ipairs({ "FRIENDLIST_UPDATE", "BN_FRIEND_LIST_SIZE_CHANGED", "BN_FRIEND_INFO_CHANGED",
  "BN_FRIEND_ACCOUNT_ONLINE", "BN_FRIEND_ACCOUNT_OFFLINE" }) do
  handlers[event] = ScheduleFriendRefresh
end

-- Guild changes (joined, left, roster) use the same coalesced refresh. GUILD_ROSTER_UPDATE can
-- fire often; a client without one of these events just fails its pcall RegisterEvent below.
for _, event in ipairs({ "PLAYER_GUILD_UPDATE", "GUILD_ROSTER_UPDATE" }) do
  handlers[event] = ScheduleFriendRefresh
end

-- Quest log changes (an objective progressing or completing, a quest accepted or removed) change
-- which hostile units are tied to a quest: same coalesced refresh. QUEST_LOG_UPDATE and
-- UNIT_QUEST_LOG_CHANGED can fire in bursts; a client without one of these events just fails its
-- pcall RegisterEvent below.
for _, event in ipairs({ "QUEST_LOG_UPDATE", "UNIT_QUEST_LOG_CHANGED", "QUEST_ACCEPTED", "QUEST_REMOVED" }) do
  handlers[event] = ScheduleFriendRefresh
end

-- A raid target icon set or cleared on any unit: same coalesced refresh (RaidIcon.Place).
handlers.RAID_TARGET_UPDATE = ScheduleFriendRefresh

-- The focus or its target changed: the focus marker moves (Focus.lua).
handlers.PLAYER_FOCUS_CHANGED = ScheduleFriendRefresh
function handlers.UNIT_TARGET(unit)
  if Readable(unit) == "focus" and Flag("focus") then
    ScheduleFriendRefresh()
  end
end

function handlers.NAME_PLATE_UNIT_REMOVED(unit)
  local plate = PlateForUnit(Readable(unit))
  local uf = type(plate) == "table" and UnitFrameOf(plate)
  if uf then
    Forget(uf)
  end
end

if type(CreateFrame) == "function" then
  local frame = CreateFrame("Frame")
  for event in pairs(handlers) do
    pcall(frame.RegisterEvent, frame, event)
  end
  frame:SetScript("OnEvent", function(_, event, ...)
    local handler = handlers[event]
    if handler then
      SafeCall(event, handler, ...)
    end
  end)
end

P.driverHooks = driverHooks
