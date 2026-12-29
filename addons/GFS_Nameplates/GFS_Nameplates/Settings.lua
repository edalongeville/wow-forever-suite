-- The settings layer: validate through Core, save, refresh. The game's own settings the addon can
-- change are in GameSettings.lua.

local _, ns = ...
local Core = ns.Core
local P = ns.Plate

local RefreshAll = P.RefreshAll
local SafeCall = P.SafeCall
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
-- Core.PAGE_KEYS: "main", "players", "units" or "npcs", and "pets"), and nothing else.
local function ResetPage(page)
  if page == "pets" then
    -- No saved setting of ours: the game's two, back to on.
    if type(db) ~= "table" then
      return false
    end
    db.friendlypetsdefaulted, db.enemypetsdefaulted = nil, nil
    P.Pets.ApplyDefault(db)
    Changed()
    return true
  end
  if not Core.ResetPage(db, page) then
    return false
  end
  if page == "main" then
    db.stackingdefaulted = nil
    P.Stacking.ApplyDefault(db)
  end
  Changed()
  return true
end

P.Changed = Changed
P.ResetColor = ResetColor
P.ResetPage = ResetPage
P.SetColor = SetColor
P.SetFactor = SetFactor
P.SetFlag = SetFlag
P.SetNameFont = SetNameFont
