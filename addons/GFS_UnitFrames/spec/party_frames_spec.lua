-- Tests for GFS UnitFrames: the party's frames, in bars and in tiles.
local H = dofile("spec/helpers.lua")
local last = H.last
local UNITS = { party1 = { "Laure", "PRIEST" }, party2 = { "Brom", "WARRIOR" } }

local function load(party, opts)
  opts = opts or {}
  opts.units = opts.units or UNITS
  opts.db = opts.db or {}
  opts.db.party = party
  return H.load(opts)
end
local function of(ns, i) return ns.Frames.overlays[H.party[i or 1]] end
local function own(ns)
  for key, overlay in pairs(ns.Frames.overlays) do
    if overlay.view and key ~= _G.FocusFrame and ns.UnitOf(key) == "player" then return overlay end
  end
end
-- left, top, right, bottom of a widget placed from its frame's top left corner, in PartyFrame
local function rect(overlay, widget, centred)
  local at, view = last(widget), last(overlay.view.frame)
  local x, y = view[4] + at[4], view[5] + at[5]
  if centred then -- a round button: what is seen of it, its ring
    local radius = widget._w * 0.82 / 2
    return { x - radius, y + radius, x + radius, y - radius }
  end
  return { x, y, x + widget._w, y - widget._h }
end
local function apart(a, b) return a[3] <= b[1] or b[3] <= a[1] or a[4] >= b[2] or b[4] >= a[2] end
local function bars(overlay)
  local life, power = rect(overlay, overlay.view.life), rect(overlay, overlay.view.power)
  return { life[1], life[2], life[3], power[4] }
end

