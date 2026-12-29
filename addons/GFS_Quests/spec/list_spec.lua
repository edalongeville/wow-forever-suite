-- The game's list of tracked quests: button, scrolling, text size, opacity.
local H = dofile("spec/helpers.lua")

-- a list 438 high shows 404 of quests under its title bar
local function start(sections, opts, anchor)
  local ns = H.load(opts)
  local tracker = H.tracker(438, sections, anchor)
  H.redrawn = false
  H.fire("PLAYER_ENTERING_WORLD")
  H.runTimers()
  local view = tracker.modules[1]:GetParent():GetParent()
  return ns, tracker, view
end

describe("button", function()
  local function click(ns, mouse) ns.Button.frame._scripts.OnClick(ns.Button.frame, mouse) end

  it("sits at the right of the title bar", function()
    local ns, tracker = start({ 100 })
    assert.are.equal(tracker.Header, ns.Button.frame:GetParent())
    assert.are.equal(tracker.Header.MinimizeButton, ns.Button.frame._points[1][2])
    local icon = ns.Button.frame.icon
    assert.are.same({ "gamepad-radial-icon-quests", 20, 10 }, { icon._atlas, icon._w, icon._h }) -- not stretched
  end)

  it("tracks the zone on a left click, and turns the automatic mode on and off on a right click", function()
    local ns = start({ 100 }, { db = { auto = false } })
    H.log, H.questMap = { H.quest(1) }, { [1] = 10 }
    click(ns, "LeftButton")
    assert.are.same({ 1 }, H.watched)
    assert.is_true(ns.Button.frame.icon._grey)
    click(ns, "RightButton")
    assert.is_true(_G.GFS_QuestsDB.auto)
    assert.is_false(ns.Button.frame.icon._grey)
    click(ns, "RightButton")
    assert.is_false(_G.GFS_QuestsDB.auto)
  end)

  it("says in its tooltip what both clicks do and the mode's state", function()
    local ns = start({ 100 }, { db = { auto = false } })
    local L = ns.L
    ns.Button.frame._scripts.OnEnter(ns.Button.frame)
    local lines = _G.GameTooltip._lines
    assert.are.same({ L.BUTTON_LEFT, L.BUTTON_RIGHT_ON, L.BUTTON_AUTO_OFF }, { lines[1][1], lines[2][1], lines[3][1] })
    click(ns, "RightButton") -- the tooltip on screen follows
    lines = _G.GameTooltip._lines
    assert.are.same({ L.BUTTON_RIGHT_OFF, L.BUTTON_AUTO_ON }, { lines[2][1], lines[3][1] })
  end)
end)

