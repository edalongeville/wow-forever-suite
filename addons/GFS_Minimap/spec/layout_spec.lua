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
  -- does a w x h box centred on x, y (from the map's centre) touch the eye?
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
        assert.is_false(touches(G, s, 1, g.mailX + 16, g.mailY - 12 - g.mapCenter, 32, 24), "mail, " .. where)
        local moonX, moonY = g.moonX, g.moonY - g.mapCenter
        assert.is_false(touches(G, s, 1, moonX, moonY, G.MOON, G.MOON), "day and night, " .. where)
        local barY = g.barTop - G.BAR_HEIGHT / 2 - g.mapCenter
        assert.is_false(touches(G, s, 1, 0, barY, g.barWidth, G.BAR_HEIGHT), "bar, " .. where)
      end
      for _, eye in ipairs({ 0.5, 1, 1.5 }) do
        for _, w in ipairs({ G.CLOCK_WIDTH, G.CLOCK_WIDTH_12H }) do
          local x, y = G.Clock(s, eye, w)
          assert.is_false(touches(G, s, eye, x, y - G.MAP_HALF * s, w, G.CLOCK_HEIGHT), "clock at " .. s)
        end
      end
    end
  end)

  it("is on the ring, also after the game places it again", function()
    H.load({ scale = 1.5, eyeScale = 0.5 })
    local want = { "CENTER", _G.Minimap, "CENTER", -228, -228 }
    assert.are.same(want, H.eyePoint)
    _G.QueueStatusButton:UpdateDefaultAnchor()
    assert.are.same(want, H.eyePoint)
  end)

  it("stays where the player put it in Edit Mode", function()
    H.load({ eyeMoved = true })
    _G.QueueStatusButton:UpdateDefaultAnchor()
    assert.are.same({ "game" }, H.eyePoint)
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
        assert.is_true(math.abs(g.barTop - g.buttonY - G.BUTTON / 2) < 0.001)
        assert.is_true(g.calendarX + G.BUTTON / 2 <= g.width / 2)
        -- the add-ons button (23 x 22) is past the calendar on the map's side: its nearest corner
        local y = under and g.barTop + 21 or g.barTop - 44
        local x = g.calendarX - G.BUTTON / 2
        assert.is_true(x ^ 2 + (y - g.mapCenter) ^ 2 > (G.RADIUS * s) ^ 2, "add-ons on the ring at " .. s)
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

  it("holds the ring and the clock, whatever the size of the game's frame art", function()
    local ns = H.load()
    local G, g = ns.Geometry, ns.Geometry.Compute(1, false)
    assert.is_true(g.mapCenter + G.RADIUS <= -G.BAR_HEIGHT)
    assert.is_true(g.mapCenter - G.MAP_HALF + select(2, G.Clock(1)) - G.CLOCK_HEIGHT / 2 >= -g.height)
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

  it("fits under the bar at 100%, with a wider bar only on a larger map", function()
    local G = H.load().Geometry
    assert.are.equal(G.BAR_WIDTH, G.Compute(1, false).barWidth)
    assert.are.equal(G.BAR_WIDTH, G.Compute(0.5, false).barWidth)
    assert.is_true(G.Compute(1.1, false).barWidth > G.BAR_WIDTH)
  end)
end)

describe("the corners", function()
  it("hold the disc and the mail, on each side of the ring and under the bar", function()
    local G = H.load().Geometry
    for step = 5, 20 do
      local s = step / 10
      for _, under in ipairs({ false, true }) do
        local g = G.Compute(s, under)
        local where = " at " .. s .. (under and " under" or "")
        local dx, dy = g.moonX, g.moonY - g.mapCenter
        local overRing = G.RADIUS * s + G.MOON / 2 - math.sqrt(dx * dx + dy * dy)
        assert.is_true(math.abs(overRing - 5) < 0.001, "disc and ring" .. where)
        -- the first button of the column, 24.6 wide as seen, at most brushes the disc
        local ix, iy = g.columnX - g.moonX, g.columnTop - G.ICON * s / 2 - g.moonY
        assert.is_true(math.sqrt(ix * ix + iy * iy) >= G.MOON / 2 + 12.3 * s - 4, "disc and column" .. where)
        assert.is_true(g.moonY + G.MOON / 2 <= (under and 0 or -G.BAR_HEIGHT + 5))
        -- the mail: as far left as the disc is right, just under the bar, and not on the map
        local mx, my = g.mailX + G.MAIL_X, g.mailY + G.MAIL_Y
        assert.is_true(math.abs(mx + g.moonX) < 0.001)
        assert.is_true(math.abs(my + G.MAIL_HEIGHT / 2 + 4 - (under and 0 or -G.BAR_HEIGHT)) < 0.001)
        local x, y = -mx - G.MAIL_WIDTH / 2, my - G.MAIL_HEIGHT / 2 - g.mapCenter
        assert.is_true(math.sqrt(x * x + y * y) > G.MAP_HALF * s, "mail on the map" .. where)
      end
    end
  end)

  it("get the game's disc", function()
    local ns = H.load()
    local g = ns.Geometry.Compute(1, false)
    local p = _G.MinimapCluster.DielFrame._points[1]
    assert.are.same({ "CENTER", "TOP", g.moonX, g.moonY }, { p[1], p[3], p[4], p[5] })
  end)
end)

describe("addons' buttons", function()
  local function at(name)
    local p = _G["LibDBIcon10_" .. name]._points[1]
    return p[4], p[5]
  end

  it("are at the right edge, over the side of the ring, below the add-ons button, inside the frame", function()
    local G = H.load().Geometry
    for step = 5, 20 do
      local s = step / 10
      for _, under in ipairs({ false, true }) do
        local g = G.Compute(s, under)
        local half = G.ICON * s / 2
        assert.is_true(g.columnX + half - G.RADIUS * s >= 14 * s - 0.001)
        assert.is_true(g.columnX + half <= g.width / 2 + 0.001)
        for _, n in ipairs({ 1, 5, 8, 13, 30 }) do
          local y, gap, shrink = G.Column(g, n)
          half = G.ICON * s * shrink / 2
          assert.is_true(y + half <= (under and 0 or -G.BUTTON - G.COMPARTMENT) + 0.001)
          assert.is_true(y - (n - 1) * gap - half >= g.columnBottom - 0.001, n .. " at " .. s)
        end
      end
    end
  end)

  it("are stacked by name, without the hidden ones or anything else on the map", function()
    local ns = H.load({ icons = { "Zed", "Abe", "Mid" } })
    local g = ns.Geometry.Compute(1, false)
    local x, first = at("Abe")
    assert.are.equal(g.columnX, x)
    assert.are.equal(first - 26, (select(2, at("Mid"))))
    assert.are.equal(first - 52, (select(2, at("Zed"))))
    assert.are.equal(5, _G.SomeMapPin._points[1][4])
    local mid = _G.LibDBIcon10_Mid
    mid:Hide()
    mid._hooks.OnHide(mid)
    assert.are.equal(first - 26, (select(2, at("Zed"))))
  end)

  it("are each over the next one", function()
    H.load({ icons = { "Zed", "Abe", "Mid" } })
    assert.are.same({ 10, 9, 8 },
      { _G.LibDBIcon10_Abe._level, _G.LibDBIcon10_Mid._level, _G.LibDBIcon10_Zed._level })
  end)

  it("get smaller before they overlap", function()
    local G = H.load().Geometry
    local g = G.Compute(1, false)
    local _, gap, shrink = G.Column(g, 8)
    assert.are.same({ 26, 1 }, { gap, shrink })
    _, gap, shrink = G.Column(g, 13)
    assert.is_true(shrink < 1 and math.abs(gap - G.ICON * shrink) < 0.001)
    _, gap, shrink = G.Column(g, 20)
    assert.are.equal(16 / 26, shrink)
    assert.is_true(gap < 16)
  end)

  it("get their size back when there are fewer", function()
    local names = {}
    for i = 1, 12 do names[i] = "Icon" .. i end
    H.load({ icons = names })
    local first = _G.LibDBIcon10_Icon1
    assert.is_true(first:GetScale() < 1)
    for i = 6, 12 do
      local b = _G["LibDBIcon10_Icon" .. i]
      b:Hide()
      b._hooks.OnHide(b)
    end
    assert.are.equal(1, first:GetScale())
  end)

  it("come back when their library moves them", function()
    H.load({ icons = { "Abe" } })
    local x, y = at("Abe")
    local button = _G.LibDBIcon10_Abe
    button:ClearAllPoints()
    button:SetPoint("CENTER", _G.Minimap, "CENTER", 80, 80)
    assert.are.same({ x, y }, { at("Abe") })
  end)

  it("join the column when they are created later", function()
    H.load({ icons = { "Abe" } })
    local _, y = at("Abe")
    H.newFrame("Button", "LibDBIcon10_Bob", _G.Minimap)
    H.libCallbacks.LibDBIcon_IconCreated("LibDBIcon_IconCreated")
    assert.are.equal(y - 26, (select(2, at("Bob"))))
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
    assert.are.equal("GameFontHighlightMedium", _G.TimeManagerClockTicker._template)
    assert.are.equal(52, _G.TimeManagerClockButton:GetWidth())
    local coords = _G.MinimapCluster.MinimapContainer.PlayerCoords._points[1]
    assert.are.same({ "LEFT", _G.TimeManagerClockButton, "RIGHT", 5, 0 }, coords)
  end)

  it("is wider for a 12-hour time", function()
    H.load({ clock12 = true })
    H.addClock()
    H.fire("ADDON_LOADED", "Blizzard_TimeManager")
    assert.are.equal(76, _G.TimeManagerClockButton:GetWidth())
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
