-- GFS Nameplates: the settings layer (validate through Core, save, refresh) and the game settings
-- the addon can change. Loaded after Nameplates.lua, which shares what it needs in ns.Plate.

local _, ns = ...
local Core = ns.Core
local P = ns.Plate

local FLAG_DEFAULTS = P.FLAG_DEFAULTS
local Field = P.Field
local PartyQuest = P.PartyQuest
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

-- SetEnabled takes true/false or the text "on"/"off".
local function SetEnabled(value)
  if type(db) ~= "table" then
    return false
  end
  if type(value) == "string" then
    value = Core.ParseOnOff(value)
  end
  if type(value) ~= "boolean" then
    return false
  end
  db.enabled = value
  Changed()
  return true
end

-- SetCompact takes true/false or the text "on"/"off".
local function SetCompact(value)
  if type(db) ~= "table" then
    return false
  end
  if type(value) == "string" then
    value = Core.ParseOnOff(value)
  end
  if type(value) ~= "boolean" then
    return false
  end
  db.compact = value
  Changed()
  return true
end

-- SetColor takes r, g, b in 0..1.
local function SetColor(r, g, b)
  if type(db) ~= "table" or not Core.ValidColor({ r, g, b }) then
    return false
  end
  db.color = { r, g, b }
  Changed()
  return true
end

-- SetFriendColor takes r, g, b in 0..1.
local function SetFriendColor(r, g, b)
  if type(db) ~= "table" or not Core.ValidColor({ r, g, b }) then
    return false
  end
  db.friendcolor = { r, g, b }
  Changed()
  return true
end

-- SetGuildColor takes r, g, b in 0..1.
local function SetGuildColor(r, g, b)
  if type(db) ~= "table" or not Core.ValidColor({ r, g, b }) then
    return false
  end
  db.guildcolor = { r, g, b }
  Changed()
  return true
end

-- SetHostileColor takes r, g, b in 0..1.
local function SetHostileColor(r, g, b)
  if type(db) ~= "table" or not Core.ValidColor({ r, g, b }) then
    return false
  end
  db.hostilecolor = { r, g, b }
  Changed()
  return true
end

-- PartyQuest.SetColor takes r, g, b in 0..1.
function PartyQuest.SetColor(r, g, b)
  if type(db) ~= "table" or not Core.ValidColor({ r, g, b }) then
    return false
  end
  db.partyquestcolor = { r, g, b }
  Changed()
  return true
end

-- SetFlag sets one of FLAG_DEFAULTS from true/false or the text "on"/"off".
local function SetFlag(kind, value)
  if type(db) ~= "table" or FLAG_DEFAULTS[kind] == nil then
    return false
  end
  if type(value) == "string" then
    value = Core.ParseOnOff(value)
  end
  if type(value) ~= "boolean" then
    return false
  end
  db[kind] = value
  Changed()
  return true
end

-- FACTOR_KINDS are the size settings SetFactor accepts.
local FACTOR_KINDS = {
  chevsize = true, textsize = true, othersize = true, barsize = true, buffsize = true, otherbarsize = true,
  hostilechevsize = true, hostilesize = true, friendchevsize = true, guildchevsize = true,
  memberoutlinesize = true, friendoutlinesize = true, guildoutlinesize = true, hostileoutlinesize = true,
  npciconsize = true, npcsize = true, friendsize = true, guildsize = true, npciconalpha = true,
  partyquestchevsize = true, partyquestsize = true, partyquestoutlinesize = true, enemysize = true,
}

-- SetFactor sets one of FACTOR_KINDS from a number (the panel's slider) or a
-- text (the slash command).
local function SetFactor(kind, value)
  if type(db) ~= "table" or not FACTOR_KINDS[kind] then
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

-- SetGap sets one of Core.GAP_KINDS (namegap, othernamegap, hostilenamegap, partyquestnamegap, enemynamegap) from a
-- number (the panel's slider,
-- rounded to a whole point) or a text (the slash command, a whole number). Out of range or
-- invalid: refused, nothing changes.
local function SetGap(kind, value)
  if type(db) ~= "table" or not Core.GAP_KINDS[kind] then
    return false
  end
  local n
  if type(value) == "string" then
    n = Core.ParseGap(value)
  else
    n = Core.SnapGap(value)
  end
  if not n then
    return false
  end
  db[kind] = n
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
  db.color = Core.CopyDefaultColor()
  Changed()
  return true
end

-- ResetPage puts the settings of one options page back to their defaults (its Reset button;
-- Core.PAGE_KEYS: "main", "players", "quests", "npcs" or "enemies"), and nothing else.
local function ResetPage(page)
  if not Core.ResetPage(db, page) then
    return false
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
-- nameplateMotion). The addon sets both at once. Like the friendly NPC plates, a game setting the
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

-- Stacking.Get returns true (both stack), false (one or none does) or nil (no such setting).
function Stacking.Get()
  local enemies, friends = Stacking.Read()
  if enemies == nil then
    return nil
  end
  return enemies and friends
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

-- Stacking.Set turns stacking on or off (true/false or "on"/"off") for both enemy and friendly
-- units. It returns true, or false and why (as SetNpcPlates: "invalid", "combat", "missing" or
-- "failed").
function Stacking.Set(value)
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
  for _, bit in ipairs({ Stacking.Bits() }) do
    pcall(set, Stacking.cvar, bit, value)
  end
  local enemies, friends = Stacking.Read()
  if enemies ~= value or friends ~= value then
    return false, "failed"
  end
  return true
end

-- Stacking.Refused gives the message of a Set refusal.
function Stacking.Refused(why)
  if why == "invalid" then
    return "use /gfsnameplates stacking on or /gfsnameplates stacking off"
  elseif why == "missing" then
    return "this client has no nameplate stacking setting (" .. Stacking.cvar .. ")"
  end
  return NPC_PLATES_REFUSED[why] or tostring(why)
end

P.FACTOR_KINDS = FACTOR_KINDS
P.NPC_PLATES_REFUSED = NPC_PLATES_REFUSED
P.NpcPlates = NpcPlates
P.ResetColor = ResetColor
P.ResetPage = ResetPage
P.SetColor = SetColor
P.SetCompact = SetCompact
P.SetEnabled = SetEnabled
P.SetFactor = SetFactor
P.SetFlag = SetFlag
P.SetFriendColor = SetFriendColor
P.SetGap = SetGap
P.SetGuildColor = SetGuildColor
P.SetHostileColor = SetHostileColor
P.SetNameFont = SetNameFont
P.SetNpcPlates = SetNpcPlates
P.SoftInteract = SoftInteract
P.Stacking = Stacking
