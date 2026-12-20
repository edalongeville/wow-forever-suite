local H = require("spec.helpers")

describe("layer registry", function()
  it("registers the transports layer", function()
    local ns = H.load()
    assert.are.equal("transports", ns.layers[1].id)
    assert.are.equal(ns.layers[1], ns.Layer("transports"))
  end)

  it("refuses a second layer with the same id, or one without its functions", function()
    local ns = H.load()
    assert.has_error(function()
      ns.RegisterLayer({ id = "transports", points = {}, Art = print, Title = print, Lines = print })
    end)
    assert.has_error(function() ns.RegisterLayer({ id = "x", points = {} }) end)
    assert.has_no_error(function() ns.RegisterLayer({ id = "y", points = {}, Title = print, Lines = print }) end)
  end)

  it("gives every layer the shared settings, and keeps its own", function()
    local ns = H.load()
    ns.RegisterLayer({ id = "vendors", order = 20, points = {}, Art = print, Title = print, Lines = print,
      defaults = { onlyMine = true } })
    local s = ns.InitDB({}).settings
    for _, id in ipairs({ "transports", "vendors" }) do
      for k, v in pairs(ns.SHARED_DEFAULTS) do assert.are.equal(v, s.layers[id][k], id .. "." .. k) end
    end
    assert.is_true(s.layers.vendors.onlyMine)
    assert.is_true(s.layers.transports.kinds.boat)
    assert.are.equal("vendors", ns.layers[2].id)
  end)

  it("does not share the defaults' tables between saved settings", function()
    local ns = H.load()
    local a = ns.InitDB({}).settings
    a.layers.transports.kinds.boat = false
    local b = ns.InitDB({}).settings
    assert.is_true(b.layers.transports.kinds.boat)
  end)
end)

describe("shared visibility", function()
  local ns = H.load()
  local layer = ns.Layer("transports")
  local settings = ns.InitDB({}).settings
  local ls = settings.layers.transports
  local alliance = { side = "A", skyborne = false, factions = { A = true, H = false, N = true } }
  local function stop(t)
    t.kind = t.kind or "boat"
    return t
  end

  it("shows the factions ticked for the character", function()
    assert.is_true(ns.IsVisible(layer, stop({ side = "N" }), settings, alliance))
    assert.is_true(ns.IsVisible(layer, stop({ side = "A" }), settings, alliance))
    assert.is_false(ns.IsVisible(layer, stop({ side = "H" }), settings, alliance))
    alliance.factions.H, alliance.factions.N = true, false
    assert.is_true(ns.IsVisible(layer, stop({ side = "H" }), settings, alliance))
    assert.is_false(ns.IsVisible(layer, stop({ side = "N" }), settings, alliance))
    alliance.factions.H, alliance.factions.N = false, true
  end)

  it("hides everything of a disabled layer", function()
    ls.enabled = false
    assert.is_false(ns.IsVisible(layer, stop({ side = "N" }), settings, alliance))
    ls.enabled = true
  end)
end)

describe("locales", function()
  it("has a French string for every English one", function()
    local ns = H.load()
    for k in pairs(ns.Locales.enUS) do assert.is_string(ns.Locales.frFR[k], k) end
    for k in pairs(ns.Locales.frFR) do assert.is_string(ns.Locales.enUS[k], "unknown key " .. k) end
  end)

  it("keeps the same placeholders in French", function()
    local ns = H.load()
    for k, en in pairs(ns.Locales.enUS) do
      local _, a = en:gsub("%%s", "")
      local _, b = ns.Locales.frFR[k]:gsub("%%s", "")
      assert.are.equal(a, b, k)
    end
  end)

  it("has every layer's label and help", function()
    local ns = H.load()
    for _, layer in ipairs(ns.layers) do
      assert.is_string(ns.Locales.enUS[layer.label], layer.id)
      if layer.help then assert.is_string(ns.Locales.enUS[layer.help], layer.id) end
    end
  end)
end)

describe("grouping", function()
  local ns = H.load()
  local function pt(t) t.map, t.x, t.y, t.side = t.map or 1, t.x or 50, t.y or 50, t.side or "A"; return t end
  -- close: within 2 units on x
  local function Close(a, b) return math.abs(a.x - b.x) <= 2 end

  it("puts close points together, at the first one's place", function()
    local a, b, c = pt({ x = 10 }), pt({ x = 11 }), pt({ x = 20 })
    local groups = ns.Group({ a, b, c }, Close)
    assert.are.equal(2, #groups)
    assert.are.same({ a, b }, groups[1].points)
    assert.are.equal(10, groups[1].x)
    assert.are.same({ c }, groups[2].points)
  end)

  it("keeps every point apart when nothing is close", function()
    local groups = ns.Group({ pt({ x = 10 }), pt({ x = 11 }) }, function() return false end)
    assert.are.equal(2, #groups)
  end)

  it("colours a mixed group as both factions", function()
    local groups = ns.Group({ pt({ x = 10 }), pt({ x = 11, side = "H" }) }, Close)
    assert.are.equal("N", groups[1].side)
  end)

  it("names a grouping so a change can be seen", function()
    local a, b = pt({ x = 10 }), pt({ x = 11 })
    local together = ns.GroupingKey(ns.Group({ a, b }, Close))
    local apart = ns.GroupingKey(ns.Group({ a, b }, function() return false end))
    assert.are_not.equal(together, apart)
    assert.are.equal(together, ns.GroupingKey(ns.Group({ a, b }, Close)))
  end)

  it("shows each title when the grouped points have different ones", function()
    local layer = { Title = function(p) return p.title end, Lines = function(p) return { ns.Line(p.line) } end }
    local lines = ns.TooltipLines(layer, { points = { { title = "A", line = "1" }, { title = "B", line = "2" } } })
    assert.are.same({ "A", "1", "B", "2" }, { lines[1][1], lines[2][1], lines[3][1], lines[4][1] })
  end)
end)
