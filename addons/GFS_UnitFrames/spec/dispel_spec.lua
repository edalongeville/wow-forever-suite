-- Tests for GFS UnitFrames: the dispel button.
local H = dofile("spec/helpers.lua")
local click = H.click

describe("dispel button", function()
  local function dispel(ns, frame) return ns.Frames.overlays[frame or _G.PlayerFrame].dispel end
  local function lit(b, side) return b.container._slots[side].frame._textures[1]._texture end

  it("uses Purify, then Cleanse once it is known", function()
    local ns = H.load()
    assert.are.same({ "spell", "Purify" }, { click(dispel(ns).button, 1) })
    assert.are.equal("click", (click(dispel(ns).button, 2)))
    H.byID[4987] = { 4987, "Cleanse", "", true }
    H.fire("SPELLS_CHANGED")
    assert.are.same({ "spell", "Cleanse" }, { click(dispel(ns).button, 1) })
    assert.are.equal("icon4987", dispel(ns).idle._texture)
    assert.are.equal("icon4987", lit(dispel(ns), "left"))
  end)

  it("is hidden for a character that cannot dispel, and shows once it can", function()
    local ns = H.load({ class = "MAGE", book = {} })
    local b = dispel(ns)
    for _, part in ipairs({ b.button, b.back, b.container }) do assert.is_false(part:IsShown()) end
    H.byID[475] = { 475, "Remove Lesser Curse", "", true }
    H.fire("SPELLS_CHANGED")
    for _, part in ipairs({ b.button, b.back, b.container }) do assert.is_true(part:IsShown()) end
    assert.are.same({ "spell", "Remove Lesser Curse" }, { click(b.button, 1) })
  end)

  it("shows its spell in grey, and lets the game show it in colour over it", function()
    local b = dispel(H.load(), H.party[2])
    assert.are.equal("icon1152", b.idle._texture)
    assert.is_true(b.idle._grey)
    assert.are.equal("party2", b.container._unit)
    local slot = b.container._slots.left
    assert.are.equal("HARMFUL|RAID", slot.filter)
    assert.is_nil(slot.filters) -- one dispel: whatever the game says it removes
    assert.is_nil(b.container._slots.right)
    assert.is_nil(slot.frame._textures[1]._grey)
    assert.is_truthy(b.idle._mask and slot.frame._textures[1]._mask) -- round
  end)

  it("blinks in the colour of the debuff's type, which the game gives", function()
    local ns = H.load()
    for _, frame in ipairs({ _G.PlayerFrame, H.party[1] }) do
      local b = dispel(ns, frame)
      local light = b.container._slots.left.frame
      local holder = light._shownAnimation.target
      local disc = holder._textures[1]
      assert.are.same({ style = 3, showWithoutDispelType = true }, light._typed[disc])
      assert.are.equal("BOUNCE", light._shownAnimation.looping)
      assert.is_truthy(disc._mask)
      assert.is_true(holder:GetFrameLevel() > light:GetFrameLevel()
        and holder:GetFrameLevel() < b.button:GetFrameLevel())
    end
    -- the edge of the party's frame too
    local overlay = ns.Frames.overlays[H.party[1]]
    local light = overlay.dispel.container._slots.left.frame
    for _, piece in ipairs(overlay.edges[1].pieces) do assert.is_truthy(light._typed[piece]) end
  end)

  it("still lights where the game cannot colour it", function()
    local ns = H.load()
    _G.Enum.CustomAuraButtonDispelTypeTextureStyle = nil
    local round = ns.Dispel.Create(_G.PlayerFrame, { 0, 0, 20 })
    ns.Dispel.Apply(round)
    assert.are.equal("icon1152", lit(round, "left"))
    assert.is_nil(round.container._slots.left.frame._shownAnimation)
  end)

  it("lights faintly for a member out of range, in combat too, and casts nothing", function()
    local ns = H.load()
    local b = dispel(ns, H.party[1])
    local function tick()
      for _, f in ipairs(H.frames) do
        if f._parent == b.button and f:GetScript("OnUpdate") then f:GetScript("OnUpdate")(f, 1) end
      end
    end
    assert.are.equal(1, b.container._alpha)
    H.combat = true
    H.noRange = { ["Purify:party1"] = true }
    tick()
    assert.are.equal(0.35, b.container._alpha)
    assert.is_true(b.container._ignoresAlpha) -- the frame fades too: not twice
    assert.is_true(b.button.guards[1]:IsShown())
    H.noRange = {}
    tick()
    assert.are.equal(1, b.container._alpha)
    assert.is_false(b.container._ignoresAlpha)
    H.offline.party1 = true
    tick()
    assert.are.equal(0, b.container._alpha)
    H.offline.party1 = nil
    H.far = { party1 = true }
    tick()
    assert.are.equal(0.35, b.container._alpha)
    _G.UnitIsVisible, _G.C_Spell.IsSpellInRange = nil, nil -- the game does not tell
    tick()
    assert.are.equal(1, b.container._alpha)
  end)

  it("lights the spell that removes the debuff, for a class with two", function()
    local b = dispel(H.load({ class = "PRIEST", book = {
      { 527, "Dispel Magic", "Rank 1", true }, { 528, "Cure Disease", "", true } } }))
    assert.are.same({ "spell", "Dispel Magic" }, { click(b.button, 1) })
    assert.are.same({ "spell", "Cure Disease" }, { click(b.button, 2) })
    assert.are.equal("icon527", b.idle._texture) -- the left click's
    assert.are.equal("icon527", lit(b, "left"))
    assert.are.equal("icon528", lit(b, "right"))
    local left, right = b.container._slots.left, b.container._slots.right
    assert.are.same({ includeDispelTypes = { Disease = true } }, right.filters)
    assert.are.same({ excludeDispelTypes = { Disease = true } }, left.filters)
    assert.is_true(left.frame:GetFrameLevel() > right.frame:GetFrameLevel())
  end)

  it("is a warlock's while the felhunter is out", function()
    local ns = H.load({ class = "WARLOCK", book = {} })
    local b = dispel(ns)
    assert.is_false(b.button:IsShown())
    H.pet[19505] = true
    H.fire("UNIT_PET", "player")
    assert.is_true(b.button:IsShown())
    assert.are.same({ "spell", "Spell 19505" }, { click(b.button, 1) })
    assert.are.equal("HARMFUL", b.container._slots.left.filter) -- the game does not know for a pet
    assert.are.same({ includeDispelTypes = { Magic = true } }, b.container._slots.left.filters)
    H.pet[19505] = nil
    H.fire("UNIT_PET", "player")
    assert.is_false(b.button:IsShown())
  end)

  it("is above its icons, so that it gets the click", function()
    local b = dispel(H.load())
    assert.is_true(b.button:GetFrameLevel() > b.container._slots.left.frame:GetFrameLevel())
    assert.is_true(b.container:GetFrameLevel() > b.back:GetFrameLevel())
  end)

  it("still dispels on a client without aura containers", function()
    local b = dispel(H.load({ noContainer = true }))
    assert.is_nil(b.container)
    assert.is_true(b.button:IsShown())
  end)
end)
