-- The bar's text and the place of the minimap's widgets.
local H = dofile("spec/helpers.lua")

local function bar()
  local fs = _G.MinimapCluster.ZoneTextButton._fontStrings
  return fs[1], fs[2], fs[3]
end

describe("the two lines", function()
  it("shows the region in white and the place in the game's colour", function()
    H.load({ region = "Arathi Highlands", place = "Refuge Pointe" })
    local top, bottom, whole = bar()
    assert.are.equal("Arathi Highlands", top._text)
    assert.are.same({ 1, 1, 1 }, top._textColor)
    assert.are.equal("Refuge Pointe", bottom._text)
    assert.are.same({ 1, 0.7, 0 }, bottom._textColor)
    assert.are.equal("", whole._text)
    assert.are.equal("GameFontHighlightSmall", top._template)
    assert.are.equal("GameFontHighlightMedium", bottom._template)
  end)

  it("gives both lines to a place too long for one", function()
    local long = ("x"):rep(40)
    H.load({ region = "Arathi Highlands", place = long })
    local top, bottom, whole = bar()
    assert.are.same({ "", "", long }, { top._text, bottom._text, whole._text })
    assert.are.equal("GameFontHighlight", whole._template)
  end)

  it("writes a region without a place once, in the game's colour", function()
    H.load({ region = "Swamp of Sorrows", place = "Swamp of Sorrows" })
    local top, bottom, whole = bar()
    assert.are.same({ "", "", "Swamp of Sorrows" }, { top._text, bottom._text, whole._text })
    assert.are.same({ 1, 0.7, 0 }, whole._textColor)
    assert.are.equal("GameFontHighlightMedium", whole._template)
  end)

  it("follows the player, and hides the game's own text", function()
    H.load()
    H.region, H.place = "Durotar", "Razor Hill"
    _G.Minimap_Update()
    assert.are.equal("Razor Hill", select(2, bar())._text)
    assert.are.equal(0, _G.MinimapZoneText._alpha)
  end)
end)

describe("the group finder's eye", function()
  -- does a w x h box centred on x, y touch the eye? All from the map's centre.
  local function touches(G, scale, eyeScale, x, y, w, h)
    local dx = math.max(0, math.abs(x - G.EYE_X * scale) - w / 2)
    local dy = math.max(0, math.abs(y - G.EYE_Y * scale) - h / 2)
    return dx * dx + dy * dy < (G.EYE_SIZE / 2 * eyeScale) ^ 2 - 0.01
  end

  it("is overlapped by nothing at any map size, header above or underneath", function()
    local G = H.load().Geometry
    for step = 5, 20 do
      local s = step / 10
      for _, under in ipairs({ false, true }) do
        local g = G.Compute(s, under)
        local where = "map at " .. s .. (under and ", header underneath" or "")
        local buttonY = g.buttonY - g.mapCenter
        assert.is_false(touches(G, s, 1, g.trackingX, buttonY, G.BUTTON, G.BUTTON), "tracking, " .. where)
        local mailY = g.mailY + (under and 12 or -12) - g.mapCenter -- 32 x 24
        assert.is_false(touches(G, s, 1, g.mailX + 16, mailY, 32, 24), "mail, " .. where)
        local barY = g.barTop - G.BAR_HEIGHT / 2 - g.mapCenter
        assert.is_false(touches(G, s, 1, 0, barY, g.barWidth, G.BAR_HEIGHT), "bar, " .. where)
      end
      for _, eye in ipairs({ 0.5, 1, 1.5 }) do
        local x, y = G.Clock(s, eye)
        assert.is_false(touches(G, s, eye, x, y - 99 * s, G.CLOCK_WIDTH, G.CLOCK_HEIGHT), "clock at " .. s)
      end
    end
  end)

  it("stays inside the trimmed frame", function()
    local G = H.load().Geometry
    for step = 5, 20 do
      local s = step / 10
      local g = G.Compute(s, false)
      assert.is_true(-G.EYE_X * s + G.EYE_SIZE / 2 <= g.width / 2)
      assert.is_true(g.mapCenter + G.EYE_Y * s - G.EYE_SIZE / 2 >= -g.height)
    end
  end)
end)

describe("tracking, calendar and add-ons", function()
  it("are on each side of the bar, level with its top, and clear of the ring", function()
    local G = H.load().Geometry
    for step = 5, 20 do
      local s = step / 10
      for _, under in ipairs({ false, true }) do
        local g = G.Compute(s, under)
        assert.are.equal(g.barWidth / 2, g.calendarX - G.BUTTON / 2)
        assert.are.equal(-g.barWidth / 2, g.trackingX + G.BUTTON / 2)
        assert.are.equal(g.barTop, g.buttonY + G.BUTTON / 2)
        assert.is_true(g.calendarX + G.BUTTON / 2 <= g.width / 2)
        -- the add-ons button (23 x 22) is past the calendar on the map's side: its nearest corner
        local y = under and g.barTop + 21 or g.barTop - 44
        local x = g.calendarX - G.BUTTON / 2
        assert.is_true(x * x + (y - g.mapCenter) ^ 2 > (G.RADIUS * s) ^ 2, "add-ons on the ring at " .. s)
      end
    end
  end)
end)

