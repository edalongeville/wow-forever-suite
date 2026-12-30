-- Tests for GFS UnitFrames: the game's own frame of the player left alone.
local H = dofile("spec/helpers.lua")
local last = H.last

describe("the game's frame of the player left alone", function()
  local function load(mode, noOwn, more)
    local db = { party = { mode = mode, buffs = "right", portrait = false, noOwn = noOwn },
      spells = { left = { id = 635 } } }
    for k, v in pairs(more or {}) do db[k] = v end
    return H.load({ db = db })
  end
  local function shownFor(ns, unit)
    local list = {}
    for frame, overlay in pairs(ns.Frames.overlays) do
      if ns.UnitOf(frame) == unit then list[#list + 1] = overlay end
    end
    return list
  end

  it("is an option, off by default", function()
    assert.is_false(H.load({ fresh = true }).Party.Choice().noOwn)
  end)

  it("has nothing of the addon, while the compact and mini frames keep the player's", function()
    for _, mode in ipairs({ "original", "bars", "tiles" }) do
      local ns = load(mode, true, { mini = { on = true }, preview = true })
      assert.is_nil(ns.Frames.overlays[_G.PlayerFrame])
      -- the party's is for a party, the other with the sample one
      assert.are.equal(mode == "original" and 1 or 3, #shownFor(ns, "player"))
      for _, f in ipairs(H.frames) do -- the game's own parts have no template here
        assert.is_false(f._parent == _G.PlayerFrame and f._template ~= nil)
      end
      assert.are.equal(-37, last(_G.PlayerName)[5])
      assert.are.same({ "spell", "Holy Light" }, { H.click(ns.Frames.overlays[H.party[1]].bars, 1) })
      assert.are.same({}, H.printed)
    end
  end)

  it("goes back and forth without a reload", function()
    local ns = load("bars", false, { mini = { on = true } })
    local all = #shownFor(ns, "player")
    local mine = ns.Frames.overlays[_G.PlayerFrame]
    assert.are.equal(3, all) -- the game's, the bars', the mini frames'
    ns.Party.Choice().noOwn = true
    ns.Frames.Update()
    assert.are.equal(all - 1, #shownFor(ns, "player"))
    for _, f in ipairs({ mine.bars, mine.gear, mine.dispel.button, mine.dispel.back, mine.buffs[1].button }) do
      assert.is_false(f:IsShown())
    end
    ns.Party.Choice().noOwn = false
    ns.Frames.Update()
    assert.are.equal(all, #shownFor(ns, "player"))
    for _, f in ipairs({ mine.bars, mine.gear, mine.dispel.button, mine.buffs[1].button }) do
      assert.is_true(f:IsShown())
    end
    assert.are.equal(-35.5, last(_G.PlayerName)[5])
  end)
end)
