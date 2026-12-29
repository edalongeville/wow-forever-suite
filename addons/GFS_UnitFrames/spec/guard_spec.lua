-- Tests for GFS UnitFrames: the clicks held back.
local H = dofile("spec/helpers.lua")

describe("a unit out of reach", function()
  local BOOK = { { 635, "Holy Light", "Rank 1", true }, { 19740, "Blessing of Might", "Rank 1", true },
    { 1152, "Purify", "", true }, { 1328548, "Oath of Light", "", true } }
  local function load(opts)
    opts = opts or {}
    opts.book = opts.book or BOOK
    opts.units = { party1 = { "Laure", "PRIEST" } }
    opts.db = opts.db or { spells = { left = { id = 635 } },
      buffs = { blessing = { players = { Laure = "might" }, classes = {} } } }
    return H.load(opts)
  end
  local function hover(button) button._hooks.OnEnter(button) end
  local function stopped(button, n)
    local guard = button.guards and button.guards[n]
    return guard ~= nil and guard:IsShown()
  end

  local function slotOf(ns) return ns.Frames.overlays[H.party[1]].buffs[1].button end

  it("stops every spell, heals and dispels too, in combat too, for every kind of frames", function()
    for _, mode in ipairs({ "original", "bars", "tiles" }) do
      local spells = { left = { id = 635 }, right = { id = 635 }, middle = { id = 635, rank = true } }
      local ns = load({ db = { spells = spells,
        buffs = { blessing = { players = { Laure = "might" }, classes = {} } }, party = { mode = mode } } })
      local party, focus = ns.Frames.overlays[H.party[1]], ns.Frames.focus
      local clicks = { { party.bars, 1 }, { party.bars, 2 }, { party.bars, 3 }, { party.dispel.button, 1 },
        { party.buffs[1].button, 1 }, { focus.bars, 1 }, { focus.focus.button, 1 } }
      for _, c in ipairs(clicks) do
        hover(c[1])
        assert.is_false(stopped(c[1], c[2]))
      end
      H.combat = true
      H.far = { party1 = true, focus = true }
      for _, c in ipairs(clicks) do
        hover(c[1])
        assert.is_true(stopped(c[1], c[2]))
        assert.is_true(c[1].guards[c[2]]:GetFrameLevel() > c[1]:GetFrameLevel())
      end
      assert.is_false(stopped(party.dispel.button, 2)) -- the menu
      party.bars.guards[1]:GetScript("OnMouseUp")(party.bars.guards[1])
      assert.are.same({ "Out of range." }, H.errors)
    end
  end)

  it("goes by the range of each spell, and lets through what the game does not tell", function()
    local ns = load()
    local party = ns.Frames.overlays[H.party[1]]
    H.noRange["Holy Light:party1"] = true
    hover(party.bars)
    hover(party.dispel.button)
    assert.are.same({ true, false }, { stopped(party.bars, 1), stopped(party.dispel.button, 1) })
    _G.C_Spell.IsSpellInRange = function() return nil end
    hover(party.bars)
    assert.is_false(stopped(party.bars, 1))
  end)

  it("never is the player, even as the focus", function()
    local ns = load()
    H.same.focus = true
    H.noRange["Holy Light:focus"], H.noRange["Holy Light:player"] = true, true
    for _, b in ipairs({ ns.Frames.focus.bars, ns.Frames.overlays[_G.PlayerFrame].bars }) do
      hover(b)
      assert.is_false(stopped(b, 1))
    end
  end)

  it("does not stop a pet's dispel, cast from the pet", function()
    local ns = H.load({ class = "WARLOCK", pet = { [19505] = true }, book = {} })
    local b = ns.Frames.overlays[H.party[1]].dispel.button
    H.far = { party1 = true }
    hover(b)
    assert.is_false(stopped(b, 1))
    H.offline = { party1 = true }
    hover(b)
    assert.is_true(stopped(b, 1))
  end)

  it("stops every spell for someone offline, whom the game would replace by the player", function()
    local ns = load({ db = { spells = { left = { id = 635 } },
      buffs = { blessing = { players = { Laure = "might" }, classes = {} } } } })
    local party, other = ns.Frames.overlays[H.party[1]], ns.Frames.overlays[H.party[2]]
    H.combat = true
    H.offline = { party1 = true }
    H.fire("UNIT_CONNECTION", "party1", false)
    for _, b in ipairs({ party.bars, party.dispel.button, party.buffs[1].button }) do
      assert.is_true(stopped(b, 1))
    end
    assert.is_false(stopped(party.bars, 2)) -- the menu
    assert.is_false(stopped(other.bars, 1))
    party.bars.guards[1]:GetScript("OnMouseUp")(party.bars.guards[1])
    assert.are.same({ "Offline" }, H.errors)
    H.offline = {}
    H.fire("UNIT_CONNECTION", "party1", true)
    assert.is_false(stopped(party.bars, 1))
    _G.UnitIsConnected = function() return nil end -- unknown: nothing is held back
    hover(party.bars)
    assert.is_false(stopped(party.bars, 1))
  end)

  it("lets the other mouse buttons through: menu, choice of a buff", function()
    local b = slotOf(load())
    assert.are.same({ RightButton = true, MiddleButton = true, Button4 = true, Button5 = true }, b.guards[1]._through)
    assert.is_nil(b.guards[2])
  end)

  it("lets go of a unit that came back, the mouse never seen over the button", function()
    local ns = load()
    local b = slotOf(ns)
    H.noRange["Blessing of Might:party1"] = true
    ns.Frames.Update()
    assert.is_true(stopped(b, 1))
    H.noRange = {}
    for _, f in ipairs(H.frames) do
      if f._parent == b and f._scripts.OnUpdate then f._scripts.OnUpdate(f, 0.3) end
    end
    assert.is_false(stopped(b, 1))
  end)

  it("is explained by /gfsunitframes range", function()
    load()
    H.noRange["Blessing of Might:party1"] = true
    H.slash("range")
    local text = table.concat(H.printed, "\n")
    assert.truthy(text:find("party1, click 1, Blessing of Might: stopped false, seen true, in range false", 1, true))
  end)

  it("does not stop a buff cast on oneself", function()
    local ns = load({ class = "WARRIOR", book = { { 6673, "Battle Shout", "Rank 1", true, false, 0 } }, db = {} })
    assert.is_nil(slotOf(ns).guards)
  end)
end)