describe("the frame", function()
  local function size() return { _G.MinimapCluster:GetSize() } end

  it("is trimmed, again after the game's own layout", function()
    local ns = H.load()
    local g = ns.Geometry.Compute(1, false)
    assert.are.same({ g.width, g.height }, size())
    assert.is_true(g.width < 286 and g.height < 296)
    _G.MinimapCluster:Layout()
    assert.are.same({ g.width, g.height }, size())
  end)

  it("holds the pointer and the coordinates, whatever the size of the game's frame art", function()
    local ns = H.load()
    local G, g = ns.Geometry, ns.Geometry.Compute(1, false)
    assert.is_true(g.mapCenter + G.RADIUS <= -G.BAR_HEIGHT)
    assert.is_true(g.mapCenter - G.MAP_BOTTOM >= -g.height)
    local p = _G.MinimapCluster.MinimapContainer._points[1]
    assert.are.same({ "CENTER", "TOP", 0, g.mapCenter }, { p[1], p[3], p[4], p[5] })
  end)

  it("gets the game's size back when the option is off", function()
    local ns = H.load()
    ns.db.tight = false
    ns.Layout.Apply()
    assert.are.same({ 286, 296 }, size())
  end)

  it("waits for the end of combat when an action bar is attached to it", function()
    local ns = H.load()
    _G.MinimapCluster._protected, H.combat = true, true
    _G.MinimapCluster:Layout()
    assert.are.same({ 286, 296 }, size())
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    assert.are.equal(ns.Geometry.Compute(1, false).width, size()[1])
  end)

  it("puts the bar below the map with the header underneath", function()
    local ns = H.load()
    _G.MinimapCluster:SetHeaderUnderneath(true)
    local y = _G.MinimapCluster.ZoneTextButton._points[1][5]
    assert.are.equal(ns.Geometry.Compute(1, true).barTop, y)
    assert.is_true(y < -200)
  end)
end)

describe("the round frame", function()
  it("loses its north pointer when the map does not rotate", function()
    H.load()
    assert.are.equal("UI-HUD-Minimap-Frame-Circle", _G.MinimapCompassTexture._atlas)
  end)

  it("has a marker pointing inwards when the map rotates", function()
    H.load({ rotate = true })
    local compass = _G.MinimapCompassTexture
    local file = compass._file:match("^Interface\\AddOns\\(.+)$"):gsub("\\", "/")
    assert(io.open(file .. ".tga", "rb")):close()
    assert.are.same({ 0, 1, 0, 1 }, compass._coords)
    assert.are.same({ 256, 256 }, { compass:GetSize() })
  end)

  it("keeps the map's size and place when the rotation is turned on or off in game", function()
    H.load()
    local cluster = _G.MinimapCluster
    local function state()
      local p = cluster.MinimapContainer._points[1]
      return { p[1], p[3], p[4], p[5], cluster:GetSize() }
    end
    local before = state()
    H.cvars.rotateMinimap = "1"
    cluster:UpdateMinimapConfig()
    assert.is_truthy(_G.MinimapCompassTexture._file)
    assert.are.same(before, state())
    H.cvars.rotateMinimap = "0"
    cluster:UpdateMinimapConfig()
    assert.are.equal("UI-HUD-Minimap-Frame-Circle", _G.MinimapCompassTexture._atlas)
    assert.are.same(before, state())
  end)

  it("keeps the ring and the day and night disc below the bar at every size", function()
    local G = H.load().Geometry
    for step = 5, 20 do
      local s = step / 10
      local g = G.Compute(s, false)
      assert.is_true(g.mapCenter + math.max(G.RADIUS * s, G.MOON_TOP * s + G.MOON_SIZE / 2) <= -G.BAR_HEIGHT + 0.001)
    end
  end)

  it("fills the header's width at 110%, without a wider bar", function()
    local G = H.load().Geometry
    local g = G.Compute(1.1, false)
    assert.are.equal(G.BAR_WIDTH, g.barWidth)
    assert.is_true(g.barWidth + 2 * G.BUTTON - 2 * G.RADIUS * 1.1 < 8)
    assert.is_true(G.Compute(1.2, false).barWidth > G.BAR_WIDTH)
  end)
end)

describe("the clock", function()
  it("goes to the bottom of the map when the game loads it", function()
    H.load()
    H.addClock()
    H.fire("ADDON_LOADED", "Blizzard_TimeManager")
    local p = _G.TimeManagerClockButton._points[1]
    assert.are.equal(_G.Minimap, p[2])
    assert.are.same({ "BOTTOM", 0 }, { p[3], p[4] })
  end)
end)

describe("the options", function()
  it("tick, and change the frame and the game's coordinates setting", function()
    local ns = H.load()
    local tight, coords = H.checks[1], H.checks[2]
    assert.is_true(tight._checked)
    tight._checked = false
    tight._scripts.OnClick(tight)
    assert.is_false(ns.db.tight)
    assert.are.equal(286, (_G.MinimapCluster:GetSize()))
    coords._checked = true
    coords._scripts.OnClick(coords)
    assert.are.equal("1", H.cvars.minimapShowPlayerCoords)
  end)
end)
