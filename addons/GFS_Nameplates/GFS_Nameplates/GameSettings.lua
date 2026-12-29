-- The game's own nameplate settings the addon shows and changes, so that everything is set in one
-- place. They are the game's: not saved in GFS_NameplatesDB, and changed only when asked (the options
-- panel, /gfsnameplates) or once per install where ApplyDefault says so.

local _, ns = ...
local Core = ns.Core
local P = ns.Plate

local Changed, Enabled, Field, Try = P.Changed, P.Enabled, P.Field, P.Try

-- ReadCVar returns the value of a console variable (a string), or nil when the client does not have
-- it or it cannot be read: C_CVar, else the older global.
local function ReadCVar(cvar)
  local value = Try(Field(C_CVar, "GetCVar"), cvar)
  if value == nil then
    value = Try(GetCVar, cvar)
  end
  return value
end

-- WriteCVar sets a console variable; it returns false when the client refuses.
local function WriteCVar(cvar, value)
  local set = Field(C_CVar, "SetCVar")
  if type(set) ~= "function" then
    set = SetCVar
  end
  return type(set) == "function" and pcall(set, cvar, value)
end

-- ReadOnOff returns true for "1", false for "0", nil for anything else.
local function ReadOnOff(cvar)
  local value = ReadCVar(cvar)
  if value == "1" then
    return true
  elseif value == "0" then
    return false
  end
  return nil
end

local function WriteOnOff(cvar, on)
  WriteCVar(cvar, on and "1" or "0")
end

-- Change is what every Set below does. value is true/false or "on"/"off"; read() gives the setting as
-- it is (nil: the client does not have it) and write(on) changes it. It returns true, or false and
-- why: "invalid", "combat" (the game refuses it in combat), "missing" (no such setting on this
-- client) or "failed" (the client refused the change).
local function Change(value, read, write)
  if type(value) == "string" then
    value = Core.ParseOnOff(value)
  end
  if type(value) ~= "boolean" then
    return false, "invalid"
  end
  if Try(InCombatLockdown) == true then
    return false, "combat"
  end
  if read() == nil then
    return false, "missing"
  end
  write(value)
  if read() ~= value then
    return false, "failed"
  end
  return true
end

-- Refusal gives the message of a refused change: usage for a value that is not on or off, what and
-- cvar for a setting the client does not have.
local function Refusal(why, usage, what, cvar)
  if why == "invalid" then
    return "use /gfsnameplates " .. usage
  elseif why == "missing" then
    return what .. " (" .. cvar .. ")"
  elseif why == "combat" then
    return "the game does not allow it in combat: try again out of combat"
  elseif why == "failed" then
    return "the client refused the change"
  end
  return tostring(why)
end

local function OnOffUsage(command)
  return command .. " on or /gfsnameplates " .. command .. " off"
end

-- Toggle builds an on/off setting: Get() (true, false or nil: no such setting, or unreadable),
-- Set(value) (see Change) and Refused(why). what says that the client does not have it.
local function Toggle(cvar, command, what)
  local toggle = { cvar = cvar }
  function toggle.Get()
    return ReadOnOff(cvar)
  end
  function toggle.Set(value)
    local ok, why = Change(value, toggle.Get, function(on)
      WriteOnOff(cvar, on)
    end)
    if ok then
      Changed()
    end
    return ok, why
  end
  function toggle.Refused(why)
    return Refusal(why, OnOffUsage(command), what, cvar)
  end
  return toggle
end

-- Friendly NPC nameplates: the service NPC icons need them on.
local NpcPlates = Toggle("nameplateShowFriendlyNPCs", "npcplates",
  "this client has no friendly NPC nameplates setting")

-- Enemy minion nameplates, which cover totems: without them a totem has no plate to put an icon on.
local EnemyMinions = Toggle("nameplateShowEnemyMinions", "enemyminions",
  "this client has no enemy minion nameplates setting")

