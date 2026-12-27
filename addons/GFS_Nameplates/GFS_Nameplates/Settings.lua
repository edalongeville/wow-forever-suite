-- GFS Nameplates: the settings layer (validate through Core, save, refresh) and the game settings
-- the addon can change. Loaded after Nameplates.lua, which shares what it needs in ns.Plate.

local _, ns = ...
local Core = ns.Core
local P = ns.Plate

local Field = P.Field
local RefreshAll = P.RefreshAll
local SafeCall = P.SafeCall
local Try = P.Try
local db -- GFS_NameplatesDB once ADDON_LOADED ran
P.onReady[#P.onReady + 1] = function(saved)
  db = saved
end

-- ---------------------------------------------------------------------------------------
-- Settings: the one place that validates (through Core), saves and refreshes. Both the slash
-- commands and the options panel call these. Each returns true when it changed the setting,
-- false (nothing changed) when the value is invalid.

local function Changed()
  RefreshAll()
  -- Set by Options.lua once the options panel exists.
  if P.RefreshPanel then
    SafeCall("options panel refresh", P.RefreshPanel)
  end
end

-- isKind is true when key is a setting of that kind (Core.SETTINGS) and the settings are loaded.
local function isKind(key, kind)
  local setting = Core.BY_KEY[key]
  return type(db) == "table" and setting ~= nil and setting.kind == kind
end

-- SetColor sets the colour setting key from r, g, b in 0..1.
local function SetColor(key, r, g, b)
  if not isKind(key, "color") or not Core.ValidColor({ r, g, b }) then
    return false
  end
  db[key] = { r, g, b }
  Changed()
  return true
end

-- SetFlag sets the on/off setting kind from true/false or the text "on"/"off".
local function SetFlag(kind, value)
  if not isKind(kind, "flag") then
    return false
  end
  if type(value) == "string" then
    value = Core.ParseOnOff(value)
  end
  if type(value) ~= "boolean" then
    return false
  end
  db[kind] = value
  local other = Core.EXCLUSIVE_FLAGS[kind]
  if value and other then
    db[other] = false
  end
  Changed()
  return true
end

-- SetFactor sets a size setting from a number (the panel's slider) or a
-- text (the slash command).
local function SetFactor(kind, value)
  if not isKind(kind, "factor") then
    return false
  end
  local f
  if type(value) == "string" then
    f = Core.ParseFactor(value, kind)
  else
    f = Core.SnapFactor(value, kind)
  end
  if not f then
    return false
  end
  db[kind] = f
  Changed()
  return true
end

-- SetFont sets the font of our own name labels from a key of Core.FONTS (the panel's button,
-- /gfsnameplates font). Anything else is refused and changes nothing.
local function SetNameFont(key)
  if type(db) ~= "table" or not Core.ValidFont(key) then
    return false
  end
  db.font = key
  Changed()
  return true
end

-- ResetColor puts the default colour back (/gfsnameplates reset).
local function ResetColor()
  if type(db) ~= "table" then
    return false
  end
  db.color = Core.CopyDefault("color")
  Changed()
  return true
end

-- ResetPage puts the settings of one options page back to their defaults (its Reset button;
-- Core.PAGE_KEYS: "main", "players", "quests", "npcs" or "enemies"), and nothing else.
local function ResetPage(page)
  if page == "pets" then
    -- No saved setting of ours: the game's two, back to on.
    if type(db) ~= "table" then
      return false
    end
    db.friendlypetsdefaulted, db.enemypetsdefaulted = nil, nil
    ns.Plate.Pets.ApplyDefault(db)
    Changed()
    return true
  end
  if not Core.ResetPage(db, page) then
    return false
  end
  if page == "main" then
    db.stackingdefaulted = nil
    ns.Plate.Stacking.ApplyDefault(db)
  end
  Changed()
  return true
end

-- Friendly NPC nameplates: a game setting (the CVar below, unverified on the Forever client). The
-- service NPC icons need it on, but the addon only changes it when asked (/gfsnameplates npcplates, the
-- options panel), never by itself; it is not saved in GFS_NameplatesDB.
local NPC_PLATES_CVAR = "nameplateShowFriendlyNPCs"

-- NpcPlates returns true or false for the friendly NPC nameplates setting, or nil when the client
-- does not have it (or it cannot be read).
local function NpcPlates()
  local value
  if type(C_CVar) == "table" then
    value = Try(C_CVar.GetCVar, NPC_PLATES_CVAR)
  end
  if value == nil then
    value = Try(GetCVar, NPC_PLATES_CVAR)
  end
  if value == "1" then
    return true
  elseif value == "0" then
    return false
  end
  return nil
end

-- SetNpcPlates turns the friendly NPC nameplates on or off (true/false or "on"/"off"). It returns
-- true, or false and why: "invalid", "combat" (the game refuses it in combat), "missing" (no such
-- setting on this client) or "failed" (the client refused the change).
local function SetNpcPlates(value)
  if type(value) == "string" then
    value = Core.ParseOnOff(value)
  end
  if type(value) ~= "boolean" then
    return false, "invalid"
  end
  if Try(InCombatLockdown) == true then
    return false, "combat"
  end
  if NpcPlates() == nil then
    return false, "missing"
  end
  local set = Field(C_CVar, "SetCVar")
  if type(set) ~= "function" then
    set = SetCVar
  end
  if type(set) ~= "function" or not pcall(set, NPC_PLATES_CVAR, value and "1" or "0") or NpcPlates() ~= value then
    return false, "failed"
  end
  Changed()
  return true
end

-- NPC_PLATES_REFUSED are the messages of SetNpcPlates's refusals.
local NPC_PLATES_REFUSED = {
  invalid = "use /gfsnameplates npcplates on or /gfsnameplates npcplates off",
  combat = "the game does not allow it in combat: try again out of combat",
  missing = "this client has no friendly NPC nameplates setting (" .. NPC_PLATES_CVAR .. ")",
  failed = "the client refused the change",
}

-- EnemyMinions is the game's enemy minion nameplates setting, which covers totems: without it a totem
-- has no plate to put an icon on. Changed only when asked, not saved in GFS_NameplatesDB.
local EnemyMinions = { cvar = "nameplateShowEnemyMinions" }

-- EnemyMinions.Get returns true or false, or nil (no such setting, or unreadable).
function EnemyMinions.Get()
  local value = Try(Field(C_CVar, "GetCVar"), EnemyMinions.cvar)
  if value == "1" then
    return true
  elseif value == "0" then
    return false
  end
  return nil
end

-- EnemyMinions.Set turns it on or off; true, or false and why (as SetNpcPlates).
function EnemyMinions.Set(value)
  if type(value) == "string" then
    value = Core.ParseOnOff(value)
  end
  if type(value) ~= "boolean" then
    return false, "invalid"
  end
  if Try(InCombatLockdown) == true then
    return false, "combat"
  end
  if EnemyMinions.Get() == nil then
    return false, "missing"
  end
  local set = Field(C_CVar, "SetCVar")
  if type(set) ~= "function" or not pcall(set, EnemyMinions.cvar, value and "1" or "0")
    or EnemyMinions.Get() ~= value then
    return false, "failed"
  end
  Changed()
  return true
end

-- EnemyMinions.Refused gives the message of a Set refusal.
function EnemyMinions.Refused(why)
  if why == "invalid" then
    return "use /gfsnameplates enemyminions on or /gfsnameplates enemyminions off"
  elseif why == "missing" then
    return "this client has no enemy minion nameplates setting (" .. EnemyMinions.cvar .. ")"
  end
  return NPC_PLATES_REFUSED[why] or tostring(why)
end

-- SoftInteract is the game's interaction soft target (CVar SoftTargetInteract, 0 to 3; 0 = off):
-- with a gamepad the NPC right in front of the player becomes its interaction target, and the game
-- shows that NPC's plate at the target's size, so friendly NPC names jump between two sizes as the
-- player moves. Like the friendly NPC plates, a game setting the addon only changes when asked
-- (/gfsnameplates softinteract, the NPCs page), not saved in GFS_NameplatesDB. One table, not top-level
-- locals: the main chunk is close to Lua 5.1's limit of 200 locals.
local SoftInteract = { cvar = "SoftTargetInteract", default = "3" }

-- SoftInteract.Get returns true (on: any value but "0"), false ("0") or nil (no such setting, or
-- unreadable), and the raw value.
function SoftInteract.Get()
  local value
  if type(C_CVar) == "table" then
    value = Try(C_CVar.GetCVar, SoftInteract.cvar)
  end
  if value == nil then
    value = Try(GetCVar, SoftInteract.cvar)
  end
  if type(value) ~= "string" or value == "" then
    return nil
  end
  return value ~= "0", value
end

-- SoftInteract.Set turns the interaction soft target on or off (true/false or "on"/"off"). Off
-- writes "0" and remembers the value it had (for this session); on writes that value back, else
-- the game's default "3". It returns true, or false and why (as SetNpcPlates: "invalid",
-- "combat", "missing" or "failed").
function SoftInteract.Set(value)
  if type(value) == "string" then
    value = Core.ParseOnOff(value)
  end
  if type(value) ~= "boolean" then
    return false, "invalid"
  end
  if Try(InCombatLockdown) == true then
    return false, "combat"
  end
  local on, raw = SoftInteract.Get()
  if on == nil then
    return false, "missing"
  end
  if on == value then
    return true
  end
  if on then
    SoftInteract.last = raw
  end
  local set = Field(C_CVar, "SetCVar")
  if type(set) ~= "function" then
    set = SetCVar
  end
  local target = value and (SoftInteract.last or SoftInteract.default) or "0"
  if type(set) ~= "function" or not pcall(set, SoftInteract.cvar, target) or SoftInteract.Get() ~= value then
    return false, "failed"
  end
  return true
end

-- SoftInteract.Refused gives the message of a Set refusal.
function SoftInteract.Refused(why)
  if why == "invalid" then
    return "use /gfsnameplates softinteract on or /gfsnameplates softinteract off"
  elseif why == "missing" then
    return "this client has no interaction soft target setting (" .. SoftInteract.cvar .. ")"
  end
  return NPC_PLATES_REFUSED[why] or tostring(why)
end

-- Stacking is the game's nameplate stacking setting (CVar nameplateStackingTypes, a bitfield: one bit
-- for enemy units, one for friendly units, the game's "stack nameplates" drop-down; it replaced
-- nameplateMotion). The addon sets each kind on its own. Like the friendly NPC plates, a game setting the
-- addon only changes when asked (/gfsnameplates stacking, the category page), not saved in
-- GFS_NameplatesDB. One table, not top-level locals: the main chunk is close to Lua 5.1's limit of
-- 200 locals.
local Stacking = { cvar = "nameplateStackingTypes" }

