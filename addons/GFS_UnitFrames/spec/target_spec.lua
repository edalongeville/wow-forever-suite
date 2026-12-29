-- Tests for GFS UnitFrames: the target's buffs and debuffs.
local H = dofile("spec/helpers.lua")
local last = H.last

describe("the target's buffs and debuffs", function()
  local function places()
    local target = _G.TargetFrame
    return target, target.GetAuraContainer(), target.spellbar
  end
  local function check()
    local target, auras, bar = places()
    assert.are.same({ "TOPLEFT", "TOPRIGHT" }, { last(auras)[1], last(auras)[3] })
    assert.are.equal(1, #auras._points)
    assert.is_true(auras._line > 122)
    assert.are.equal(target, last(bar)[2]) -- under the frame, not under the buffs
    assert.are.equal("BOTTOMLEFT", last(bar)[3])
  end

  it("are on the right of the frame, also after the game places them again, in combat too", function()
    H.load()
    check()
    H.combat = true
    local target, _, bar = places()
    target:ConfigureAuraContainer()
    target:AnchorAuraContainer()
    bar:AdjustPosition()
    check()
  end)

  it("leave the room of the target's target to the cast bar", function()
    H.load()
    local target, _, bar = places()
    local before = last(bar)[5]
    target.haveToT = true
    bar:AdjustPosition()
    assert.is_true(last(bar)[5] < before)
  end)

  it("are not touched in combat if the game protects them, nor on an unknown frame", function()
    H.load()
    local target, auras = places()
    auras._protected, H.combat = true, true
    target:AnchorAuraContainer()
    assert.are.equal("BOTTOMLEFT", last(auras)[3])
    assert.has_no.errors(function() H.load({ noTarget = true }) end)
  end)
end)
