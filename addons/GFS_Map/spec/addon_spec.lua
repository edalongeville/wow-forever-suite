local H = require("spec.helpers")

-- whether any point of a pin's group passes pred
local function any(pin, pred)
  for _, p in ipairs(pin.group.points) do
    if pred(p) then return true end
  end
  return false
end

local function count(list, pred)
  local n = 0
  for _, e in ipairs(list) do
    if pred(e) then n = n + 1 end
  end
  return n
end

describe("saved settings", function()
  it("fills defaults and repairs bad values", function()
    local ns = H.load()
    local db = ns.InitDB({ settings = { scale = 2, map = { size = 999, alpha = "x", world = true, zone = false },
      layers = { transports = { minimap = false, kinds = { boat = false } }, gone = { enabled = false } } } })
    local s = db.settings
    assert.is_nil(s.scale) -- test-build setting dropped
    assert.are.same({ size = 28, alpha = 75, continent = true, zone = false, travel = true, notes = true, flights = true },
      s.map) -- world map setting dropped
    assert.are.same({ enabled = true, size = 30, alpha = 75 }, s.minimap)
    assert.is_nil(s.layers.transports.minimap)
    assert.is_false(s.layers.transports.kinds.boat)
    assert.is_true(s.layers.transports.kinds.zeppelin)
    assert.is_false(s.layers.gone.enabled) -- a layer removed later keeps its settings
  end)

  it("shows the character's faction and neutral by default, the other faction too without a faction", function()
    local ns = H.load()
    assert.are.same({ A = true, H = false, N = true }, ns.InitCharDB(nil, "A").factions)
    assert.are.same({ A = false, H = true, N = true }, ns.InitCharDB(nil, "H").factions)
    assert.are.same({ A = true, H = true, N = true }, ns.InitCharDB(nil, nil).factions)
    assert.are.same({ A = false, H = true, N = false },
      ns.InitCharDB({ factions = { A = false, H = true, N = false } }, "A").factions)
  end)
end)