-- Stacking.Bits returns the bit indexes of enemy and friendly units (Enum.NamePlateStackType).
function Stacking.Bits()
  local types = Field(Enum, "NamePlateStackType")
  return Field(types, "Enemy") or 1, Field(types, "Friendly") or 2
end

-- Stacking.Read returns whether enemy and friendly units stack (two booleans), or nil on a client
-- without the setting, or where it cannot be read.
function Stacking.Read()
  local read = Field(C_CVar, "GetCVarBitfield")
  if type(read) ~= "function" or Try(Field(C_CVar, "GetCVar"), Stacking.cvar) == nil then
    return nil
  end
  local enemy, friendly = Stacking.Bits()
  return Try(read, Stacking.cvar, enemy) == true, Try(read, Stacking.cvar, friendly) == true
end

-- Stacking.Get returns whether one kind ("enemy" or "friendly") stacks, or nil (no such setting).
function Stacking.Get(kind)
  local enemies, friends = Stacking.Read()
  if enemies == nil then
    return nil
  end
  if kind == "enemy" then
    return enemies
  end
  return friends
end

-- Stacking.State names the setting for the chat: "on", "off", "enemies only", "friendly units only"
-- or "unknown".
function Stacking.State()
  local enemies, friends = Stacking.Read()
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

