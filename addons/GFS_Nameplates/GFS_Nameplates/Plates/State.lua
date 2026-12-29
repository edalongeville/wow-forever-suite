-- The saved settings, read with their defaults, and what is remembered about each plate.

local _, ns = ...
local Core = ns.Core
local P = ns.Plate

local unitAPI = P.unitAPI

local db -- GFS_NameplatesDB once ADDON_LOADED ran
P.onReady[#P.onReady + 1] = function(saved)
  db = saved
end

-- Every per-plate record below is keyed by the plate's UnitFrame, not by the nameplate frame.
-- Blizzard pools UnitFrames apart from the plates (NamePlateBaseMixin:AcquireUnitFrame on
-- NAME_PLATE_UNIT_ADDED, ReleaseUnitFrame on removal), so the UnitFrame a plate shows changes
-- every time it is reused, and what we changed (a faded name, faded parts, scales, our name
-- and chevron frames, created as its children) lives on the UnitFrame. Keyed by plate (as an earlier
-- build did), a UnitFrame could come back from the pool under another plate, an enemy's say,
-- with Blizzard's name still faded: enemies without a name.

-- chevrons: UnitFrame -> chevron frame (its child, created once, lazily). singles is the same for
-- the hostiles' single chevron: a pooled UnitFrame may show either shape in turn, so each shape
-- has its own frame and the other one is hidden.
local chevrons = setmetatable({}, { __mode = "k" })
local singles = setmetatable({}, { __mode = "k" })
-- iconCaches.high: UnitFrame -> the service NPC icon frame (its child, created once,
-- lazily); iconCaches.low: the same for the low copy of a compact NPC plate (see FollowBar).
local iconCaches = { high = setmetatable({}, { __mode = "k" }), low = setmetatable({}, { __mode = "k" }),
  focus = setmetatable({}, { __mode = "k" }), totem = setmetatable({}, { __mode = "k" }) }
-- focus: the focus target's marker (Focus.lua); totem: enemy totems' icons (Totems.lua)
-- RaidIcon: the raid target icon of the plates whose health bar compact mode hides (RaidIcon.lua).
-- high: UnitFrame -> our frame above the name; anchors: UnitFrame -> { high = region, low = region or
-- nil } the icon sits on (set by Mark and Compact).
local RaidIcon = {
  high = setmetatable({}, { __mode = "k" }), anchors = setmetatable({}, { __mode = "k" }),
}
-- marks: UnitFrame -> { fs = name FontString or nil, orig = Blizzard's { r, g, b, a } or nil,
-- applied = our last { r, g, b } } while its plate is marked.
local marks = setmetatable({}, { __mode = "k" })
-- labels: UnitFrame -> { frame, text = our FontString, name = Blizzard's name FontString our
-- name covers right now (faded; nil when none) } (frame created once, lazily, as its child).
local labels = setmetatable({}, { __mode = "k" })
-- nameFails: UnitFrame -> why ShowFullName last left Blizzard's name in place (Blizzard's size,
-- not textsize / othersize), nil once our own name was drawn; for /gfsnameplates debug and names.
local nameFails = setmetatable({}, { __mode = "k" })

local function Enabled()
  return type(db) == "table" and db.enabled == true
end

-- Color returns the saved colour setting key (its default when missing or invalid): "color"
-- (group members), "friendcolor", "guildcolor", "hostilecolor" or "partyquestcolor".
local function Color(key)
  local c = type(db) == "table" and Core.ValidColor(db[key]) and db[key] or Core.BY_KEY[key].default
  return c[1], c[2], c[3]
end

-- Flag returns the saved on/off setting key (its default when missing or invalid).
local function Flag(key)
  if type(db) == "table" and type(db[key]) == "boolean" then
    return db[key]
  end
  return Core.BY_KEY[key].default == true
end

-- Factor returns a saved size factor (Core.DefaultFactor when missing or invalid): "chevsize"; for group
-- members "textsize", "barsize" (health bar); for other friendly players
-- (compact or not, the target included, see Core.OtherSizes) "othersize" (name) and
-- "otherbarsize" (health bar, shown while hurt when compact); for the hostiles tied to a quest
-- "hostilechevsize" (their single chevron) and "hostilesize" (name); for the hostiles tied to a
-- party member's quest "partyquestchevsize" and "partyquestsize".
local function Factor(key)
  if type(db) == "table" and Core.ValidFactor(db[key], key) then
    return db[key]
  end
  return Core.DefaultFactor(key)
end

-- ChosenFontObject returns the client's font object the player chose for our own name labels
-- (db.font), or nil for "default" and when the global is missing or not a table (the caller
-- then keeps Blizzard's name font).
local function ChosenFontObject()
  local f = type(db) == "table" and Core.FindFont(db.font)
  if not f or not f.object then
    return nil
  end
  local obj = _G[f.object]
  if type(obj) ~= "table" then
    return nil
  end
  return obj
end

-- ModeSettings is the saved settings the plate mode reads (not Blizzard's global `Settings`,
-- which the options panel below uses).
local function ModeSettings()
  return type(db) == "table" and db or nil
end

-- Info returns Core.UnitInfo for unit.
local function Info(unit)
  return Core.UnitInfo(unitAPI, unit, ModeSettings())
end

-- Mode returns the plate mode of unit ("member", "quest", "partyquest", "friend", "class", "compact" or
-- "default"),
-- its relation ("member", "friend" or nil), see Core.PlateMode, and the info it was read from.
local function Mode(unit)
  local info = Info(unit)
  local mode, relation = Core.PlateMode(info, ModeSettings())
  return mode, relation, info
end

-- Level returns the level to show after unit's name (Core.UnitLevel: -1 or less for "??"), or
-- nil when none is shown: showlevel off, not a friendly non-member player (Core.ShowsLevel,
-- from info, see Info), or the level is not readable (then the name stays alone). Apply passes
-- it to compact plates only.
local function Level(unit, info)
  if not Core.ShowsLevel(info, ModeSettings()) then
    return nil
  end
  return Core.UnitLevel(unitAPI, unit)
end

local function IsMember(unit)
  return Core.IsGroupMember(unitAPI, unit)
end

P.chevrons = chevrons
P.ChosenFontObject = ChosenFontObject
P.Color = Color
P.Enabled = Enabled
P.Factor = Factor
P.Flag = Flag
P.iconCaches = iconCaches
P.Info = Info
P.IsMember = IsMember
P.labels = labels
P.Level = Level
P.marks = marks
P.Mode = Mode
P.ModeSettings = ModeSettings
P.nameFails = nameFails
P.RaidIcon = RaidIcon
P.singles = singles