-- SoftInteract is the game's interaction soft target (CVar SoftTargetInteract, 0 to 3; 0 = off):
-- with a gamepad the NPC right in front of the player becomes its interaction target, and the game
-- shows that NPC's plate at the target's size, so friendly NPC names jump between two sizes as the
-- player moves.
local SoftInteract = { cvar = "SoftTargetInteract", default = "3" }

-- SoftInteract.Get returns true (on: any value but "0"), false ("0") or nil (no such setting, or
-- unreadable), and the raw value.
function SoftInteract.Get()
  local value = ReadCVar(SoftInteract.cvar)
  if type(value) ~= "string" or value == "" then
    return nil
  end
  return value ~= "0", value
end

-- SoftInteract.Set: off writes "0" and remembers the value it had (for this session); on writes that
-- value back, else the game's default "3".
function SoftInteract.Set(value)
  return Change(value, SoftInteract.Get, function(on)
    local was, raw = SoftInteract.Get()
    if on == was then
      return
    end
    if was then
      SoftInteract.last = raw
    end
    WriteCVar(SoftInteract.cvar, on and (SoftInteract.last or SoftInteract.default) or "0")
  end)
end

function SoftInteract.Refused(why)
  return Refusal(why, OnOffUsage("softinteract"), "this client has no interaction soft target setting",
    SoftInteract.cvar)
end

-- ---------------------------------------------------------------------------------------
-- Settings that are one bit of a bitfield console variable, the bit's index being an Enum's.

-- ReadBit returns true or false, or nil on a client without the setting, or where it cannot be read.
local function ReadBit(cvar, bit)
  local read = Field(C_CVar, "GetCVarBitfield")
  if bit == nil or type(read) ~= "function" or Try(Field(C_CVar, "GetCVar"), cvar) == nil then
    return nil
  end
  return Try(read, cvar, bit) == true
end

local function WriteBit(cvar, bit, on)
  local set = Field(C_CVar, "SetCVarBitfield")
  if type(set) == "function" then
    pcall(set, cvar, bit, on)
  end
end

-- Stacking is the game's "stack nameplates" setting: one bit for enemy units, one for friendly units
-- (it replaced nameplateMotion). The addon sets each kind on its own.
local Stacking = { cvar = "nameplateStackingTypes" }

-- Stacking.Bit returns the bit index of a kind ("enemy" or "friendly").
function Stacking.Bit(kind)
  local types = Field(Enum, "NamePlateStackType")
  if kind == "enemy" then
    return Field(types, "Enemy") or 1
  end
  return Field(types, "Friendly") or 2
end

-- Stacking.Get returns whether one kind stacks, or nil (no such setting).
function Stacking.Get(kind)
  return ReadBit(Stacking.cvar, Stacking.Bit(kind))
end

-- Stacking.State names the setting for the chat: "on", "off", "enemies only", "friendly units only"
-- or "unknown".
function Stacking.State()
  local enemies, friends = Stacking.Get("enemy"), Stacking.Get("friendly")
  if enemies == nil then
    return "unknown"
  elseif enemies and friends then
    return "on"
  elseif enemies then
    return "enemies only"
  elseif friends then
    return "friendly units only"
  end
  return "off"
end

-- Stacking.Set changes one kind, leaving the other as it is, or both when no kind is given.
function Stacking.Set(value, kind)
  for _, k in ipairs(kind and { kind } or { "enemy", "friendly" }) do
    local ok, why = Change(value, function()
      return Stacking.Get(k)
    end, function(on)
      WriteBit(Stacking.cvar, Stacking.Bit(k), on)
    end)
    if not ok then
      return false, why
    end
  end
  return true
end

-- Stacking.ApplyDefault spreads out enemy plates and leaves friendly ones overlapping, once per
-- install: the marker is saved only when the game took both values (not in combat), so it is tried
-- again later otherwise, and the player's own choice is never overwritten afterwards.
function Stacking.ApplyDefault(saved)
  if type(saved) ~= "table" or saved.stackingdefaulted then
    return
  end
  if Stacking.Set(true, "enemy") and Stacking.Set(false, "friendly") then
    saved.stackingdefaulted = true
  end
end