-- Stacking.Set turns stacking on or off (true/false or "on"/"off") for one kind ("enemy" or
-- "friendly"), leaving the other as it is, or for both when no kind is given. It returns true, or
-- false and why (as SetNpcPlates: "invalid", "combat", "missing" or "failed").
function Stacking.Set(value, kind)
  if type(value) == "string" then
    value = Core.ParseOnOff(value)
  end
  if type(value) ~= "boolean" then
    return false, "invalid"
  end
  if Try(InCombatLockdown) == true then
    return false, "combat"
  end
  if Stacking.Read() == nil then
    return false, "missing"
  end
  local set = Field(C_CVar, "SetCVarBitfield")
  if type(set) ~= "function" then
    return false, "failed"
  end
  local enemy, friendly = Stacking.Bits()
  if kind ~= "friendly" then
    pcall(set, Stacking.cvar, enemy, value)
  end
  if kind ~= "enemy" then
    pcall(set, Stacking.cvar, friendly, value)
  end
  local enemies, friends = Stacking.Read()
  if (kind ~= "friendly" and enemies ~= value) or (kind ~= "enemy" and friends ~= value) then
    return false, "failed"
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

-- Stacking.Refused gives the message of a Set refusal.
function Stacking.Refused(why)
  if why == "invalid" then
    return "use /gfsnameplates stacking [enemy|friendly] on|off"
  elseif why == "missing" then
    return "this client has no nameplate stacking setting (" .. Stacking.cvar .. ")"
  end
  return NPC_PLATES_REFUSED[why] or tostring(why)
