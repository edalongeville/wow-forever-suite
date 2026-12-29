-- Every saved setting, described once: its kind, page, default and limits.

local _, ns = ...
local Core = ns.Core

-- DEFAULT_CLASSCOLOR is the default of the class colour setting (on).
Core.DEFAULT_CLASSCOLOR = true

-- SETTINGS describes every saved setting once: its key, its kind ("flag", "color", "factor",
-- "gap" or "font"), the options page whose Reset button it belongs to, its default and, for a
-- factor, its limits when they are not MIN_FACTOR to DEFAULT_MAX_FACTOR. InitDB, ResetPage, the
-- getters, the setters and the slash command read it. The data the addon keeps (npcplatesnoticed)
-- is not a setting.
local function flagSetting(key, page, default)
  return { key = key, kind = "flag", page = page, default = default ~= false }
end
local function colorSetting(key, page, default)
  return { key = key, kind = "color", page = page, default = default }
end
local function factorSetting(key, page, default, min, max)
  return { key = key, kind = "factor", page = page, default = default, min = min, max = max }
end

Core.SETTINGS = {
  flagSetting("enabled", "main"),
  { key = "font", kind = "font", page = "main", default = Core.DEFAULT_FONT },

  flagSetting("compact", "players"),
  colorSetting("color", "players", Core.DEFAULT_COLOR),
  colorSetting("friendcolor", "players", Core.DEFAULT_FRIEND_COLOR),
  flagSetting("memberchevron", "players"),
  flagSetting("friendchevron", "players"),
  flagSetting("bnetfriends", "players"),
  colorSetting("guildcolor", "players", Core.DEFAULT_GUILD_COLOR),
  flagSetting("guildchevron", "players"),
  flagSetting("classcolor", "players", Core.DEFAULT_CLASSCOLOR),
  flagSetting("showlevel", "players"),
  factorSetting("chevsize", "players", 3, nil, 5),
  factorSetting("textsize", "players", 1.1),
  factorSetting("othersize", "players", 1.1),
  factorSetting("barsize", "players", 1, 0.5, 1.5),
  factorSetting("otherbarsize", "players", 1, 0.5, 1.5),
  factorSetting("friendbarsize", "players", 1, 0.5, 1.5),
  factorSetting("guildbarsize", "players", 1, 0.5, 1.5),
  factorSetting("memberoutlinesize", "players", 2, 0, 5),
  factorSetting("friendsize", "players", 1.1),
  factorSetting("guildsize", "players", 1.1),

  colorSetting("hostilecolor", "units", Core.DEFAULT_HOSTILE_COLOR),
  factorSetting("hostilechevsize", "units", 3, nil, 5),
  factorSetting("hostilesize", "units", 1),
  factorSetting("hostileoutlinesize", "units", 2, 0, 5),
  colorSetting("partyquestcolor", "units", Core.DEFAULT_PARTYQUEST_COLOR),
  factorSetting("partyquestchevsize", "units", 3, nil, 5),
  factorSetting("partyquestsize", "units", 1),
  factorSetting("partyquestoutlinesize", "units", 2, 0, 5),

  flagSetting("npcicons", "npcs"),
  flagSetting("npccompact", "npcs"),
  factorSetting("npcsize", "npcs", 1),
  factorSetting("npciconsize", "npcs", 5, nil, 15),
  factorSetting("npciconalpha", "npcs", 0.8, 0.1, 1),

  factorSetting("enemysize", "units", 1),
  -- The size of enemies' whole plates in dungeons and raids (Dungeon.lua); 1 = the game's.
  factorSetting("dungeonscale", "units", 1, 0.5, 1),
  -- Enemy totem icons (Totems.lua).
  flagSetting("totemicons", "units"),
  factorSetting("totemiconsize", "units", 2, nil, 5),
  -- The marker of the focus's target (Focus.lua).
  flagSetting("focus", "units"),
  colorSetting("focuscolor", "units", Core.DEFAULT_FOCUS_COLOR),
  factorSetting("focuschevsize", "units", 3, nil, 5),
  factorSetting("focusoutlinesize", "units", 2, 0, 5),
  -- Lighter plates for the other friendly players in the capital cities.
  flagSetting("capitallight", "players"),
  -- Or those plates hidden altogether: never on together with capitallight (EXCLUSIVE_FLAGS).
  flagSetting("capitalhidden", "players", false),
  -- The opacity of the discreet plates (capitallight).
  factorSetting("capitalalpha", "players", 0.5, 0.1, 1),
}

-- BY_KEY: key -> its SETTINGS entry. PAGE_KEYS: page -> its setting keys.
Core.BY_KEY, Core.PAGE_KEYS = {}, {}
for _, s in ipairs(Core.SETTINGS) do
  Core.BY_KEY[s.key] = s
  Core.PAGE_KEYS[s.page] = Core.PAGE_KEYS[s.page] or {}
  table.insert(Core.PAGE_KEYS[s.page], s.key)
end

-- CopyDefault returns a new table holding the default of the colour setting key.
function Core.CopyDefault(key)
  local d = Core.BY_KEY[key].default
  return { d[1], d[2], d[3] }
end

-- validSetting is true when v is a value the setting s accepts.
local function validSetting(s, v)
  if s.kind == "flag" then
    return type(v) == "boolean"
  elseif s.kind == "color" then
    return Core.ValidColor(v)
  elseif s.kind == "factor" then
    return Core.ValidFactor(v, s.key)
  end
  return Core.ValidFont(v)
end

-- InitDB fills the defaults of the saved settings in place and returns db (a new table when
-- db is not a table). Invalid values are replaced by their default.
function Core.InitDB(db)
  if type(db) ~= "table" then
    db = {}
  end
  for _, s in ipairs(Core.SETTINGS) do
    local v = db[s.key]
    if s.kind == "color" then
      -- Always a table of our own, of three numbers.
      db[s.key] = validSetting(s, v) and { v[1], v[2], v[3] } or Core.CopyDefault(s.key)
    elseif not validSetting(s, v) then
      db[s.key] = s.default
    end
  end
  return db
end

-- ResetPage puts the settings of the options page page (a key of PAGE_KEYS) back to their
-- defaults in db, and leaves every other setting as it is. It returns false (nothing changed)
-- for an unknown page or a db that is not a table.
function Core.ResetPage(db, page)
  local keys = type(page) == "string" and Core.PAGE_KEYS[page] or nil
  if type(db) ~= "table" or not keys then
    return false
  end
  for _, key in ipairs(keys) do
    db[key] = nil
  end
  Core.InitDB(db)
  return true
end
