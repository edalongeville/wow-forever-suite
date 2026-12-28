-- Tests for GFS UnitFrames: the focus frame.
local H = dofile("spec/helpers.lua")
local click, blinking = H.click, H.blinking

describe("focus", function()
  local OATH = { 1328548, "Oath of Light", "", true }
  local HOLY = { 635, "Holy Light", "Rank 1", true }

  it("has the clicks on its bars, and no slot, dispel or gear", function()
    local ns = H.load({ book = { HOLY, OATH }, db = { spells = { left = { id = 635 } } } })
    local focus = ns.Frames.focus
    assert.are.same({ "spell", "Holy Light" }, { click(focus.bars, 1) })
    assert.are.equal("click", (click(focus.bars, 2)))
    assert.are.equal(_G.FocusFrame, focus.bars:GetAttribute("*clickbutton2"))
    assert.are.equal("focus", focus.bars._parent._attributes.unit)
    assert.are.same({ 0, nil, nil }, { #focus.buffs, focus.dispel, focus.gear })
    assert.are.same({ unit = "focus" }, _G.FocusFrame._attributes) -- the game's frame is untouched
  end)

  it("shows them for an ally only, which the game decides, in combat too", function()
    local focus = H.load({ book = { OATH } }).Frames.focus
    local holder = focus.bars._parent
    assert.are.equal("[@focus,help] show; hide", holder._drivers.visibility)
    for _, part in ipairs({ focus.focus.button, focus.focus.back, focus.focus.container }) do
      assert.are.equal(holder, part._parent)
    end
  end)

  it("watches the paladin's own oath, grey and blinking without it, cast by a click", function()
    local oath = H.load({ book = { OATH } }).Frames.focus.focus
    assert.are.same({ "spell", "Oath of Light" }, { click(oath.button, 1) })
    assert.are.equal("icon1328548", oath.idle._texture)
    assert.is_true(oath.idle._grey)
    assert.are.equal("icon1328548", blinking(oath))
    assert.are.equal("focus", oath.container._unit)
    local slot = oath.container._slots.focus
    assert.are.equal("HELPFUL|PLAYER", slot.filter)
    assert.are.same({ includeSpellIDs = { [1328548] = true } }, slot.filters)
    assert.is_nil(slot.frame._textures[1]._grey)
  end)

  it("has no oath until the talent is learned", function()
    local ns = H.load({ book = { HOLY } })
    local oath = ns.Frames.focus.focus
    assert.is_false(oath.button:IsShown())
    assert.is_nil((click(oath.button, 1)))
    H.byID[1328548] = OATH
    H.fire("SPELLS_CHANGED")
    assert.is_true(oath.button:IsShown())
    assert.is_nil(H.load({ class = "MAGE", book = {} }).Frames.focus.focus)
  end)

  it("reads the auras again when it changes, in combat too", function()
    local container = H.load({ book = { OATH } }).Frames.focus.focus.container
    local before = container._reads
    H.combat = true
    H.fire("PLAYER_FOCUS_CHANGED")
    assert.are.equal(before + 1, container._reads)
  end)

  it("keeps the oath out of the clicks' list", function()
    local list = H.load({ book = { HOLY, OATH } }).Spells.Helpful()
    assert.are.equal(1, #list)
    assert.are.equal("Holy Light", list[1].name)
  end)

  it("is left alone on a client without the frame's parts", function()
    local ns = H.load()
    _G.FocusFrame.TargetFrameContent = nil
    assert.is_nil(ns.Focus.Bars(_G.FocusFrame))
  end)
end)