describe("the party's frames", function()
  it("take the place of the game's, transparent and deaf, also after the game makes them visible", function()
    local ns = load()
    for i, frame in ipairs(H.party) do
      assert.are.equal(0, frame._alpha)
      frame:SetAlpha(0.6) -- a member in another phase
      assert.are.equal(0, frame._alpha)
      for _, part in ipairs({ frame, frame.HealthBarContainer.HealthBar, frame.ManaBar }) do
        assert.is_false(part._mouse)
      end
      assert.is_true(last(frame.AuraFrameContainer)[5] > 5000)
      local view = of(ns, i).view
      assert.is_true(view.frame._ignoresAlpha)
      assert.are.equal(frame, view.frame._parent) -- shows and hides with it
      assert.are.equal(_G.PartyFrame, last(view.frame)[2])
    end
    assert.is_nil(_G.PlayerFrame._alpha)
  end)

  it("show the health, the power, the whole name and the health in %", function()
    local ns = load()
    local view = of(ns).view
    assert.are.same({ 1000, 1000, 50 }, { view.life._value, view.life._max, view.power._value })
    assert.are.same({ "Laure Surname", "100%" }, { view.name._text, view.percent._text })
    H.life.party1 = 620
    H.fire("UNIT_HEALTH", "party1")
    assert.are.same({ 620, "62%" }, { view.life._value, view.percent._text })
    assert.is_true(view.power._barColour[3] > 0.5)
    assert.are.same({ "50%", true }, { view.powerText._text, view.powerText:IsShown() })
    for _, fs in ipairs({ view.name, view.percent, view.powerText }) do -- one font
      assert.are.equal("GameFontNormalSmall", fs._template)
    end
    for _, statusBar in ipairs({ view.life, view.power }) do -- plain: no art whose pixels show
      assert.are.same({ 1, 1, 1, 1 }, statusBar:GetStatusBarTexture()._color)
    end
    assert.is_true(of(ns, 2).view.power._barColour[1] > 0.5) -- rage
  end)

  it("shade the bars from left to right, on the whole bar, cut where the filled part ends", function()
    local ns = load()
    local view = of(ns).view
    for _, statusBar in ipairs({ view.life, view.power, of(ns, 2).view.power }) do -- health, mana, rage
      local shade = statusBar.shade
      assert.is_true(shade.cut:IsShown() and shade.cut._clips)
      assert.are.equal(statusBar:GetStatusBarTexture(), shade.cut._all)
      for _, part in ipairs({ shade.left, shade.right, shade.top, shade.bottom }) do
        assert.are.equal(statusBar, part._points[1][2]) -- not the filled part, which moves
        assert.are.equal(statusBar, part._points[2][2])
      end
      local left, right = shade.left._gradient, shade.right._gradient
      assert.are.same({ "HORIZONTAL", "HORIZONTAL" }, { left[1], right[1] })
      assert.are.same(left[3], right[2]) -- no step in the middle
      assert.is_true(left[2][2] < left[3][2] and right[2][2] < right[3][2]) -- lighter to the right
    end
    H.offline = { party1 = true }
    ns.Frames.UpdateUnits()
    assert.are.same({ 0.5, 0.5, 0.5 }, { unpack(view.life.shade.left._gradient[3], 1, 3) })
  end)

  it("keep plain bars on a client that cannot cut the shade", function()
    H.missing = { SetClipsChildren = true }
    local ns = load()
    H.missing = {}
    local view = of(ns).view
    assert.is_nil(view.life.shade)
    assert.are.same({ 0.36, 0.83, 0.21 }, view.life._barColour)
  end)

  it("hand the values the game hides to its widgets only", function()
    local ns = load()
    local secret = setmetatable({}, { __eq = error, __lt = error, __add = error, __concat = error })
    _G.issecretvalue = function(v) return rawequal(v, secret) end
    _G.UnitHealth = function() return secret end
    _G.UnitGroupRolesAssignedEnum = function() return secret end
    local view = of(ns).view
    view.role:Show()
    ns.View.Update(view)
    _G.issecretvalue = nil
    assert.is_true(rawequal(view.life._value, secret))
    assert.is_true(view.role:IsShown()) -- the last role known stays
  end)

  it("say who is dead or offline, and fade out of range", function()
    local ns = load()
    local view = of(ns).view
    H.dead.party1 = true
    H.fire("UNIT_FLAGS", "party1")
    assert.are.equal("Dead", view.percent._text)
    H.dead, H.offline = {}, { party1 = true }
    H.fire("UNIT_CONNECTION", "party1", false)
    assert.are.equal("Offline", view.percent._text)
    assert.are.same({ 0.5, 0.5, 0.5 }, view.life._barColour)
    H.reach.party1 = false
    H.combat = true
    for _, f in ipairs(H.frames) do
      if f._parent == view.frame and f._scripts.OnUpdate then f._scripts.OnUpdate(f, 1) end
    end
    assert.is_true(view.frame._alpha < 0.5)
  end)

  it("show the role, the leader, a ready check and the glow of who is attacked", function()
    local ns = load()
    local view = of(ns).view
    assert.is_false(view.role:IsShown())
    H.roles.party1 = 0
    H.fire("PLAYER_ROLES_ASSIGNED")
    assert.is_true(view.role:IsShown())
    H.leader = "party1"
    H.fire("PARTY_LEADER_CHANGED")
    assert.is_true(view.leader:IsShown())
    H.readyCheck = "ready"
    H.fire("READY_CHECK")
    assert.are.equal("Interface\\RaidFrame\\ReadyCheck-Ready", view.ready._texture)
    H.fire("READY_CHECK_FINISHED")
    for _, fn in ipairs(H.later) do fn() end
    assert.is_false(view.ready:IsShown())
    H.party[1].Flash:Show() -- the game's own glow
    assert.is_true(view.threat.pieces[1]:IsShown())
    H.party[1].Flash:Hide()
    assert.is_false(view.threat.pieces[1]:IsShown())
  end)

  it("target and open the menu where no spell is", function()
    local ns = load()
    local frame = of(ns).view.frame
    assert.are.equal("target", (H.click(frame, 1)))
    assert.are.equal(H.party[1], frame:GetAttribute("*clickbutton2"))
    assert.are.equal(H.party[1], of(ns).bars:GetAttribute("*clickbutton2"))
    assert.are.equal("party1", ns.UnitOf(of(ns).bars))
  end)

  it("are drawn without a gap", function()
    local view = of(load()).view
    local area, left, right, top, bottom = 0, 999, -999, -999, 999
    for _, piece in ipairs(view.box.pieces) do
      local at = last(piece)
      assert.is_true(piece._w > 0 and piece._h > 0)
      area = area + piece._w * piece._h
      left, right = math.min(left, at[4]), math.max(right, at[4] + piece._w)
      top, bottom = math.max(top, at[5]), math.min(bottom, at[5] - piece._h)
    end
    assert.is_true(math.abs(area - (right - left) * (top - bottom)) < 1e-6)
  end)

  it("work on a client without the game's art or aura containers", function()
    assert.is_nil(of(load(nil, { noAtlas = true })).view.box)
    assert.is_nil(of(load(nil, { noContainer = true })).auras)
  end)
end)

