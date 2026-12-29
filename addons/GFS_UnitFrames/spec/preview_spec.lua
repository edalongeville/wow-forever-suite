-- Tests for GFS UnitFrames: the sample party, shown while alone.
local H = dofile("spec/helpers.lua")
local last = H.last

describe("the sample party", function()
  local KINDS = { { "original", "right", false },
    { "bars", "right", true }, { "bars", "below", false }, { "tiles", "right", false } }

  local function host()
    for _, f in ipairs(H.frames) do
      if f._kind == "Frame" and f._drivers and f._parent == _G.UIParent then return f end
    end
  end
  -- its frames, the player's first
  local function views()
    local found, at = {}, host()
    for _, f in ipairs(H.frames) do
      if f._parent == at and f._attributes["*type1"] == "target" and #f._textures > 0 then found[#found + 1] = f end
    end
    return found
  end
  local function driver() return host()._drivers.visibility end

  it("is not there unless asked for", function()
    local ns = H.load()
    assert.is_false(ns.Preview.Enabled())
    assert.is_nil(host())
  end)

  it("shows alone and out of combat only, which the game decides", function()
    H.load({ db = { preview = true } })
    assert.are.equal("[group][combat] hide; show", driver())
    assert.are.equal(5, #views())
  end)

  it("is where the game's party is, at its size", function()
    local ns = H.load({ db = { preview = true } })
    _G.PartyFrame:SetScale(1.4)
    ns.Frames.Update()
    assert.are.equal(1.4, host()._scale)
    assert.are.same({ "TOPLEFT", _G.UIParent, "TOPLEFT", 30, -150 }, last(host()))
    assert.is_true(host()._w > 0 and host()._h > 0)
    for i, frame in ipairs(views()) do
      local real = i > 1 and ns.Frames.overlays[H.party[i - 1]].view.frame
      assert.are.equal(host(), last(frame)[2])
      if real then assert.are.same({ last(real)[4], last(real)[5] }, { last(frame)[4], last(frame)[5] }) end
    end
  end)

  it("has the player's real frame, and four members that take no click", function()
    local ns = H.load({ db = { preview = true, spells = { left = { id = 635 } } } })
    local list = views()
    local own = ns.Frames.overlays[list[1]]
    assert.are.equal("player", own.view.unit)
    assert.are.same({ "spell", "Holy Light" }, { H.click(own.bars, 1) })
    for i = 2, 5 do
      assert.is_nil(ns.Frames.overlays[list[i]])
      assert.is_false(list[i]._mouse)
      for _, f in ipairs(H.frames) do
        if f._parent == list[i] and (f._template or ""):find("Secure") then
          assert.is_false(f._mouse)
          assert.are_not.equal("spell", (H.click(f, 1)))
        end
      end
    end
  end)

  it("draws every layout, for every class", function()
    for _, kind in ipairs(KINDS) do
      for _, class in ipairs({ "PALADIN", "PRIEST", "DRUID", "ROGUE" }) do
        H.load({ class = class, db = { preview = true,
          party = { mode = kind[1], buffs = kind[2], portrait = kind[3] } } })
        assert.are.equal(kind[1] == "original" and 4 or 5, #views())
        assert.are.same({}, H.printed) -- no error told
      end
    end
  end)

  it("lights the dispel buttons in the colours of what the character can dispel", function()
    H.load({ db = { preview = true } }) -- Purify: poison and disease
    local lit = {}
    for _, f in ipairs(H.frames) do
      if f.disc then lit[#lit + 1] = f.disc._vertex end
    end
    assert.are.equal(3, #lit) -- not the one offline
    assert.are.same({ 0, 0.6, 0 }, lit[1])
    assert.are.same({ 0.6, 0.4, 0 }, lit[2])
  end)

  it("goes away with the option, and in Edit Mode, where the game shows a party", function()
    local ns = H.load({ db = { preview = true } })
    local own = views()[1]
    _G.EventRegistry.calls["EditMode.Enter"]()
    assert.are.equal("hide", driver())
    _G.EventRegistry.calls["EditMode.Exit"]()
    assert.are_not.equal("hide", driver())
    ns.db.preview = false
    ns.Frames.Update()
    assert.are.equal("hide", driver())
    assert.is_nil(ns.Frames.overlays[own])
  end)

  it("waits for the end of the fight to change", function()
    local ns = H.load()
    ns.db.preview = true
    H.combat = true
    assert.is_false(ns.Frames.Update())
    assert.is_nil(host())
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    assert.are.equal(5, #views())
  end)
end)