describe("scrolling", function()
  it("lets the game lay out every quest, without running the list's own code", function()
    local _, tracker = start({ 300, 300 })
    assert.are.equal(4000, tracker:GetHeight())
    assert.is_nil(tracker:GetScript("OnSizeChanged"))
    assert.is_false(H.redrawn)
  end)

  it("shows nothing and leaves the wheel alone when the list fits", function()
    local _, _, view = start({ 100, 100 })
    assert.is_false(view._wheel)
    assert.are.equal(34, view._scroll) -- the first section right under the title bar
  end)

  it("scrolls with the wheel, between both ends", function()
    local ns, _, view = start({ 300, 300 }) -- 4 + 310 + 310 to show in 404
    assert.is_true(view._wheel)
    view._scripts.OnMouseWheel(view, -1)
    assert.are.equal(34 + 40, view._scroll)
    for _ = 1, 20 do view._scripts.OnMouseWheel(view, -1) end
    assert.are.equal(34 + 220, view._scroll)
    for _ = 1, 20 do view._scripts.OnMouseWheel(view, 1) end
    assert.are.equal(34, view._scroll)
    assert.truthy(ns.List.Describe():find("scroll 0 of 220", 1, true))
  end)

  it("comes back up when quests leave the list", function()
    local ns, tracker, view = start({ 300, 300 })
    ns.List.ScrollTo(220)
    tracker.modules[2]:Hide()
    tracker:UpdateHeaderPosition() -- the end of a redraw by the game
    assert.are.equal(34, view._scroll)
    assert.is_false(view._wheel)
  end)

  it("follows the height the game gives", function()
    local ns, tracker = start({ 300, 300 })
    H.gameHeight = 838
    tracker:UpdateHeight()
    assert.are.equal(4000, tracker:GetHeight())
    assert.truthy(ns.List.Describe():find("scroll 0 of 0", 1, true))
  end)

  it("keeps the top of a list anchored by its bottom, and gives the frame back to Edit Mode", function()
    local _, tracker = start({ 300 }, nil, { "BOTTOMRIGHT", nil, "BOTTOMRIGHT", -5, 100 })
    assert.are.equal(100 - (4000 - 438), select(5, tracker:GetPoint(1)))
    assert.are.same({ 0, 0, 0, 4000 - 438 }, tracker._insets) -- or the game pushes it back on the screen
    H.editing = true
    H.editEvents["EditMode.Enter"]()
    H.runTimers()
    assert.are.equal(100, select(5, tracker:GetPoint(1)))
    assert.are.equal(438, tracker:GetHeight())
    H.editing = false
    H.editEvents["EditMode.Exit"]()
    H.runTimers()
    assert.are.equal(4000, tracker:GetHeight())
    assert.are.equal(100 - (4000 - 438), select(5, tracker:GetPoint(1)))
  end)
end)

describe("text size", function()
  it("is the game's by default, and follows its Edit Mode setting", function()
    start({ 100 })
    assert.are.equal("ObjectiveTrackerLineFontGame", _G.ObjectiveTrackerLineFont:GetFontObject())
    _G.ObjectiveTrackerManager:SetTextSize(13)
    assert.are.equal("game13", _G.ObjectiveTrackerLineFont:GetFontObject())
  end)

  local function fonts()
    return { _G.ObjectiveTrackerLineFont:GetFontObject(), _G.ObjectiveTrackerHeaderFont:GetFontObject() }
  end

  it("is larger or smaller than the game's, whatever that one is, and gives it back", function()
    local ns = start({ 100 }, { db = { textDelta = 4 } })
    assert.are.same({ "font16", "font18" }, fonts())
    _G.ObjectiveTrackerManager:SetTextSize(15)
    assert.are.same({ "font19", "font21" }, fonts())
    ns.Options.textDelta:SetValue(-4)
    assert.are.same({ "small11", "font13" }, fonts())
    ns.Options.textDelta:SetValue(0)
    assert.are.same({ "game15", "game17" }, fonts())
    assert.are.equal(2, H.sorted) -- the game lays out its list again
  end)

  it("stays between 8 and 20", function()
    local ns = start({ 100 }, { db = { textDelta = -4 } })
    assert.are.same({ "small8", "small10" }, fonts())
    ns.Options.textDelta:SetValue(8)
    _G.ObjectiveTrackerManager:SetTextSize(20)
    assert.are.same({ "font20", "font22" }, fonts())
  end)
end)

describe("opacity", function()
  it("does nothing at all while both opacities are the same", function()
    local ns, tracker, view = start({ 100 }, { db = { alphaRest = 100 } })
    assert.are.equal(1, view._alpha)
    ns.Options.alphaRest:SetValue(50)
    ns.Options.alphaHover:SetValue(50)
    assert.are.equal(0.5, tracker.Header._alpha)
  end)

  it("changes when the mouse is over the list", function()
    local ns, tracker, view = start({ 100 }, { db = { alphaRest = 30 } })
    assert.are.equal(0.3, view._alpha)
    view._over = true
    ns.List.ApplyOpacity()
    assert.are.equal(1, view._alpha)
    assert.are.equal(1, tracker.Header._alpha)
  end)
end)

it("loads without the game's list", function()
  local ns = H.load()
  _G.ObjectiveTrackerFrame = nil
  H.fire("PLAYER_ENTERING_WORLD")
  H.runTimers()
  assert.are.equal("list: not found", ns.List.Describe())
end)
