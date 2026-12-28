-- Tests for GFS UnitFrames: the enlarged frames of the party.
local H = dofile("spec/helpers.lua")
local last = H.last

describe("the party's longer bars", function()
  local function sizes(frame)
    local h, m = frame.HealthBarContainer.HealthBar, frame.ManaBar
    return { h._w, h._h, m._w, m._h, frame.Name._w }
  end
  local WIDE, GAME = { 117, 15.3, 117, 15.3, 102 }, { 70, 10, 74, 7, 55 }

  it("are longer, taller and of the same height, on the four frames", function()
    local ns = H.load()
    for _, frame in ipairs(H.party) do
      assert.are.same(WIDE, sizes(frame))
      assert.are.equal(0, frame.Texture._alpha)
      for _, piece in ipairs(ns.PartyBars.looks[frame].pictures[1].pieces) do assert.is_true(piece:IsShown()) end
    end
    assert.is_nil(_G.PlayerFrame.HealthBarContainer._w) -- the party's only
  end)

  -- a piece: its place in the frame, and in the player's art (198 x 71, centred on 116, 50)
  local function place(p)
    local at, c = p._points[1], p._coords
    return { x = at[4], y = -at[5], w = p._w, h = p._h,
      from = c[1] / 0.5 * 198 + 17, to = c[2] / 0.5 * 198 + 17,
      top = c[3] / 0.25 * 71 + 14.5, bottom = c[4] / 0.25 * 71 + 14.5 }
  end

  it("are drawn from the player's art, without a gap", function()
    local pieces = H.load().PartyBars.looks[H.party[1]].pictures[1].pieces
    assert.are.equal(4 * 7 + 1, #pieces) -- columns by rows, and the ring
    local left, right, top, bottom, area = 99, 0, 99, 0, 0
    for i, p in ipairs(pieces) do
      assert.are.equal("UI-HUD-UnitFrame-Player-PortraitOn", p._texture)
      if i < #pieces then
        local at = place(p)
        assert.is_true(at.w > 0 and at.h > 0)
        assert.is_true(at.to > at.from and at.bottom > at.top)
        left, right = math.min(left, at.x), math.max(right, at.x + at.w)
        top, bottom = math.min(top, at.y), math.max(bottom, at.y + at.h)
        area = area + at.w * at.h
      end
    end
    assert.is_true(math.abs(area - (right - left) * (bottom - top)) < 1e-6)
  end)

  it("keep the edges as thick as each other, and stretch only what is between", function()
    local pieces = H.load().PartyBars.looks[H.party[1]].pictures[1].pieces
    for i = 1, 7 do -- the rows of the first column; edges are the odd ones
      local at = place(pieces[i])
      if i % 2 == 1 then assert.is_true(math.abs(at.h / (at.bottom - at.top) - 0.9) < 1e-6) end
      assert.is_true(math.abs(at.w / (at.to - at.from) - 0.9) < 1e-6) -- the upright by the bars
    end
  end)

  it("have their left end behind the ring, taken clear of it", function()
    local ns = H.load()
    local looks = ns.PartyBars.looks[H.party[1]].pictures
    local pieces = looks[1].pieces
    for i = 1, #pieces - 1 do assert.is_true(place(pieces[i]).from >= 85) end -- the ring ends there
    local ring, end_ = place(pieces[#pieces]), place(pieces[#pieces - 1])
    assert.is_true(end_.x > ring.x and end_.x < ring.x + ring.w)
    assert.is_true(math.abs(ring.w / (ring.to - ring.from) - ring.h / (ring.bottom - ring.top)) < 1e-6)
    assert.is_truthy(pieces[#pieces]._mask)
    assert.are.equal(3 * 7 + 1, #looks[3].pieces) -- the glow above the portrait goes without it
  end)

  it("fill their boxes, whose corners the game's masks would cut", function()
    H.load()
    local frame = H.party[1]
    local health, mana = frame.HealthBarContainer, frame.ManaBar
    local function at(f) local p = last(f) return { p[4], f._w, f._h } end
    assert.are.same(at(health), at(mana))
    for _, mask in ipairs({ health.HealthBarMask, mana.ManaBarMask }) do
      assert.are.equal("Interface\\Buttons\\WHITE8X8", mask._texture)
    end
  end)

  describe("are filled edge to edge", function()
    local CLASSIC = "Interface\\TargetingFrame\\UI-StatusBar"
    local function bars() return H.party[1].HealthBarContainer.HealthBar, H.party[1].ManaBar end
    local function file(bar) return bar:GetStatusBarTexture()._texture end

    it("by the classic bar, in the colour of the game's art", function()
      H.load()
      local health, mana = bars()
      assert.are.equal(CLASSIC, file(health))
      assert.are.equal(CLASSIC, file(mana))
      assert.is_true(health._barColour[2] > 0.5 and mana._barColour[3] > 0.5)
      mana:SetStatusBarTexture("UI-HUD-UnitFrame-Party-PortraitOn-Bar-Rage")
      mana:SetStatusBarColor(1, 1, 1)
      assert.are.equal(CLASSIC, file(mana))
      assert.is_true(mana._barColour[1] > 0.5 and mana._barColour[3] < 0.5)
    end)

    it("but for a kind of power unknown to the addon, which keeps the game's art and colour", function()
      H.load()
      local _, mana = bars()
      mana:SetStatusBarTexture("UI-HUD-UnitFrame-Party-PortraitOn-Bar-Mana-Status")
      mana:SetStatusBarColor(0.1, 0.2, 0.3)
      assert.is_nil(file(mana))
      assert.are.same({ 0.1, 0.2, 0.3 }, mana._barColour)
    end)

    it("in grey for someone offline", function()
      H.load()
      local health = bars()
      H.offline = { party1 = true }
      health:SetStatusBarDesaturated(true)
      assert.are.same({ 0.5, 0.5, 0.5 }, health._barColour)
      H.offline = {}
      health:SetStatusBarDesaturated(false)
      assert.is_true(health._barColour[2] > 0.8)
    end)

    it("and have the game's art back with its size, until the fight ends", function()
      H.load()
      H.combat = true
      H.party[1]:ToPlayerArt()
      for _, bar in ipairs({ bars() }) do
        assert.is_truthy(bar:GetStatusBarTexture()._atlas)
        assert.are.same({ 1, 1, 1 }, bar._barColour)
      end
      H.combat = false
      H.fire("PLAYER_REGEN_ENABLED")
      for _, bar in ipairs({ bars() }) do assert.are.equal(CLASSIC, file(bar)) end
    end)
  end)

  it("stay level with the portrait", function()
    H.load()
    local frame = H.party[1]
    local health, mana = frame.HealthBarContainer, frame.ManaBar
    assert.are.equal(-13, last(health)[5])
    local top, bottom = -5, -last(mana)[5] + mana._h + 3
    assert.is_true(math.abs((top + bottom) / 2 - 23.7) < 3)
  end)

  it("have a larger portrait, still in its ring, and the game's while it lays the frame out in combat", function()
    local ns = H.load()
    local frame = H.party[1]
    local function centre(f)
      local at = last(f)
      return at[4] + f._w / 2, at[5] - f._h / 2
    end
    local x, y = centre(frame.Portrait)
    assert.is_true(frame.Portrait._w > 37 * 1.4)
    local ring = ns.PartyBars.looks[frame].pictures[1].pieces[29]
    local ringX, ringY = centre(ring)
    assert.is_true(math.abs(x - ringX) < 4 and math.abs(y - ringY) < 4)
    H.combat = true
    frame:ToPlayerArt()
    assert.are.equal(37, frame.Portrait._w)
    assert.are.same({ 7, -6 }, { last(frame.Portrait)[4], last(frame.Portrait)[5] })
    assert.are.equal(0.6, frame.PartyMemberOverlay.PVPIcon._scale)
    local crest = last(frame.PartyMemberOverlay.PVPIcon)
    assert.is_true(math.abs(crest[4] - 24) < 1e-6 and math.abs(crest[5] + 68) < 1e-6)
  end)

  it("have the dispel button over their corner, under the debuffs and clear of the row", function()
    local button = H.load().Frames.overlays[H.party[1]].dispel.button
    local at = button._points[1]
    local left, top, bottom = at[4] - button._w / 2, at[5] + button._h / 2, at[5] - button._h / 2
    assert.is_true(left < 185 and left > 176) -- the art ends at 185
    assert.is_true(top < -15) -- the debuffs are 15 high
    assert.is_true(bottom >= -53) -- where the row starts
    assert.is_true(H.party[1].NotPresentIcon._points[1][4] + 120 > at[4] + button._w / 2)
  end)

  it("come back after the game lays the frame out, at the end of the fight if in combat", function()
    local ns = H.load()
    local frame = H.party[1]
    frame:ToPlayerArt()
    assert.are.same(WIDE, sizes(frame))
    H.combat = true
    frame:ToPlayerArt()
    assert.are.same(GAME, sizes(frame))
    assert.are.equal(1, frame.Texture._alpha)
    assert.is_false(ns.PartyBars.looks[frame].pictures[1].pieces[1]:IsShown())
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    assert.are.same(WIDE, sizes(frame))
    assert.are.equal(0, frame.Texture._alpha)
  end)

  it("have the glows follow the game's", function()
    local ns = H.load()
    local frame = H.party[1]
    local glow = ns.PartyBars.looks[frame].pictures[2].pieces[1]
    assert.is_false(glow:IsShown())
    frame.Flash:SetVertexColor(1, 0, 0)
    frame.Flash:Show()
    assert.is_true(glow:IsShown())
    assert.are.same({ 1, 0, 0 }, glow._vertex)
    frame.Flash:Hide()
    assert.is_false(glow:IsShown())
  end)

  it("write a name still too long smaller, and the next one at its size", function()
    H.load()
    local name = H.party[1].Name
    name:SetText("Garzak Barbecuivre")
    assert.is_true(name._textScale < 1 and name._textScale >= 0.75)
    name:SetText("Panda Moisi")
    assert.are.equal(1, name._textScale)
  end)

  it("are left to the game on a client whose frame is made otherwise", function()
    local ns = H.load({ noAtlas = true })
    assert.is_nil(H.party[1].HealthBarContainer._w)
    assert.is_nil(H.party[1].Texture._alpha)
    assert.are.equal(122, ns.Frames.overlays[H.party[1]].dispel.button._points[1][4])
  end)
end)

describe("the room between the party's frames", function()
  local function y(i) return last(H.party[i])[5] end

  it("is larger than the game's, also after it stacks them again", function()
    local more = H.load().PartyLayout.between
    for _ = 1, 2 do
      for i = 1, 4 do assert.are.equal(-(63 + more) * (i - 1), y(i)) end
      _G.PartyFrame:Layout()
    end
    assert.is_nil(_G.PartyFrame.spacing) -- never written
  end)

  it("does not add up on a hidden frame, which the game leaves in place", function()
    local more = H.load().PartyLayout.between
    H.party[3]:Hide()
    for _ = 1, 3 do _G.PartyFrame:Layout() end
    assert.are.equal(-2 * (63 + more), y(3))
    H.party[3]:Show()
    _G.PartyFrame:Layout()
    assert.are.equal(-2 * (63 + more), y(3))
  end)

  it("comes back at the end of the fight when the group changed in combat", function()
    local more = H.load().PartyLayout.between
    H.combat = true
    _G.PartyFrame:Layout()
    assert.are.equal(-63, y(2))
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    assert.are.equal(-(63 + more), y(2))
  end)

  it("is the game's where the addon does not lengthen the frames", function()
    H.load({ noAtlas = true })
    assert.are.equal(-63, y(2))
  end)
end)
