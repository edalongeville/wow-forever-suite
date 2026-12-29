-- Tests for GFS UnitFrames: the clicks on the name and the bars, and the choice of their spells.
local H = dofile("spec/helpers.lua")
local click = H.click

describe("bars", function()
  it("keep the game's clicks until a spell is chosen", function()
    local ns = H.load()
    local bars = ns.Frames.overlays[_G.PlayerFrame].bars
    assert.are.equal("target", (click(bars, 1)))
    -- the menu is the game's frame's own, not one of an addon's button
    assert.are.equal(bars._parent, bars:GetAttribute("*clickbutton2"))
    assert.are.equal("click", (click(bars, 2)))
    assert.is_nil((click(bars, 3)))
  end)

  it("cast the chosen spells on the player's frame and every party frame", function()
    local ns = H.load({ db = { spells = { left = { id = 635 }, middle = { id = 635, rank = true } } } })
    local frames = { _G.PlayerFrame, unpack(H.party) }
    assert.are.equal(5, #frames)
    for _, frame in ipairs(frames) do
      local bars = ns.Frames.overlays[frame].bars
      assert.are.same({ "spell", "Holy Light" }, { click(bars, 1) }) -- by name: the highest rank
      assert.are.equal("click", (click(bars, 2)))
      assert.are.same({ "spell", 635 }, { click(bars, 3) }) -- that exact rank
      assert.are.equal(ns.UnitOf(frame), ns.UnitOf(bars))
      assert.is_true(bars._attributes["useparent-unit"])
    end
  end)

  it("cover the name and the health and mana bars, not the portrait", function()
    local ns = H.load()
    local overlay = ns.Frames.overlays[H.party[1]]
    local points = overlay.bars._points
    assert.are.equal(overlay.view.life, points[1][2]) -- the name is on it
    assert.are.equal(overlay.view.power, points[2][2])
    points = ns.Frames.overlays[_G.PlayerFrame].bars._points
    assert.are.same({ "TOPLEFT", _G.PlayerFrame.HealthBarContainer, "TOPLEFT", 0, 18 }, points[1])
  end)

  it("change nothing on the game's own frames", function()
    H.load({ db = { spells = { left = { id = 635 } } } })
    assert.are.same({ unit = "player" }, _G.PlayerFrame._attributes)
    assert.are.same({ unit = "party1" }, H.party[1]._attributes)
  end)
end)

describe("spell menus", function()
  it("list the spells for an ally, without the passives, the attacks and the spells for oneself", function()
    H.load()
    local left = H.dropdowns()[1]
    local items = H.menu(left)
    assert.is_truthy(items["Holy Light"])
    assert.is_nil(items.Purify) -- the dispel button's
    assert.is_nil(items["Mend Pet"]) -- the pet's
    assert.is_nil(items["Hammer of Justice"])
    assert.is_truthy(items["Holy Shock"].items["Rank 2"]) -- the game does not call it helpful
    assert.is_nil(items["Some Passive"])
    assert.is_nil(items["Devotion Aura"])
    assert.is_nil(items["Seal of Righteousness"])
    assert.is_nil(items["Blessing of Might"]) -- the blessing slot's
    assert.is_truthy(items["Blessing of Freedom"]) -- not in the slot
    assert.is_true(items.Target.selected())
  end)

  it("choose a spell, an exact rank, and the game's click again", function()
    local ns = H.load()
    local left = H.dropdowns()[1]
    local bars = ns.Frames.overlays[_G.PlayerFrame].bars
    H.menu(left)["Holy Light"].items["Rank 1"].pick()
    assert.are.same({ "spell", 635 }, { click(bars, 1) })
    assert.are.equal("Holy Light (Rank 1)", left._text)
    assert.is_true(H.menu(left)["Holy Light"].items["Rank 1"].selected())
    assert.is_false(H.menu(left)["Holy Light"].items["Highest rank"].selected())
    H.menu(left)["Holy Light"].items["Highest rank"].pick()
    assert.are.same({ "spell", "Holy Light" }, { click(bars, 1) })
    assert.are.equal("Holy Light", left._text)
    H.menu(left).Target.pick()
    assert.are.same({ "target" }, { click(bars, 1) })
    assert.are.equal("Target", left._text)
  end)

  it("say that a change made in combat comes later", function()
    local ns = H.load()
    H.combat = true
    H.menu(H.dropdowns()[2])["Blessing of Freedom"].pick()
    local said = false
    for _, fs in ipairs(ns.Options.panel._fontStrings) do said = said or fs._text == ns.L.AFTER_COMBAT end
    assert.is_true(said)
  end)
end)

describe("the last clicks in combat", function()
  local function report()
    H.printed = {}
    H.slash("clicks")
    return table.concat(H.printed, "\n")
  end

  it("are told: received or not, what was over, what the game said", function()
    local ns = H.load()
    local bars = ns.Frames.overlays[H.party[1]].bars
    H.over = bars
    H.fire("GLOBAL_MOUSE_UP", "LeftButton") -- not in combat
    assert.truthy(report():find(ns.L.CLICKS_NONE, 1, true))
    H.now = 100
    H.combat = true
    H.fire("PLAYER_REGEN_DISABLED")
    H.now = 102
    H.fire("GLOBAL_MOUSE_UP", "LeftButton")
    bars._hooks.PostClick(bars)
    H.fire("UI_ERROR_MESSAGE", 50, "Not yet.")
    H.now = 103
    H.focus = { GetDebugName = function() return "SomeFrame" end }
    H.fire("GLOBAL_MOUSE_UP", "LeftButton")
    local text = report()
    local function has(line) assert.truthy(text:find(line, 1, true)) end
    has("2.0 s into the fight, party1, bars: received true, covered by -, game says Not yet.")
    has("3.0 s into the fight, party1, bars: received false, covered by SomeFrame, game says -")
  end)
end)