function Stacking.Refused(why)
  return Refusal(why, "stacking [enemy|friendly] on|off", "this client has no nameplate stacking setting",
    Stacking.cvar)
end

-- GameBits: other nameplate options of the game (Blizzard_SettingsDefinitions_Frame/Nameplates.lua),
-- in the order of the category page.
local GameBits = {
  list = {
    { key = "healthpercent", cvar = "nameplateInfoDisplay", enum = "NamePlateInfoDisplay",
      member = "CurrentHealthPercent" },
    { key = "casttarget", cvar = "nameplateCastBarDisplay", enum = "NamePlateCastBarDisplay", member = "SpellTarget" },
    { key = "threatcolor", cvar = "nameplateThreatDisplay", enum = "NamePlateThreatDisplay",
      member = "HealthBarColor" },
  },
  byKey = {},
}
for _, setting in ipairs(GameBits.list) do
  GameBits.byKey[setting.key] = setting
end

local function GameBit(key)
  local setting = GameBits.byKey[key]
  return setting.cvar, Field(Field(Enum, setting.enum), setting.member)
end

function GameBits.Get(key)
  return ReadBit(GameBit(key))
end

function GameBits.Set(key, value)
  local cvar, bit = GameBit(key)
  return Change(value, function()
    return ReadBit(cvar, bit)
  end, function(on)
    WriteBit(cvar, bit, on)
  end)
end

function GameBits.Refused(key, why)
  return Refusal(why, OnOffUsage(key), "this client does not have this setting", GameBits.byKey[key].cvar)
end

-- ---------------------------------------------------------------------------------------
-- Pet nameplates: friendly players' pets (yours included) and enemy pets (names confirmed in game on
-- the Forever client).

local PETS_USAGE, PETS_MISSING = "pets [friendly|enemy] on|off", "this client has no such pet nameplates setting"
local Pets = { kinds = { friendly = "nameplateShowFriendlyPlayerPets", enemy = "nameplateShowEnemyPets" } }
for kind, cvar in pairs(Pets.kinds) do
  Pets.kinds[kind] = Toggle(cvar, "pets", PETS_MISSING)
end

-- Pets.Get and Pets.Set: one kind ("friendly" or "enemy"), as a Toggle's.
function Pets.Get(kind)
  return Pets.kinds[kind].Get()
end

function Pets.Set(value, kind)
  return Pets.kinds[kind].Set(value)
end

function Pets.Refused(why, kind)
  return Refusal(why, PETS_USAGE, PETS_MISSING, Pets.kinds[kind].cvar)
end

-- Pets.ApplyDefault shows both kinds' plates, once per install and per kind: a kind's marker is
-- saved only when the game took the value (not in combat), so it is tried again later otherwise,
-- and the player's own choice is never overwritten afterwards.
function Pets.ApplyDefault(saved)
  if type(saved) ~= "table" then
    return
  end
  for kind in pairs(Pets.kinds) do
    local marker = kind .. "petsdefaulted"
    if not saved[marker] and Pets.Set(true, kind) then
      saved[marker] = true
    end
  end
end

-- ---------------------------------------------------------------------------------------
-- The game's "only show the name" option for friendly players removes their health bar, hurt or not:
-- the addon, which shows it while they are hurt, needs it off. While the addon is on, it is kept at
-- 0 (asked by the owner, so it is not an option); a change refused in combat is made at its end.

local FriendlyBars = { cvar = "nameplateShowOnlyNameForFriendlyPlayerUnits" }

function FriendlyBars.Sync()
  if not Enabled() or Try(InCombatLockdown) == true then
    return
  end
  local value = ReadCVar(FriendlyBars.cvar)
  if value ~= nil and value ~= "0" then
    WriteCVar(FriendlyBars.cvar, "0")
  end
end

P.EnemyMinions = EnemyMinions
P.FriendlyBars = FriendlyBars
P.GameBits = GameBits
P.NpcPlates = NpcPlates
P.Pets = Pets
P.ReadCVar = ReadCVar
P.SoftInteract = SoftInteract
P.Stacking = Stacking
