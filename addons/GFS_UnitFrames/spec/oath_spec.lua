-- Tests for GFS UnitFrames: Oath of Light on the party's tank, without an ally as focus.
local H = dofile("spec/helpers.lua")
local OATH, MIGHT = { 1328548, "Oath of Light", "", true }, { 19740, "Might", "", true }
local TANK, DAMAGE = 0, 2

local function load(mode, opts)
  opts = opts or {}
  opts.book = opts.book or { OATH, MIGHT, { 1152, "Purify", "", true } }
  opts.db = { party = { mode = mode or "bars", buffs = "right" }, preview = opts.preview }
  return H.load(opts)
end
local function of(ns, i) return ns.Frames.overlays[H.party[i]] end
local function roles(...)
  H.roles = {}
  for i, role in ipairs({ ... }) do H.roles["party" .. i] = role end
  H.fire("PLAYER_ROLES_ASSIGNED")
end
-- The members with the button.
local function shown(ns)
  local list = {}
  for i = 1, 4 do
    if of(ns, i).focus.button:IsShown() then list[#list + 1] = i end
  end
  return list
end

describe("the oath on the tank", function()
  for _, mode in ipairs({ "original", "bars", "tiles" }) do
    it("is on their frame, after the blessing, and moves with the role: " .. mode, function()
      local ns = load(mode)
      assert.are.same({}, shown(ns)) -- nobody has the role
      roles(DAMAGE, TANK, DAMAGE, TANK)
      assert.are.same({ 2 }, shown(ns)) -- one only
      local overlay = of(ns, 2)
      local oath, slot = overlay.focus, overlay.buffs[1]
      assert.are.same({ "spell", "Oath of Light" }, { H.click(oath.button, 1) })
      assert.are.equal("party2", ns.UnitOf(oath.button))
      assert.are.equal("party2", oath.container._unit)
      assert.are.equal("HELPFUL|PLAYER", oath.container._slots.focus.filter)
      assert.are.equal("icon1328548", H.blinking(oath))
      local a, b = H.last(slot.button), H.last(oath.button)
      assert.are.equal(a[5], b[5])
      assert.is_true((b[4] - a[4]) * oath.scale >= oath.size * oath.scale * ns.Layout.RING) -- side by side
      -- the buffs make room for it, on that frame only
      assert.is_true(H.last(overlay.auras.main.container)[4] > H.last(of(ns, 1).auras.main.container)[4])
      roles(TANK)
      assert.are.same({ 1 }, shown(ns))
      roles()
      assert.are.same({}, shown(ns))
    end)
  end

  it("hides while the focus is an ally, which the game does, in combat too", function()
    local ns = load()
    roles(TANK)
    local holder = of(ns, 1).focus.button:GetParent()
    assert.are.equal("[@focus,help] hide; show", holder._drivers.visibility)
    assert.are.equal("[@focus,help] show; hide", ns.Frames.focus.frame._drivers.visibility)
    for _, part in ipairs({ "back", "container" }) do assert.are.equal(holder, of(ns, 1).focus[part]._parent) end
  end)

  it("waits for the end of a fight to move", function()
    local ns = load()
    roles(TANK)
    H.combat = true
    roles(DAMAGE, TANK)
    assert.are.same({ 1 }, shown(ns))
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    assert.are.same({ 2 }, shown(ns))
  end)

  it("keeps the last role known when the game hides it", function()
    local ns = load()
    roles(TANK, DAMAGE)
    _G.issecretvalue = function(v) return v == "secret" end
    roles("secret", "secret")
    _G.issecretvalue = nil
    assert.are.same({ 1 }, shown(ns))
  end)

  it("holds back a cast out of range, and blinks for nobody offline", function()
    local ns = load()
    roles(TANK)
    local oath = of(ns, 1).focus
    H.noRange["Oath of Light:party1"] = true
    ns.Guard.Check()
    assert.is_true(oath.button.guards[1]:IsShown())
    H.offline.party1 = true
    H.fire("UNIT_CONNECTION", "party1")
    assert.is_nil(H.blinking(oath))
  end)

  it("leaves the player's own oath, and only theirs, out of the tank's row of buffs", function()
    local ns = load()
    roles(TANK)
    local function without(i, row)
      return of(ns, i).auras[row].container._groups.buffs.filters.excludeSpellIDs[1328548]
    end
    assert.are.same({ true }, { without(1, "main"), without(1, "others") })
    assert.is_nil(without(2, "main"))
  end)

  it("is for a character who knows it: no button, no empty place", function()
    local ns = load("bars", { book = { MIGHT } })
    roles(TANK)
    assert.are.same({}, shown(ns))
    assert.are.equal(H.last(of(ns, 2).auras.main.container)[4], H.last(of(ns, 1).auras.main.container)[4])
    ns = load("bars", { class = "PRIEST", book = {} })
    roles(TANK)
    assert.is_nil(of(ns, 1).focus)
  end)

  it("shows on the sample party's tank, whom nobody can click", function()
    load("bars", { preview = true })
    local found = 0
    for _, f in ipairs(H.frames) do
      if f._mouse == false and f._parent and f._parent._kind == "Frame"
        and f._parent._attributes["useparent-unit"] then
        found = found + 1
        assert.is_true(f:IsShown())
        assert.is_nil(f._parent._drivers) -- there whatever the focus
      end
    end
    assert.are.equal(1, found)
  end)
end)
