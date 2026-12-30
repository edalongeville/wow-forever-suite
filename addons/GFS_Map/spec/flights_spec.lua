local helpers = require("spec.helpers")

local function node(id, name, faction, undiscovered, x)
  return { nodeID = id, name = name, faction = faction, isUndiscovered = undiscovered, position = { x = x or 0.5, y = 0.5 } }
end

describe("flight masters", function()
  local taxi = { [1439] = { node(1, "Auberdine", 2, false), node(2, "Zoram", 1, false, 0.1), node(3, "Havre", 0, true, 0.9) } }

  local function flights(ns)
    local names = {}
    for _, pin in ipairs(helpers.pins.world) do
      if pin.layer.id == "flights" then
        for _, p in ipairs(pin.group.points) do names[p.name] = p end
      end
    end
    return names, ns
  end

  it("shows the character's faction and neutral masters, discovered or not", function()
    local ns = helpers.login({ locale = "frFR", taxi = taxi, zones = { 1439 } })
    local names = flights(ns)
    assert.is_truthy(names.Auberdine)
    assert.is_truthy(names.Havre)
    assert.is_nil(names.Zoram)
    local lines = ns.Layer("flights").Lines(names.Havre)
    assert.are.equal("Maître de vol", lines[1][1])
    assert.are.equal("Pas encore découvert", lines[2][1])
  end)

  it("uses the game's icon for the node, alone", function()
    local n = node(1, "Auberdine", 2, false)
    n.atlasName = "TaxiNode_Alliance"
    local ns = helpers.login({ taxi = { [1439] = { n } }, zones = { 1439 } })
    local layer = ns.Layer("flights")
    local texture, scale, atlas = layer.Icon(layer.points[1])
    assert.are.same({ "TaxiNode_Alliance", 0.5, true }, { texture, scale, atlas })
  end)

  it("lists a node once, whatever the number of maps giving it", function()
    local ns = helpers.login({ taxi = { [1439] = taxi[1439], [1440] = taxi[1439] }, zones = { 1439, 1440 } })
    assert.are.equal(3, #ns.Layer("flights").points)
  end)

  it("stays off the minimap", function()
    helpers.login({ taxi = taxi, zones = { 1439 } })
    for _, pin in ipairs(helpers.pins.minimap) do assert.are_not.equal("Havre", pin.stop.name) end
    assert.is_truthy(next((flights())))
  end)

  it("has its own world map button", function()
    local ns = helpers.login({ taxi = taxi, zones = { 1439 } })
    ns.settings.map.flights = false
    ns.RefreshPins()
    assert.is_nil(next((flights())))
    assert.is_true(#helpers.pins.world > 0)
    ns.settings.map.flights, ns.settings.map.travel = true, false
    ns.RefreshPins()
    assert.is_truthy(next((flights())))
    for _, pin in ipairs(helpers.pins.world) do assert.are.equal("flights", pin.layer.id) end
  end)

  it("draws under the other layers on the world map", function()
    helpers.login({ taxi = taxi, zones = { 1439 } })
    for _, pin in ipairs(helpers.pins.world) do
      assert.are.equal(pin.layer.id == "flights" and "PIN_FRAME_LEVEL_FLIGHT_POINT" or nil, pin.level)
    end
  end)

  it("can be turned off", function()
    local ns = helpers.login({ taxi = taxi, zones = { 1439 } })
    ns.Command("flights")
    assert.is_nil(next((flights(ns))))
  end)
end)
