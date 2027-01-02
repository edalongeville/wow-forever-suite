-- A stubbed WoW API, enough to load the addon files and drive them.
local M = {}

-- Area and map names the stubbed client knows (in French, to check they are used).
M.AREAS = { [442] = "Auberdine", [150] = "Port de Menethil", [271] = "Austrivage", [17203] = "Port de Hurlevent" }
M.MAPS = { [1439] = "Sombrivage", [1437] = "Les Paluns", [1453] = "Hurlevent" }

local noop = function() end

-- A frame: scripts and events are kept; SetValue/SetChecked/SetText keep their value (SetValue runs
-- OnValueChanged, as in the game); any other method does nothing.
local function newFrame(kind)
  local f = { _scripts = {}, _events = {}, kind = kind }
  local methods = {}
  function methods.SetScript(self, n, fn) self._scripts[n] = fn end
  function methods.HookScript(self, n, fn) self._scripts[n] = fn end
  function methods.SetValue(self, v)
    self.value = v
    if self._scripts.OnValueChanged then self._scripts.OnValueChanged(self, v) end
  end
  function methods.SetChecked(self, v) self.checked = v end
  function methods.GetChecked(self) return self.checked end
  function methods.CreateFontString(self, _, _, template)
    local fs = setmetatable({ template = template, points = {} }, { __index = function() return noop end })
    fs.SetText = function(t, text) t.text = text end
    fs.SetPoint = function(t, ...) t.points[#t.points + 1] = { ... } end
    local texts = rawget(self, "texts") or {}
    texts[#texts + 1] = fs
    rawset(self, "texts", texts)
    return fs
  end
  function methods.RegisterEvent(self, e) self._events[e] = true end
  function methods.UnregisterEvent(self, e) self._events[e] = nil end
  -- textures are listed on their parent in creation order, like the font strings
  function methods.CreateTexture(self)
    local t = setmetatable({ points = {} }, { __index = function() return noop end })
    t.SetPoint = function(tex, ...) tex.points[#tex.points + 1] = { ... } end
    t.SetRotation = function(tex, r) tex.rotation = r end
    t.SetTexture = function(tex, v) tex.texture = v end
    local textures = rawget(self, "textures") or {}
    textures[#textures + 1] = t
    rawset(self, "textures", textures)
    return t
  end
  for _, name in ipairs({ "EnableMouse", "RegisterForClicks", "SetSize", "SetPoint", "SetAllPoints", "Hide", "Show", "SetAlpha" }) do
    methods[name] = function() end
  end
  function methods.GetCenter() return 0 end
  return setmetatable(f, { __index = function(_, k) return methods[k] or noop end })
end

-- Loads the addon's files (not the libraries) into a fresh namespace, the way the game does.
function M.load(opts)
  opts = opts or {}
  M.frames, M.printed, M.pins = {}, {}, { world = {}, minimap = {} }
  _G.GetLocale = function() return opts.locale or "enUS" end
  _G.C_Map = {
    GetAreaInfo = function(id) return M.AREAS[id] end,
    GetMapInfo = function(id) return M.MAPS[id] and { name = M.MAPS[id] } end,
  }
  -- opts.taxi[mapID]: the flight masters the game lists on that map; opts.zones: the zones of Azeroth
  _G.C_TaxiMap = { GetTaxiNodesForMap = function(id) return (opts.taxi or {})[id] or {} end }
  _G.C_Map.GetMapChildrenInfo = function()
    local out = {}
    for _, id in ipairs(opts.zones or {}) do out[#out + 1] = { mapID = id } end
    return out
  end
  _G.C_Texture = { GetAtlasInfo = function() return {} end }
  _G.CreateFrame = function(kind)
    local f = newFrame(kind)
    M.frames[#M.frames + 1] = f
    return f
  end
  _G.UIParent = newFrame()
  _G.UnitFactionGroup = function() return opts.faction or "Alliance" end
  _G.UnitRace = function() return "Race", opts.race or "Human" end
  _G.FACTION_ALLIANCE, _G.FACTION_HORDE = "Alliance", "Horde"
  _G.HBD_PINS_WORLDMAP_SHOW_PARENT, _G.HBD_PINS_WORLDMAP_SHOW_CONTINENT = 1, 2
  _G.SlashCmdList = {}
  _G.GFS_MapDB = opts.saved
  _G.GFS_MapCharDB = opts.charSaved
  M.combat = false
  _G.InCombatLockdown = function() return M.combat end
  -- the game's Settings panel
  M.settings = { opened = nil, category = nil }
  _G.Settings = {
    RegisterCanvasLayoutCategory = function(panel, name)
      M.settings.panel = panel
      return { name = name, GetID = function() return 42 end }
    end,
    RegisterAddOnCategory = function(cat) M.settings.category = cat end,
    OpenToCategory = function(id) M.settings.opened = id end,
  }
  _G.SettingsPanel = nil
  _G.C_AddOns = { GetAddOnMetadata = function(_, key) return key == "Version" and "9.9.9" or nil end }
  _G.print = function(msg) M.printed[#M.printed + 1] = msg end
  local pinsLib = {
    RemoveAllWorldMapIcons = function() M.pins.world = {} end,
    RemoveAllMinimapIcons = function() M.pins.minimap = {} end,
    AddWorldMapIconMap = function(_, _, icon, map, x, y, flag, level)
      M.pins.world[#M.pins.world + 1] = { stop = icon.group.points[1], group = icon.group, layer = icon.layer, icon = icon,
        map = map, x = x, y = y, flag = flag, level = level }
    end,
    AddMinimapIconMap = function(_, _, icon, map, x, y)
      M.pins.minimap[#M.pins.minimap + 1] = { stop = icon.group.points[1], group = icon.group, map = map, x = x, y = y }
    end,
  }
  -- HereBeDragons: every zone is its own 1000-yard square (its map ID as instance), on its own map only
  pinsLib.GetWorldCoordinatesFromZone = function(_, x, y, map) return x * 1000, y * 1000, map end
  pinsLib.GetZoneCoordinatesFromWorldInstance = function(_, x, y, inst, map)
    if inst == map then return x / 1000, y / 1000 end
  end
  _G.LibStub = function() return pinsLib end
  -- an open world map, when asked: opts.map = { width = canvas pixels, scale = zoom }
  M.hooks = {}
  _G.hooksecurefunc = function(_, method, fn) M.hooks[method] = fn end
  if opts.map then
    M.map = opts.map
    _G.WorldMapFrame = {
      GetMapID = function() return 1439 end,
      GetCanvas = function()
        return { GetWidth = function() return M.map.width end, GetHeight = function() return M.map.width end }
      end,
      GetCanvasScale = function() return M.map.scale end,
      dataProviders = opts.map.dataProviders,
      OnMapChanged = function() end, OnCanvasScaleChanged = function() end,
    }
  else
    _G.WorldMapFrame = nil
  end

  _G.GFS_MapBar = nil
  local ns = {}
  for _, file in ipairs({ "Locales", "Util", "Layers", "Data/Transports", "Data/ZoneLevels", "Layers/Transports",
    "Layers/Flights", "Layers/Markers", "Pins",
    "ZoneLevels", "Shared/MapBar", "MapButton", "MarkerEditor", "Options", "Core" }) do
    local chunk = assert(loadfile("GFS_Map/" .. file .. ".lua"))
    chunk("GFS_Map", ns)
  end
  M.events = M.frames[#M.frames] -- Core's event frame is the last one made at load
  M.ns = ns
  return ns
end

function M.fire(event, ...)
  M.events._scripts.OnEvent(M.events, event, ...)
end

-- Loads the addon and logs in.
function M.login(opts)
  local ns = M.load(opts)
  M.fire("ADDON_LOADED", "GFS_Map")
  M.fire("PLAYER_ENTERING_WORLD")
  return ns
end

-- The settings page's widgets: checkboxes and sliders, in the order they were made.
function M.widgets(kind)
  local list = {}
  for _, f in ipairs(M.frames) do
    if f.kind == kind then list[#list + 1] = f end
  end
  return list
end

return M
