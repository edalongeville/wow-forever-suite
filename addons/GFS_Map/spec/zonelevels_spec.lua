local H = require("spec.helpers")

describe("region levels", function()
  local label, hook

  -- Logs in with the game's label on the world map; the label's SetText then runs our hook.
  local function login(level, names)
    label = { Name = {}, EvaluateLabels = function() end }
    local saved = H.MAPS
    H.MAPS = names or { [2548] = "Riverglades", [2482] = "Mont Hyjal", [1453] = "Hurlevent" }
    _G.UnitLevel = function() return level end
    _G.QuestDifficultyColors = { difficult = { r = 1, g = 1, b = 0 } }
    _G.GetQuestDifficultyColor = function(l) return { r = l, g = 0, b = 0 } end
    local ns = H.load({ map = { width = 1000, scale = 1, dataProviders = { [{}] = true, [{ Label = label }] = true } } })
    _G.hooksecurefunc = function(object, method, fn)
      if object == label.Name and method == "SetText" then hook = fn end
    end
    H.fire("ADDON_LOADED", "GFS_Map")
    H.fire("PLAYER_ENTERING_WORLD")
    H.MAPS = saved
    ns.zoneLevelText.SetTextColor = function(t, r) t.red = r end
    return ns
  end

  after_each(function()
    _G.UnitLevel, _G.QuestDifficultyColors, _G.GetQuestDifficultyColor, _G.WorldMapFrame = nil, nil, nil, nil
  end)

  it("follow the region's name, in the client's language, new regions included", function()
    local ns = login(40)
    hook(label.Name, "Riverglades")
    assert.are.equal("(36-44)", ns.zoneLevelText.text)
    hook(label.Name, "Mont Hyjal")
    assert.are.equal("(55-60)", ns.zoneLevelText.text)
  end)

  it("go with any other text: a city, no name, a name that has the game's own range", function()
    local ns = login(40)
    for _, other in ipairs({ "Hurlevent", "", "Riverglades (36-44)" }) do
      hook(label.Name, "Riverglades")
      hook(label.Name, other)
      assert.are.equal("", ns.zoneLevelText.text)
    end
    hook(label.Name, "Riverglades")
    hook(label.Name, nil)
    assert.are.equal("", ns.zoneLevelText.text)
  end)

  it("are coloured for the character's level", function()
    for level, red in pairs({ [20] = 36, [36] = 1, [44] = 1, [60] = 42 }) do
      local ns = login(level)
      hook(label.Name, "Riverglades")
      assert.are.equal(red, ns.zoneLevelText.red)
    end
  end)

  it("do nothing when the game's label is not found", function()
    local ns = H.login({ map = { width = 1000, scale = 1 } })
    assert.is_nil(ns.zoneLevelText)
  end)

  it("are valid ranges, for every region of Forever but Moonglade", function()
    local ns = H.load()
    for id, range in pairs(ns.ZONE_LEVELS) do
      assert.is_true(range[1] >= 1 and range[1] < range[2] and range[2] <= 60, "map " .. id)
    end
    for id = 1411, 1452 do
      if id ~= 1414 and id ~= 1415 and id ~= 1450 then assert.is_table(ns.ZONE_LEVELS[id], "map " .. id) end
    end
    for _, id in ipairs({ 2482, 2521, 2548, 2652 }) do assert.is_table(ns.ZONE_LEVELS[id], "map " .. id) end
  end)
end)