describe("bars", function()
  for _, case in ipairs({ { "right", false }, { "right", true }, { "below", false }, { "below", true } }) do
    it("do not overlap, buffs " .. case[1] .. (case[2] and ", portraits" or ""), function()
      local ns = load({ mode = "bars", buffs = case[1], portrait = case[2] }, { class = "PRIEST",
        book = { { 1243, "Fortitude", "", true }, { 14752, "Divine Spirit", "", true },
          { 527, "Dispel Magic", "", true } } })
      local before, line = nil, nil
      for i = 0, 4 do
        local overlay = i == 0 and own(ns) or of(ns, i)
        local zone = bars(overlay)
        assert.is_true(zone[3] - zone[1] == 156 and zone[2] - zone[4] >= 33) -- easy to click
        local dispel = rect(overlay, overlay.dispel.button, true)
        assert.is_true(line == nil or dispel[1] >= line[3] and math.abs(dispel[2] - line[2]) < 1e-6)
        line = dispel
        assert.is_true(dispel[2] < last(of(ns, 4).view.frame)[5] - 38) -- under the last frame
        local parts = { zone, dispel, rect(overlay, overlay.buffs[1].button, true),
          rect(overlay, overlay.buffs[2].button, true) }
        local mine = last(overlay.auras.main.container)
        local x, y = mine[4], last(overlay.view.frame)[5] + mine[5]
        parts[#parts + 1] = { x, y, x + 100, y - 20 }
        for a = 1, #parts do
          for b = a + 1, #parts do assert.is_true(apart(parts[a], parts[b])) end
          for _, other in ipairs(before or {}) do assert.is_true(apart(parts[a], other)) end
        end
        before = parts
        assert.are.equal(case[2], overlay.view.portrait ~= nil and overlay.view.portrait.holder:IsShown())
        if case[2] then assert.are.equal(i == 0 and "player" or "party" .. i, overlay.view.portrait.face._portrait) end
      end
    end)
  end

  it("have the dispel button always there, in grey, and icons easy to read", function()
    local ns = load()
    local dispel, auras = of(ns).dispel, of(ns).auras
    assert.are.same({ true, true }, { dispel.back:IsShown(), dispel.idle._grey })
    assert.is_nil(dispel.back._alpha)
    assert.are.same({ "spell", "Purify" }, { H.click(dispel.button, 1) })
    assert.is_true(auras.main.container._groups.buffs.button._w >= 16)
  end)
end)

describe("tiles", function()
  it("have their dispel buttons close together, as the bars have, and the slots close to the bars", function()
    for _, choice in ipairs({ { mode = "tiles" }, { mode = "bars" }, { mode = "bars", buffs = "below" } }) do
      local ns = load(choice)
      local all = { own(ns), of(ns, 1), of(ns, 2), of(ns, 3), of(ns, 4) }
      for i = 2, 5 do
        local a, b = rect(all[i - 1], all[i - 1].dispel.button, true), rect(all[i], all[i].dispel.button, true)
        assert.is_true(b[1] > a[3] and b[1] - a[3] < 7)
      end
      if choice.mode == "bars" then
        local one, two = rect(all[2], all[2].buffs[1].button, true), ns.Party.Where(1).slot(2)
        local gap = two[1] - last(all[2].buffs[1].button)[4] - (one[3] - one[1])
        assert.is_true(gap > 0 and gap < 3)
        local frame = bars(all[2])
        if choice.buffs ~= "below" then assert.is_true(one[1] - frame[3] - 3 > 0 and one[1] - frame[3] - 3 < 3) end
      end
    end
  end)

  it("have the player's own above two columns, and the five dispel buttons in one line", function()
    local ns = load({ mode = "tiles" })
    local mine = own(ns)
    assert.are.equal(H.party[1], mine.view.frame._parent) -- there while the group is
    assert.are.equal(_G.PlayerFrame, mine.view.frame.gameFrame)
    local all = { mine, of(ns, 1), of(ns, 2), of(ns, 3), of(ns, 4) }
    local parts, x, y = {}, nil, nil
    for _, overlay in ipairs(all) do
      parts[#parts + 1] = bars(overlay)
      local at = rect(overlay, overlay.dispel.button, true)
      assert.is_true(x == nil or at[1] > x)
      assert.is_true(y == nil or math.abs(at[2] - y) < 1e-6)
      x, y = at[3], at[2]
      parts[#parts + 1] = at
      assert.is_true(overlay.label:IsShown())
      assert.is_true(overlay.auras.opens == overlay.auras.detail)
    end
    for a = 1, #parts do
      for b = a + 1, #parts do assert.is_true(apart(parts[a], parts[b])) end
    end
    assert.are.same({ "Garzak", "Laure" }, { mine.label._text, all[2].label._text })
    assert.are.equal("player", ns.UnitOf(mine.bars))
    assert.are.equal("player", mine.dispel.container._unit)
  end)

  it("have their edge in place from the start: later the game may refuse to move it", function()
    local ns = load({ mode = "tiles" })
    local moved = ns.Art.PlaceBox
    ns.Art.PlaceBox = function(drawn, ...)
      if drawn.pieces[1]._parent ~= drawn.host then error("refused") end -- the edges, on the game's buttons
      return moved(drawn, ...)
    end
    assert.has_no.errors(function() ns.Frames.Update() end)
    assert.is_true(#of(ns).edges[1].pieces[1]._points > 0)
  end)

  it("light their edge with the dispel button", function()
    local overlay = of(load({ mode = "tiles" }))
    local edge = overlay.edges[1]
    assert.are.equal(overlay.dispel.container._slots.left.frame, edge.pieces[1]._parent._parent)
    assert.are.equal(overlay.view.frame, last(edge.pieces[1])[2])
    assert.is_true(edge.pieces[1]:IsShown())
  end)

  it("keep the slots and buffs inside, whatever the class", function()
    for _, class in ipairs({ "PRIEST", "PALADIN", "WARRIOR", "ROGUE" }) do
      local ns = load({ mode = "tiles" }, { class = class, book = { { 1243, "Fortitude", "", true },
        { 14752, "Divine Spirit", "", true }, { 976, "Shadow Protection", "", true }, { 19740, "Might", "", true } } })
      for i = 0, 4 do
        local place = ns.Party.Where(i)
        local most = place.buffs.most + place.debuffs.most
        assert.is_true(place.buffs.most >= 0 and place.debuffs.most >= 0)
        local pitch = (ns.Layout.BUFF + ns.Layout.BUFF_GAP) * place.scale
        assert.is_true(place.buffs.x + most * pitch <= place.box.left + place.box.width - 30)
      end
    end
  end)

  it("come and go with the choice, at the end of the fight if in combat", function()
    local ns = load()
    local mode = H.menu(H.dropdowns()[4])
    mode[ns.L.MODE_TILES].pick()
    local mine = own(ns)
    assert.are.equal(H.party[1], mine.view.frame._parent)
    H.combat = true
    mode[ns.L.MODE_BARS].pick()
    assert.are.equal(H.party[1], mine.view.frame._parent)
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    assert.are.equal(156, mine.view.life._w)
    assert.are.equal(156, of(ns).view.life._w)
  end)

  it("put the leader's crown on the portrait's head, or on the corner without portraits", function()
    for _, portrait in ipairs({ true, false }) do
      local ns = H.load({ db = { party = { mode = "bars", buffs = "right", portrait = portrait } } })
      local view = of(ns, 1).view
      local crown, box = H.last(view.leader), H.last(view.life)
      if portrait then
        local face = H.last(view.portrait.holder)
        assert.are.equal(face[4], crown[4]) -- in the middle
        local top = face[5] + ns.Layout.PORTRAIT
        assert.is_true(crown[5] + view.leader._h / 2 > top and crown[5] - view.leader._h / 2 < top)
        assert.is_true(view.over:GetFrameLevel() > view.portrait.holder:GetFrameLevel())
      else
        assert.is_true(crown[4] > box[4] + view.life._w / 2)
      end
    end
  end)
end)
