-- Tests for GFS UnitFrames: the original kind of frames, and going from a kind to another.
local H = dofile("spec/helpers.lua")
local last = H.last
local HOLY, OATH = { 635, "Holy Light", "Rank 1", true }, { 1328548, "Oath of Light", "", true }

local function load(mode, opts)
  opts = opts or {}
  opts.db = opts.db or {}
  opts.db.party = { mode = mode, buffs = "right", portrait = false }
  opts.db.spells = { left = { id = 635 }, middle = { id = 635 }, right = { id = 635 } }
  opts.book = opts.book or { HOLY, OATH, { 1152, "Purify", "", true }, { 19740, "Might", "", true } }
  return H.load(opts)
end
local function of(ns, i) return ns.Frames.overlays[H.party[i or 1]] end
local function ownFrame(ns)
  for key, overlay in pairs(ns.Frames.overlays) do
    if overlay.view and key ~= _G.PlayerFrame and ns.UnitOf(key) == "player" then return overlay end
  end
end
-- left, top, right, bottom in PartyFrame
local function rect(overlay, widget, centred)
  local at, frame = last(widget), last(overlay.frame)
  local x, y = frame[4] + at[4], frame[5] + at[5]
  if centred then x, y = x - widget._w / 2, y + widget._h / 2 end
  return { x, y, x + widget._w, y - widget._h }
end
local function apart(a, b) return a[3] <= b[1] or b[3] <= a[1] or a[4] >= b[2] or b[4] >= a[2] end