end

-- ---------------------------------------------------------------------------------------
-- Other nameplate settings of the game mirrored in the addon, so that everything is set in one
-- place: each is one bit of a bitfield CVar, indexed by an Enum (Blizzard_SettingsDefinitions_Frame/
-- Nameplates.lua). Not saved by the addon.

local GameBits = {
  -- In the order of the category page.
  list = {
    { key = "healthpercent", cvar = "nameplateInfoDisplay", enum = "NamePlateInfoDisplay",
      member = "CurrentHealthPercent" },
    { key = "casttarget", cvar = "nameplateCastBarDisplay", enum = "NamePlateCastBarDisplay", member = "SpellTarget" },
    { key = "threatcolor", cvar = "nameplateThreatDisplay", enum = "NamePlateThreatDisplay", member = "HealthBarColor" },
  },
  byKey = {},
}
for _, setting in ipairs(GameBits.list) do
  GameBits.byKey[setting.key] = setting
end

-- GameBits.Get returns true or false, or nil on a client without the setting, or where it cannot be
-- read.
function GameBits.Get(key)
  local setting = GameBits.byKey[key]
  local bit = Field(Field(Enum, setting.enum), setting.member)
  local read = Field(C_CVar, "GetCVarBitfield")
  if bit == nil or type(read) ~= "function" or Try(Field(C_CVar, "GetCVar"), setting.cvar) == nil then
    return nil
  end
  return Try(read, setting.cvar, bit) == true
end

-- GameBits.Set turns the setting on or off (true/false or "on"/"off"). It returns true, or false and
-- why (as SetNpcPlates: "invalid", "combat", "missing" or "failed").
function GameBits.Set(key, value)
  if type(value) == "string" then
    value = Core.ParseOnOff(value)
  end
  if type(value) ~= "boolean" then
    return false, "invalid"
  end
  if Try(InCombatLockdown) == true then
    return false, "combat"
  end
  if GameBits.Get(key) == nil then
    return false, "missing"
  end
  local setting = GameBits.byKey[key]
  local set = Field(C_CVar, "SetCVarBitfield")
  if type(set) == "function" then
    pcall(set, setting.cvar, Field(Field(Enum, setting.enum), setting.member), value)
  end
  if GameBits.Get(key) ~= value then
    return false, "failed"
  end
  return true
end