describe("pins", function()
  it("puts the player's faction's and neutral stops on the maps at login", function()
    H.login({ faction = "Alliance" })
    assert.is_true(#H.pins.world > 0)
    assert.are.equal(#H.pins.world, #H.pins.minimap)
    assert.are.equal(0, count(H.pins.world, function(pin) return any(pin, function(p) return p.side == "H" end) end))
    assert.are.equal(0, count(H.pins.world, function(pin) return any(pin, function(p) return p.skyborne end) end))
    for _, p in ipairs(H.pins.world) do
      assert.is_true(p.x > 0 and p.x < 1 and p.y > 0 and p.y < 1)
    end
  end)

  it("follows the character's choice of factions", function()
    H.login({ faction = "Alliance", charSaved = { factions = { A = false, H = true, N = false } } })
    assert.is_true(#H.pins.world > 0)
    assert.are.equal(0, count(H.pins.world, function(pin) return any(pin, function(p) return p.side ~= "H" end) end))
  end)

  it("shows Skyborne-only stops to a Skyborne character", function()
    H.login({ faction = "Alliance", race = "Skyborne" })
    assert.is_true(count(H.pins.world, function(pin) return any(pin, function(p) return p.skyborne end) end) > 0)
  end)

  it("hides the minimap markers when they are off", function()
    H.login({ saved = { settings = { minimap = { enabled = false } } } })
    assert.are.equal(0, #H.pins.minimap)
    assert.is_true(#H.pins.world > 0)
  end)
end)

describe("kinds of map", function()
  local function open(kind)
    H.MAPS[5000] = "Test"
    local mapType = ({ world = 1, continent = 2, zone = 3 })[kind]
    _G.C_Map.GetMapInfo = function(id) return { name = "x", mapType = id == 5000 and mapType or 3 } end
    _G.WorldMapFrame = { GetMapID = function() return 5000 end, OnMapChanged = function() end }
    H.ns.HookMaps()
  end

  it("shows markers on regional and continent maps, never on the world map", function()
    for kind, expected in pairs({ zone = true, continent = true, world = false }) do
      H.login()
      open(kind)
      H.ns.RefreshPins()
      assert.are.equal(expected, #H.pins.world > 0, kind)
    end
  end)

  it("follows the settings for each kind of map", function()
    H.login({ saved = { settings = { map = { world = true, continent = false } } } })
    open("world")
    H.ns.RefreshPins()
    assert.are.equal(0, #H.pins.world)
    open("zone")
    H.ns.RefreshPins()
    assert.is_true(#H.pins.world > 0)
    open("continent")
    H.ns.RefreshPins()
    assert.are.equal(0, #H.pins.world)
  end)

  it("counts the Azeroth map (947) as the world map", function()
    H.login()
    _G.WorldMapFrame = { GetMapID = function() return 947 end }
    assert.are.equal("world", H.ns.ShownMapKind())
  end)
end)

describe("settings page", function()
  it("is registered with the game's Settings and shows the version", function()
    H.login()
    assert.are.equal("GFS Map", H.settings.category.name)
    local found = false
    for _, fs in ipairs(rawget(H.settings.panel, "texts") or {}) do
      if fs.text == "GFS Map 9.9.9" then found = true end
    end
    assert.is_true(found)
  end)

  -- CHARTER.md §3: name and version, separator, what the addon does, separator, the settings
  it("starts with the suite's header", function()
    local ns = H.login()
    local texts, textures = rawget(H.settings.panel, "texts"), rawget(H.settings.panel, "textures")
    local title, intro = texts[1], texts[2]
    assert.are.equal("GameFontNormalLarge", title.template)
    assert.are.equal("GFS Map 9.9.9", title.text)
    assert.are.equal(ns.L["OPTIONS_INTRO"], intro.text)
    local diamonds = {}
    for _, t in ipairs(textures) do
      if rawget(t, "rotation") then diamonds[#diamonds + 1] = t end
    end
    assert.are.equal(2, #diamonds)
    -- top to bottom (y grows negative): title, diamond, intro, diamond
    local function y(r) return r.points[1][5] end
    assert.is_true(y(title) > y(diamonds[1]))
    assert.is_true(y(diamonds[1]) > y(intro))
    assert.is_true(y(intro) > y(diamonds[2]))
  end)

  it("opens from /gfsmap and from the add-on menu by the minimap", function()
    H.login()
    SlashCmdList.GFSMAP("")
    assert.are.equal(42, H.settings.opened)
    H.settings.opened = nil
    _G.GFS_Map_OnAddonCompartmentClick("GFS_Map", "LeftButton")
    assert.are.equal(42, H.settings.opened)
    local toc = io.open("GFS_Map/GFS_Map.toc"):read("*a")
    assert.matches("## AddonCompartmentFunc: GFS_Map_OnAddonCompartmentClick", toc, 1, true)
  end)

  it("says in chat that it cannot open in combat, where the game blocks its panel", function()
    local ns = H.login()
    H.combat = true
    _G.GFS_Map_OnAddonCompartmentClick("GFS_Map", "LeftButton")
    assert.is_nil(H.settings.opened)
    assert.truthy(H.printed[#H.printed]:find(ns.L["The settings page can't open during combat."], 1, true))
    H.combat = false
    SlashCmdList.GFSMAP("")
    assert.are.equal(42, H.settings.opened)
  end)

  it("saves the checkboxes and sliders and redraws the markers", function()
    local ns = H.login({ faction = "Alliance" })
    local boxes, sliders = H.widgets("CheckButton"), H.widgets("Slider")
    -- checkboxes: continent, regional, minimap, Alliance, Horde, Neutral, Ships, Flight masters
    assert.are.equal(8, #boxes)
    assert.are.equal(4, #sliders)
    assert.is_true(boxes[4].checked)
    assert.is_false(boxes[5].checked)
    assert.is_true(boxes[7].checked)
    assert.is_true(boxes[8].checked)

    boxes[5].checked = true
    boxes[5]._scripts.OnClick(boxes[5])
    assert.is_true(ns.Player().factions.H)
    assert.is_true(GFS_MapCharDB.factions.H)
    assert.is_true(count(H.pins.world, function(pin) return any(pin, function(p) return p.side == "H" end) end) > 0)

    boxes[8].checked = false
    boxes[8]._scripts.OnClick(boxes[8])
    assert.is_false(ns.settings.layers.flights.enabled)

    boxes[3].checked = false
    boxes[3]._scripts.OnClick(boxes[3])
    assert.is_false(ns.settings.minimap.enabled)
    assert.are.equal(0, #H.pins.minimap)

    sliders[1]:SetValue(40)
    assert.are.equal(40, ns.settings.map.size)
    sliders[2]:SetValue(52)
    assert.are.equal(50, ns.settings.map.alpha) -- steps of 5
    sliders[3]:SetValue(20)
    assert.are.equal(20, ns.settings.minimap.size)
  end)
end)

describe("/gfsmap", function()
  it("toggles a layer", function()
    local ns = H.login()
    SlashCmdList.GFSMAP("transports")
    assert.is_false(ns.settings.layers.transports.enabled)
    assert.are.equal(0, #H.pins.world)
    SlashCmdList.GFSMAP("transports")
    assert.is_true(#H.pins.world > 0)
  end)

  it("hides a kind", function()
    H.login()
    SlashCmdList.GFSMAP("transports boat")
    assert.are.equal(0, count(H.pins.world, function(pin) return any(pin, function(p) return p.kind == "boat" end) end))
  end)

  it("resets the settings to their defaults", function()
    local ns = H.login({ faction = "Alliance" })
    ns.settings.map.size = 40
    ns.Player().factions.H = true
    SlashCmdList.GFSMAP("reset")
    assert.are.equal(28, ns.settings.map.size)
    assert.are.equal(28, GFS_MapDB.settings.map.size)
    assert.is_false(ns.Player().factions.H)
    assert.is_false(GFS_MapCharDB.factions.H)
  end)

  it("prints the help for an unknown command", function()
    H.login()
    SlashCmdList.GFSMAP("what")
    assert.matches("(transports, flights, markers)", H.printed[#H.printed], 1, true)
  end)

  it("prints the layer's help for an unknown layer word", function()
    H.login()
    SlashCmdList.GFSMAP("transports what")
    assert.matches("/gfsmap transports boat", H.printed[#H.printed], 1, true)
  end)
end)

describe("world map button", function()
  local function openMap(mapType)
    _G.C_Map.GetMapInfo = function() return { name = "x", mapType = mapType } end
    _G.WorldMapFrame = { GetMapID = function() return 5000 end, OnMapChanged = function() end }
  end

  local function login(opts)
    local ns = H.login(opts)
    openMap(3)
    ns.BuildMapButtons()
    local b = ns.mapButtons.travel
    b.shown = true
    b.Show = function(self) self.shown = true end
    b.Hide = function(self) self.shown = false end
    _G.GameTooltip = setmetatable({}, { __index = function() return function() end end })
    return ns, b
  end

  it("hides and shows the markers of the world map only, and saves the choice", function()
    local ns, b = login()
    b._scripts.OnClick(b)
    assert.is_false(ns.settings.map.travel)
    assert.is_true(ns.settings.map.notes)
    assert.is_false(GFS_MapDB.settings.map.travel)
    assert.are.equal(0, #H.pins.world)
    assert.is_true(#H.pins.minimap > 0)
    assert.is_true(b.shown)
    b._scripts.OnClick(b)
    assert.is_true(#H.pins.world > 0)
  end)

  it("keeps the markers hidden at the next login", function()
    H.login({ saved = { settings = { map = { travel = false } } } })
    assert.are.equal(0, #H.pins.world)
  end)

  it("takes over the choice made with the single button of 1.3", function()
    local map = H.login({ saved = { settings = { map = { shown = false } } } }).settings.map
    assert.are.same({ false, false, true }, { map.travel, map.notes, map.flights })
    assert.is_nil(map.shown)
  end)

  it("turns the notes on again after /gfsmap markers, while the travels' goes with its layer", function()
    local ns = login()
    local on = ns.settings.layers
    on.markers.enabled, on.transports.enabled = false, false
    local notes, travel = ns.mapButtons.notes.def, ns.mapButtons.travel.def
    assert.is_false(travel.Visible())
    assert.is_true(notes.Visible())
    assert.is_false(notes.IsOn())
    notes.Toggle()
    assert.is_true(on.markers.enabled and notes.IsOn())
  end)

  it("is only there on maps that can have markers", function()
    local ns, b = login()
    openMap(1)
    ns.RefreshPins()
    assert.is_false(b.shown)
    openMap(2)
    ns.RefreshPins()
    assert.is_true(b.shown)
    ns.settings.map.continent = false
    ns.RefreshPins()
    assert.is_false(b.shown)
  end)
end)

describe("personal notes", function()
  local function markers(list)
    local found = {}
    for _, pin in ipairs(list) do
      if pin.layer and pin.layer.id == "markers" then found[#found + 1] = pin end
    end
    return found
  end

  local function setup(opts)
    local ns = H.login(opts)
    local shown = {}
    _G.WorldMapFrame = { GetMapID = function() return 1439 end }
    _G.C_Map.GetMapInfo = function() return { name = "x", mapType = shown.type or 3 } end
    _G.IsAltKeyDown = function() return true end
    _G.StaticPopupDialogs = {}
    _G.StaticPopup_Show = function(which, _, _, data) shown.which, shown.data = which, data end
    return ns, shown
  end

  local function popup(shown, text)
    local box = { GetText = function() return text end }
    StaticPopupDialogs[shown.which].OnAccept({ editBox = box }, shown.data)
  end

  it("adds, renames and deletes a marker", function()
    local ns, shown = setup()
    assert.is_true(ns.MapClick("LeftButton", 0.25, 0.5))
    popup(shown, "  Copper  ")
    local p = GFS_MapCharDB.markers[1]
    assert.are.same({ map = 1439, x = 25, y = 50, side = "N", name = "Copper" }, p)
    assert.are.equal(1, #markers(H.pins.world))
    ns.EditMarker(p)
    popup(shown, "Iron")
    assert.are.equal("Iron", p.name)
    ns.EditMarker(p)
    StaticPopupDialogs[shown.which].OnAlt(nil, shown.data)
    StaticPopupDialogs[shown.which].OnAccept(nil, shown.data)
    assert.are.equal(0, #GFS_MapCharDB.markers)
    assert.are.equal(0, #markers(H.pins.world))
  end)

  it("is a small dot on a continent map and a bubble on a regional one", function()
    local ns, shown = setup({ charSaved = { markers = { { map = 1439, x = 10, y = 20, name = "Home" } } } })
    shown.type = 2
    ns.RefreshPins()
    assert.matches("dot$", markers(H.pins.world)[1].icon.icon.texture)
    shown.type = 3
    ns.RefreshPins()
    assert.matches("bubble$", markers(H.pins.world)[1].icon.icon.texture)
  end)

  it("tells how to add one left of the game's quest log button, only where it works", function()
    local ns, shown = setup()
    local toggle = {}
    _G.WorldMapFrame = { GetMapID = WorldMapFrame.GetMapID, SidePanelToggle = toggle }
    ns.BuildMarkerEditor()
    local hint, visible = ns.markerHint, nil
    assert.are.same({ "RIGHT", toggle, "LEFT", -4, 0 }, hint.points[1])
    hint.Show, hint.Hide = function() visible = true end, function() visible = false end
    ns.settings.map.notes = false
    ns.RefreshPins()
    assert.is_true(visible)
    shown.type = 2
    ns.RefreshPins()
    assert.is_false(visible)
  end)

  it("only adds with Alt, on a regional map, when these maps are ticked", function()
    local ns, shown = setup()
    assert.is_false(ns.MapClick("RightButton", 0.5, 0.5))
    shown.type = 2
    assert.is_false(ns.MapClick("LeftButton", 0.5, 0.5))
    shown.type = 3
    ns.settings.map.zone = false
    assert.is_false(ns.MapClick("LeftButton", 0.5, 0.5))
    ns.settings.map.zone = true
    _G.IsAltKeyDown = function() return false end
    assert.is_false(ns.MapClick("LeftButton", 0.5, 0.5))
  end)

  it("adds while the notes are hidden, and shows them again once saved", function()
    local ns, shown = setup()
    ns.settings.map.notes = false
    ns.RefreshPins()
    assert.is_true(ns.MapClick("LeftButton", 0.5, 0.5))
    assert.is_false(ns.settings.map.notes) -- not before the name is accepted
    popup(shown, "Copper")
    assert.is_true(ns.settings.map.notes)
    assert.are.equal(1, #markers(H.pins.world))
  end)

  it("keeps saved markers, whatever the factions ticked, through a reset", function()
    setup({ charSaved = { factions = { A = false, H = false, N = false },
      markers = { { map = 1439, x = 10, y = 20, name = "Home" }, { map = "bad" } } } })
    assert.are.equal(1, #GFS_MapCharDB.markers)
    assert.are.equal(1, #markers(H.pins.world))
    SlashCmdList.GFSMAP("reset")
    assert.are.equal("Home", GFS_MapCharDB.markers[1].name)
    assert.are.equal(1, #markers(H.pins.world))
  end)
end)
