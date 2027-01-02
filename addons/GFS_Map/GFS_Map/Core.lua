-- Saved settings, the player's faction and race, events and the /gfsmap command.
local ADDON, ns = ...
local L = ns.L

-- Account-wide settings (GFS_MapDB.settings):
--   map     = { size (px), alpha (%), continent, zone (shown on those map kinds; never the world map),
--               travel, notes, flights (the buttons on the world map) }
--   minimap = { enabled, size (px), alpha (%) }
--   layers  = { [layer id] = { enabled, <layer's own> } }
-- Per character (GFS_MapCharDB): factions = { A, H, N = shown }, by default the character's
-- own faction and neutral.
ns.LIMITS = { size = { 12, 48 }, alpha = { 10, 100 } }
local DEFAULTS = {
  map = { size = 28, alpha = 75, continent = true, zone = true, travel = true, notes = true, flights = true },
  minimap = { enabled = true, size = 30, alpha = 75 },
}

-- Puts `defaults` into `t` where `t` has nothing of the same type (recursively).
local function Fill(t, defaults)
  for k, v in pairs(defaults) do
    if type(v) == "table" then
      if type(t[k]) ~= "table" then t[k] = {} end
      Fill(t[k], v)
    elseif type(t[k]) ~= type(v) then
      t[k] = v
    end
  end
end

local function Clamp(t, key, limits, default)
  local v = t[key]
  if v < limits[1] or v > limits[2] then t[key] = default end
end

-- Fills the missing settings with their defaults; drops values of the wrong type or out of range.
function ns.InitDB(saved)
  local db = type(saved) == "table" and saved or {}
  local s = type(db.settings) == "table" and db.settings or {}
  s.scale = nil -- setting of the test builds, replaced by map/minimap sizes
  local map = type(s.map) == "table" and s.map or {}
  if map.shown == false then map.travel, map.notes = false, false end -- one button until 1.3
  map.shown = nil
  Fill(s, DEFAULTS)
  s.map.world = nil -- markers on the world map were dropped
  for _, part in ipairs({ "map", "minimap" }) do
    Clamp(s[part], "size", ns.LIMITS.size, DEFAULTS[part].size)
    Clamp(s[part], "alpha", ns.LIMITS.alpha, DEFAULTS[part].alpha)
  end
  if type(s.layers) ~= "table" then s.layers = {} end
  for _, layer in ipairs(ns.layers) do
    if type(s.layers[layer.id]) ~= "table" then s.layers[layer.id] = {} end
    local ls = s.layers[layer.id]
    ls.minimap, ls.continent, ls.otherFaction = nil, nil, nil -- settings of the test builds, now shared
    Fill(ls, ns.SHARED_DEFAULTS)
    if layer.defaults then Fill(ls, layer.defaults) end
  end
  db.settings = s
  ns.settings = s
  return db
end

local player = { side = nil, skyborne = false, factions = { A = true, H = true, N = true } }
function ns.Player() return player end

-- The character's choice of factions. side: the character's faction ("A", "H" or nil), for the
-- defaults the first time.
function ns.InitCharDB(saved, side)
  local db = type(saved) == "table" and saved or {}
  local f = type(db.factions) == "table" and db.factions or { A = side ~= "H", H = side ~= "A", N = true }
  for _, k in ipairs({ "A", "H", "N" }) do
    if type(f[k]) ~= "boolean" then f[k] = true end
  end
  db.factions = f
  player.factions = f
  for _, layer in ipairs(ns.layers) do
    if layer.LoadChar then layer.LoadChar(db) end
  end
  return db
end

local function UpdatePlayer()
  local faction = ns.Try(UnitFactionGroup, "player")
  player.side = (faction == "Alliance" and "A") or (faction == "Horde" and "H") or nil
  local _, raceFile = ns.Try(UnitRace, "player")
  player.skyborne = type(raceFile) == "string" and raceFile:find("Skyborne", 1, true) ~= nil
end

local function OnOff(v) return v and L["on"] or L["off"] end

local function Help(layer)
  if layer and layer.help then
    ns.Print(L[layer.help])
    return
  end
  local ids = {}
  for _, l in ipairs(ns.layers) do ids[#ids + 1] = l.id end
  ns.Print(L["HELP"]:format(table.concat(ids, ", ")))
end

-- Returns whether a setting changed.
local function LayerCommand(layer, arg)
  local word, rest = arg:match("^(%S*)%s*(.-)$")
  word = word:lower()
  local ls = ns.settings.layers[layer.id]
  local name = L[layer.label]
  if word == "" then
    ls.enabled = not ls.enabled
    ns.Print(L["%s: %s."]:format(name, OnOff(ls.enabled)))
  elseif layer.commands and layer.commands[word] then
    ns.Print(name .. " - " .. layer.commands[word](ls, rest))
  else
    Help(layer)
    return false
  end
  return true
end

-- After any setting changed: the maps and the settings page show it.
function ns.SettingsChanged()
  ns.RefreshPins()
  if ns.RefreshOptions then ns.RefreshOptions() end
end

function ns.Command(msg)
  local cmd, arg = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
  cmd = cmd:lower()
  local layer = ns.Layer(cmd)
  if cmd == "" then
    ns.OpenOptions()
    return
  elseif layer then
    if not LayerCommand(layer, arg) then return end
  elseif cmd == "reset" then
    GFS_MapDB = ns.InitDB({})
    GFS_MapCharDB.factions = nil -- only the settings: what layers saved (markers) stays
    GFS_MapCharDB = ns.InitCharDB(GFS_MapCharDB, player.side)
    ns.Print(L["Settings reset."])
  else
    Help()
    return
  end
  ns.SettingsChanged()
end

-- The game's add-on menu (the button by the minimap): `## AddonCompartmentFunc` names this global.
function GFS_Map_OnAddonCompartmentClick()
  ns.OpenOptions()
end

-- Layers that read their points from the game.
local function LoadLayers()
  for _, layer in ipairs(ns.layers) do
    if layer.Load then layer.Load() end
  end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:SetScript("OnEvent", function(_, event, name)
  if event == "ADDON_LOADED" then
    if name ~= ADDON then return end
    GFS_MapDB = ns.InitDB(GFS_MapDB)
    frame:UnregisterEvent("ADDON_LOADED")
  elseif event == "PLAYER_ENTERING_WORLD" then
    UpdatePlayer()
    GFS_MapCharDB = ns.InitCharDB(GFS_MapCharDB, player.side)
    ns.HookMaps()
    ns.HookZoneLevels()
    ns.BuildMapButtons()
    ns.BuildMarkerEditor()
    ns.BuildOptions()
    for _, layer in ipairs(ns.layers) do
      for _, e in ipairs(layer.events or {}) do ns.Try(frame.RegisterEvent, frame, e) end
    end
    LoadLayers()
    ns.RefreshPins()
  else
    LoadLayers()
    ns.RefreshPins()
  end
end)

SLASH_GFSMAP1 = "/gfsmap"
SlashCmdList.GFSMAP = ns.Command