-- GameBits.Refused gives the message of a Set refusal.
function GameBits.Refused(key, why)
  if why == "invalid" then
    return string.format("use /gfsnameplates %s on or /gfsnameplates %s off", key, key)
  elseif why == "missing" then
    return "this client does not have this setting (" .. GameBits.byKey[key].cvar .. ")"
  end
  return NPC_PLATES_REFUSED[why] or tostring(why)
end

-- ---------------------------------------------------------------------------------------
-- Pet nameplates: two game settings (names confirmed in game on the Forever client), friendly
-- players' pets (yours included) and enemy pets. Shown in the addon's options; not saved by it.

local Pets = { cvars = { friendly = "nameplateShowFriendlyPlayerPets", enemy = "nameplateShowEnemyPets" } }

-- Pets.Get returns true or false for one kind ("friendly" or "enemy"), or nil when the client does
-- not have the setting (or it cannot be read).
function Pets.Get(kind)
  local value = Try(Field(C_CVar, "GetCVar"), Pets.cvars[kind])
  if value == nil then
    return nil
  end
  return value == "1"
end

-- Pets.Set turns one kind's plates on or off (true/false or "on"/"off"). It returns true, or false
-- and why (as SetNpcPlates: "invalid", "combat", "missing" or "failed").
function Pets.Set(value, kind)
  if type(value) == "string" then
    value = Core.ParseOnOff(value)
  end
  if type(value) ~= "boolean" or not Pets.cvars[kind] then
    return false, "invalid"
  end
  if Try(InCombatLockdown) == true then
    return false, "combat"
  end
  if Pets.Get(kind) == nil then
    return false, "missing"
  end
  local set = Field(C_CVar, "SetCVar")
  if type(set) ~= "function" or not pcall(set, Pets.cvars[kind], value and "1" or "0") or Pets.Get(kind) ~= value then
    return false, "failed"
  end
  Changed()
  return true
end

-- Pets.ApplyDefault shows both kinds' plates, once per install and per kind: a kind's marker is
-- saved only when the game took the value (not in combat), so it is tried again later otherwise,
-- and the player's own choice is never overwritten afterwards.
function Pets.ApplyDefault(saved)
  if type(saved) ~= "table" then
    return
  end
  for kind in pairs(Pets.cvars) do
    local marker = kind .. "petsdefaulted"
    if not saved[marker] and Pets.Set(true, kind) then
      saved[marker] = true
    end
  end
end

-- Pets.Refused gives the message of a Set refusal.
function Pets.Refused(why, kind)
  if why == "invalid" then
    return "use /gfsnameplates pets [friendly|enemy] on|off"
  elseif why == "missing" then
    return "this client has no such pet nameplates setting (" .. Pets.cvars[kind] .. ")"
  end
  return NPC_PLATES_REFUSED[why] or tostring(why)
end

-- ---------------------------------------------------------------------------------------
-- The game's "only show the name" option for friendly players removes their health bar, hurt or not:
-- the addon, which shows it while they are hurt, needs it off. While the addon is on, it is kept at
-- 0 (asked by the owner, so it is not an option); a change refused in combat is made at its end.

local FriendlyBars = { cvar = "nameplateShowOnlyNameForFriendlyPlayerUnits" }

function FriendlyBars.Sync()
  if not P.Enabled() or Try(InCombatLockdown) == true then
    return
  end
  local value = Try(Field(C_CVar, "GetCVar"), FriendlyBars.cvar)
  if value ~= nil and value ~= "0" then
    Try(Field(C_CVar, "SetCVar"), FriendlyBars.cvar, "0")
  end
end

P.FriendlyBars = FriendlyBars
P.Pets = Pets
P.EnemyMinions = EnemyMinions
P.GameBits = GameBits
P.NPC_PLATES_REFUSED = NPC_PLATES_REFUSED
P.NpcPlates = NpcPlates
P.ResetColor = ResetColor
P.ResetPage = ResetPage
P.SetColor = SetColor
P.SetFactor = SetFactor
P.SetFlag = SetFlag
P.SetNameFont = SetNameFont
P.SetNpcPlates = SetNpcPlates
P.SoftInteract = SoftInteract
P.Stacking = Stacking