describe("original frames", function()
  it("are what a new character has, and one who had the addon before the choice", function()
    local ns = H.load({ fresh = true })
    assert.are.equal("original", ns.Party.Choice().mode)
    assert.is_nil(ownFrame(ns)) -- the game's is enough
  end)

  it("have the portrait, the name above two bars of the same height, and both in %", function()
    local view = of(load("original", { units = { party1 = { "Laure", "PRIEST" } } })).view
    assert.are.equal(view.life._h, view.power._h)
    assert.is_true(last(view.name)[5] > last(view.life)[5] and last(view.role)[5] > last(view.life)[5])
    assert.are.same({ "100%", "50%", true }, { view.percent._text, view.powerText._text, view.powerText:IsShown() })
    assert.is_true(view.portrait.holder:IsShown())
    assert.is_true(last(view.life)[4] >= view.portrait.holder._w * view.portrait.holder._scale) -- clear of the ring
  end)

  it("cast on the name too, with the three mouse buttons", function()
    local ns = load("original")
    local overlay = of(ns)
    for n = 1, 3 do assert.are.same({ "spell", "Holy Light" }, { H.click(overlay.bars, n) }) end
    local top = overlay.bars._points[#overlay.bars._points - 1]
    assert.are.same({ "TOPLEFT", overlay.view.life, "TOPLEFT", 0, 18 }, top)
    assert.are.equal("target", (H.click(overlay.frame, 1))) -- the portrait
  end)

  for _, class in ipairs({ "PALADIN", "PRIEST", "DRUID", "SHAMAN", "ROGUE" }) do
    it("have the buttons of a " .. class:lower() .. ", and nothing over something else", function()
      local ns = load("original", { class = class, book = { HOLY, { 1152, "Purify", "", true },
        { 19740, "Might", "", true }, { 527, "Dispel Magic", "", true }, { 1243, "Fortitude", "", true },
        { 14752, "Divine Spirit", "", true }, { 976, "Shadow Protection", "", true },
        { 2782, "Remove Curse", "", true },
        { 1126, "Mark", "", true }, { 467, "Thorns", "", true }, { 526, "Cure Poison", "", true } } })
      local all = {}
      for i = 1, 4 do
        local overlay = of(ns, i)
        local life, power = rect(overlay, overlay.view.life), rect(overlay, overlay.view.power)
        local parts = { { life[1], life[2] + 18, life[3], power[4] } }
        assert.are.equal(class ~= "ROGUE", overlay.dispel.button:IsShown())
        if class ~= "ROGUE" then
          local dispel = rect(overlay, overlay.dispel.button, true)
          dispel[1] = dispel[1] + 1 -- on the corner of the box, on purpose
          parts[#parts + 1] = dispel
        end
        for _, round in ipairs(overlay.buffs) do
          if round.button:IsShown() then parts[#parts + 1] = rect(overlay, round.button, true) end
        end
        local frame = last(overlay.frame)
        local function icons(container, count)
          local at = last(container)
          local x, y = frame[4] + at[4], frame[5] + at[5]
          parts[#parts + 1] = { x, y, x + count * 20 - 3, y - 17 }
        end
        icons(overlay.auras.main.container, 5)
        icons(overlay.auras.apart.container, 5)
        assert.is_false(overlay.label:IsShown())
        for _, part in ipairs(parts) do all[#all + 1] = part end
      end
      for a = 1, #all do
        for b = a + 1, #all do assert.is_true(apart(all[a], all[b]), a .. " over " .. b) end
      end
    end)
  end

  it("keep the game's focus frame, with the clicks and the oath over it, for an ally only", function()
    local ns = load("original")
    local focus = ns.Frames.focus
    assert.is_nil(focus.view)
    assert.are.same({ "spell", "Holy Light" }, { H.click(focus.bars, 1) })
    assert.are.equal("focus", ns.UnitOf(focus.bars))
    assert.are.same({ "spell", "Oath of Light" }, { H.click(focus.focus.button, 1) })
    assert.are.equal("[@focus,help] show; hide", focus.frame._drivers.visibility)
    assert.is_nil(_G.FocusFrame._alpha)
    local main = _G.FocusFrame.TargetFrameContent.TargetFrameContentMain
    assert.are.equal(main.ManaBar, last(focus.bars)[2])
  end)

  it("do without the focus on a client without the game's parts", function()
    local ns = load("original")
    _G.FocusFrame.TargetFrameContent = nil
    assert.is_nil(ns.Focus.Bars(_G.FocusFrame))
  end)
end)

describe("a change of kind", function()
  local function go(ns, mode)
    ns.db.party.mode = mode
    ns.Frames.Update()
  end

  it("moves everything, and has one focus frame and the player's own where it should", function()
    local ns = load("original")
    for _, mode in ipairs({ "bars", "original", "tiles", "bars", "original" }) do
      go(ns, mode)
      local compact, shown = mode ~= "original", 0
      assert.are.equal(compact, ownFrame(ns) ~= nil)
      assert.are.equal(compact, ns.Frames.focus.view ~= nil)
      for _, f in ipairs(H.frames) do
        if f._drivers and f._drivers.visibility == "[@focus,help] show; hide" then shown = shown + 1 end
      end
      assert.are.equal(1, shown)
      local overlay = of(ns, 2)
      assert.are.equal(mode ~= "tiles" and not compact, overlay.view.portrait ~= nil
        and overlay.view.portrait.holder:IsShown())
      assert.are.equal(not compact, overlay.auras.apart ~= nil and overlay.auras.apart.container:IsShown())
      assert.are.equal(not compact, overlay.auras.main.container._groups.debuffs.off == true)
      assert.are.equal(compact, overlay.label:IsShown())
      assert.are.equal("party2", overlay.view.unit)
    end
  end)

  it("gives the round buttons their size in each kind, and leaves the edge and the names at theirs", function()
    for _, start in ipairs({ "original", "bars" }) do
      local ns = load(start)
      for _, mode in ipairs({ "tiles", "original", "bars" }) do
        go(ns, mode)
        local overlay = of(ns)
        local dispel, slot = overlay.dispel, overlay.buffs[1]
        local place = ns.Party.Where(1)
        assert.is_true(math.abs(dispel.size * dispel.button._scale - place.dispel[3]) < 1e-9)
        assert.is_true(math.abs(slot.size * slot.button._scale - place.slot(1)[3] * place.scale) < 1e-9)
        for _, part in ipairs({ overlay.label, overlay.edges[1].pieces[1] }) do
          local scale, frame = 1, part._parent
          while frame and frame ~= overlay.frame do scale, frame = scale * (frame._scale or 1), frame._parent end
          assert.is_true(math.abs(scale - 1) < 1e-9)
        end
      end
    end
  end)

  it("leaves no piece of the last box, and draws without a gap", function()
    local ns = load("original")
    for _, mode in ipairs({ "original", "bars", "tiles", "original" }) do
      go(ns, mode)
      local area, left, right, top, bottom = 0, 999, -999, -999, 999
      for _, piece in ipairs(of(ns).view.box.pieces) do
        if piece._texture then
          local at = last(piece)
          area = area + piece._w * piece._h
          left, right = math.min(left, at[4]), math.max(right, at[4] + piece._w)
          top, bottom = math.max(top, at[5]), math.min(bottom, at[5] - piece._h)
        end
      end
      assert.is_true(math.abs(area - (right - left) * (top - bottom)) < 1e-6)
    end
  end)

  it("has the game colour the new pieces of the light's edge", function()
    local ns = load("tiles")
    go(ns, "original")
    local overlay = of(ns)
    local light = overlay.dispel.container._slots.left.frame
    for _, piece in ipairs(overlay.edges[1].pieces) do assert.is_truthy(light._typed[piece]) end
  end)

  it("is offered in the settings, the choices of the bars greyed out for the others", function()
    local ns = load("bars")
    local mode = H.menu(H.dropdowns()[4])
    for _, text in ipairs({ ns.L.MODE_ORIGINAL, ns.L.MODE_BARS, ns.L.MODE_TILES }) do assert.is_truthy(mode[text]) end
    mode[ns.L.MODE_ORIGINAL].pick()
    assert.are.equal("original", ns.Party.Choice().mode)
    assert.is_nil(ownFrame(ns))
  end)
end)
