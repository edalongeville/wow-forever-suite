-- Tests for GFS UnitFrames: the mini frames.
local H = dofile("spec/helpers.lua")
local last = H.last

describe("the mini frames", function()
  local function load(opts)
    opts = opts or {}
    opts.db = opts.db or {}
    opts.db.mini = opts.db.mini or { on = true }
    opts.db.spells = { left = { id = 635 }, right = { id = 635 } }
    return H.load(opts)
  end
  -- the player's, then the members', by their unit; and the line they are on
  local function real(ns)
    local found, host = {}, nil
    for frame, overlay in pairs(ns.Frames.overlays) do
      if overlay.view and overlay.view.simple then
        found[last(frame)[4]] = overlay
        host = frame._parent
      end
    end
    local list = {}
    for _, overlay in pairs(found) do list[#list + 1] = overlay end
    table.sort(list, function(a, b) return last(a.frame)[4] < last(b.frame)[4] end)
    return list, host
  end
  local function mouse(frame, script) frame._hooks[script](frame, "LeftButton") end

  it("are an option, off by default", function()
    local ns = H.load()
    assert.is_false(ns.Mini.Enabled())
    assert.are.equal(0, #real(ns))
  end)

  it("are the player then the four members, in one line, for a party and not a raid", function()
    local ns = load()
    local list, host = real(ns)
    assert.are.equal(5, #list)
    for i, unit in ipairs({ "player", "party1", "party2", "party3", "party4" }) do
      assert.are.equal(unit, list[i].view.unit)
      assert.are.equal(unit, ns.UnitOf(list[i].bars))
      local at = last(list[i].frame)
      assert.are.equal(0, at[5])
      if i > 1 then
        assert.is_true(at[4] >= last(list[i - 1].frame)[4] + list[i - 1].frame._w)
        assert.are.equal("[@" .. unit .. ",exists] show; hide", list[i].frame._drivers.visibility)
      end
    end
    assert.is_true(last(list[5].frame)[4] + list[5].frame._w <= host._w + 0.01)
    assert.is_true(host._w * 1.43 < 510) -- about 500 pixels on Eric's screen
    assert.are.equal("[group:raid] hide; show", host._drivers.visibility)
  end)

  it("show while alone too, unless turned off", function()
    local ns = load()
    local _, host = real(ns)
    assert.is_true(ns.Mini.Solo())
    ns.db.mini.solo = false
    ns.Frames.Update()
    assert.are.equal("[group:raid] hide; [group] show; hide", host._drivers.visibility)
    ns.db.mini.solo = true
    ns.Frames.Update()
    assert.are.equal("[group:raid] hide; show", host._drivers.visibility)
  end)

  it("show the first name, the role and the health in %, and nothing else", function()
    local ns = load({ units = { party1 = { "Laure", "PRIEST" } } })
    H.leader = "party1"
    ns.Frames.UpdateUnits()
    local view = real(ns)[2].view
    assert.are.same({ "Laure", "100%" }, { view.name._text, view.percent._text })
    assert.is_nil(view.power)
    assert.is_nil(view.label)
    assert.is_false(view.leader:IsShown())
    assert.is_nil(real(ns)[2].auras)
    assert.are.equal(0, #real(ns)[2].buffs)
  end)

  it("go from green to red with the health, in combat too", function()
    local ns = load()
    local view = real(ns)[2].view
    H.combat = true
    local red, green
    for _, life in ipairs({ 1000, 750, 500, 250, 50 }) do
      H.life.party1 = life
      ns.Frames.UpdateUnits()
      local r, g = unpack(view.life._barColour)
      if red then assert.is_true(r / g > red / green) end
      red, green = r, g
    end
    assert.is_true(red > 0.7 and green < 0.12)
    H.offline = { party1 = true }
    ns.Frames.UpdateUnits()
    assert.are.same({ 0.5, 0.5, 0.5 }, view.life._barColour)
  end)

  it("stay green on a client without colour curves", function()
    local ns = load()
    _G.UnitHealthPercent = function() error("no curve") end
    ns.Frames.UpdateUnits()
    assert.are.equal(0.36, real(ns)[2].view.life._barColour[1])
  end)

  it("cast like the other frames, with a dispel button inside the bar", function()
    local ns = load()
    local overlay = real(ns)[2]
    assert.are.same({ "spell", "Holy Light" }, { H.click(overlay.bars, 1) })
    assert.are.same({ "spell", "Purify" }, { H.click(overlay.dispel.button, 1) })
    local at, life = last(overlay.dispel.button), overlay.view.life
    local scale, radius = overlay.dispel.button._scale, overlay.dispel.size * overlay.dispel.scale * 0.41
    local x, y, corner = at[4] * scale, at[5] * scale, last(life)
    assert.is_true(x + radius <= corner[4] + life._w and y - radius >= corner[5] - life._h)
    assert.is_true(y + radius <= last(overlay.view.name)[5] - 6) -- under the name, a line 12 high
    assert.is_true(overlay.dispel.button:GetFrameLevel() > overlay.bars:GetFrameLevel())
    H.far = { party1 = true }
    overlay.bars._hooks.OnEnter(overlay.bars)
    assert.is_true(overlay.bars.guards[1]:IsShown())
  end)

  it("move with Shift + left click, which casts nothing, and stay there", function()
    local ns = load()
    local list, host = real(ns)
    for _, button in ipairs({ list[1].bars, list[2].bars, list[2].dispel.button }) do
      assert.are.equal("", button._attributes["shift-type1"])
      mouse(button, "OnMouseDown") -- without Shift
      assert.is_falsy(host._moving)
      H.shift = true
      mouse(button, "OnMouseDown")
      assert.is_true(host._moving)
      host:SetPoint("BOTTOMLEFT", nil, "BOTTOMLEFT", 300, 200)
      host._points = { host._points[#host._points] }
      mouse(button, "OnMouseUp")
      assert.is_false(host._moving)
      H.shift = false
    end
    assert.are.same({ "BOTTOMLEFT", "BOTTOMLEFT", 300, 200 }, ns.db.mini.at)
    ns.Frames.Update()
    assert.are.same({ "BOTTOMLEFT", _G.UIParent, "BOTTOMLEFT", 300, 200 }, last(host))
  end)

  it("do not move in combat, and are dropped when a fight starts", function()
    local ns = load()
    local list, host = real(ns)
    H.shift = true
    mouse(list[1].bars, "OnMouseDown")
    H.fire("PLAYER_REGEN_DISABLED")
    assert.is_false(host._moving)
    H.combat = true
    mouse(list[1].bars, "OnMouseDown")
    assert.is_false(host._moving)
  end)

  it("have the sample party's members too, to place them while alone", function()
    local ns = load({ db = { preview = true, mini = { on = true, solo = false } } })
    local _, host = real(ns)
    assert.are.equal("[group:raid] hide; [group][nocombat] show; hide", host._drivers.visibility)
    local names, handle, samples = {}, nil, nil
    for _, f in ipairs(H.frames) do
      if f._parent == host and f._drivers and f._drivers.visibility == "[group][combat] hide; show" then samples = f end
    end
    for _, f in ipairs(H.frames) do
      if f._parent == samples and f._attributes["*type1"] then
        assert.is_false(f._mouse)
        names[#names + 1] = f
      elseif f._parent == samples and f._hooks.OnMouseDown then
        handle = f
      end
    end
    assert.are.equal(4, #names)
    H.shift = true
    mouse(handle, "OnMouseDown")
    assert.is_true(host._moving)
    assert.are.same({}, H.printed)
  end)

  it("go away with the option", function()
    local ns = load({ db = { preview = true, mini = { on = true } } })
    local _, host = real(ns)
    ns.db.mini.on = false
    ns.Frames.Update()
    assert.are.equal("hide", host._drivers.visibility)
    assert.are.equal(0, #real(ns))
  end)

  it("work with every kind of frames and every class", function()
    for _, mode in ipairs({ "original", "bars", "tiles" }) do
      for _, class in ipairs({ "PRIEST", "ROGUE", "WARLOCK" }) do
        local ns = load({ class = class, db = { preview = true, party = { mode = mode } } })
        assert.are.equal(5, #real(ns))
        assert.are.same({}, H.printed)
      end
    end
  end)
end)
