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

  it("takes the place of the game's frame while the focus is an ally, in combat too", function()
    local frame = H.load().Frames.focus.view.frame
    assert.is_false(frame:IsShown()) -- until the game shows it
    H.combat = true
    frame._hooks.OnShow(frame)
    assert.are.equal(0, _G.FocusFrame._alpha)
    assert.is_true(frame._ignoresAlpha)
    frame._hooks.OnHide(frame)
    assert.are.equal(1, _G.FocusFrame._alpha)
  end)

  it("has all its auras under the bars, and its own target on the right, red when hostile", function()
    local ns = H.load({ units = { focustarget = { "Brute" } } })
    local view = ns.Frames.focus.view
    assert.are.equal("HARMFUL", view.auras.container._groups.debuffs.filter)
    assert.are.equal("HELPFUL", view.auras.container._groups.buffs.filter)
    assert.are.equal("focus", view.auras.container._unit)
    assert.is_true(H.last(view.auras.container)[5] < H.last(view.power)[5] - view.power._h)
    local target = view.target
    assert.are.equal("[@focustarget,exists] show; hide", target.frame._drivers.visibility)
    assert.is_true(H.last(target.frame)[4] > H.last(view.life)[4] + view.life._w)
    assert.are.equal("Brute Surname", target.name._text)
    assert.are.same({ true, 2 }, { target.name._wrap, target.name._lines }) -- its whole name, in two lines
    assert.is_true(target.life._w < view.life._w and target.life._h >= 28)
    assert.are.equal(0.9, target.name._textScale)
    assert.are.same({ false, 1 }, { view.name._wrap, view.name._lines })
    H.roles.focustarget, H.leader = 2, "focustarget"
    ns.View.Update(target)
    assert.are.same({ false, false }, { target.role:IsShown(), target.leader:IsShown() })
    H.enemy.focustarget, H.life.focustarget = true, 320
    for _, f in ipairs(H.frames) do
      if f._parent == target.frame and f._scripts.OnUpdate then f._scripts.OnUpdate(f, 1) end
    end
    assert.are.equal("32%", target.percent._text)
    assert.is_true(target.life._barColour[1] > 0.5)
  end)

  it("has its portrait, between the oath and the bars, for the game's menu", function()
    local ns = H.load({ book = { OATH, HOLY }, db = { spells = { right = { id = 635 } },
      party = { mode = "bars", portrait = false } } })
    local focus = ns.Frames.focus
    local view, AT = focus.view, ns.Layout.FOCUS
    assert.is_true(view.portrait.holder:IsShown())
    assert.are.equal("focus", view.portrait.face._portrait)
    assert.are.equal("spell", (click(focus.bars, 2))) -- the bars cast
    assert.are.same({ "target", "click" }, { (click(view.frame, 1)), (click(view.frame, 2)) }) -- the portrait
    assert.are.equal(_G.FocusFrame, view.frame:GetAttribute("*clickbutton2"))
    assert.is_true(AT.oath[1] + AT.oath[3] * ns.Layout.RING / 2 < AT.portrait.x - AT.portrait.radius)
    assert.is_true(AT.target.x >= AT.box.left + AT.box.width + ns.Layout.EDGE)
  end)
end)
