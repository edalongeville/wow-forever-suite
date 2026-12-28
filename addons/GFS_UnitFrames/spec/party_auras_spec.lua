-- Tests for GFS UnitFrames: the buffs under the party's frames.
local H = dofile("spec/helpers.lua")
local last = H.last

describe("the party members' buffs", function()
  local BOOK = { { 19740, "Blessing of Might", "Rank 1", true } }
  local function row(ns, i) return ns.Frames.overlays[H.party[i or 1]].auras end
  local function look(r) r.zone._scripts.OnUpdate(r.zone, 0.2) end

  it("are drawn by the game under each frame: the player's, then the others' on hover", function()
    local ns = H.load({ book = {} })
    for i = 1, 4 do
      local r = row(ns, i)
      local mine, others = r.container._groups.buffs, r.others.container._groups.buffs
      assert.are.same({ "party" .. i, "party" .. i }, { r.container._unit, r.others.container._unit })
      -- the player's own, not any player's
      assert.are.same({ "HELPFUL|PLAYER", "HELPFUL|!PLAYER" }, { mine.filter, others.filter })
      assert.is_nil(mine.filters.isFromPlayerOrPlayerPet)
      assert.are.same({ true, false, false }, { r.container:IsShown(), r.others.container:IsShown(), r.line:IsShown() })
      assert.is_true(mine.button._w > others.button._w)
      assert.is_truthy(mine.button._icon and mine.button._cooldown and mine.button._count and mine.button._time)
      assert.is_nil(others.button._time)
      assert.are.equal(1, #mine.button._textures) -- the icon alone, no border
      assert.are.equal(1, #others.button._textures)
      -- both follow the player's buffs, however many
      for _, f in ipairs({ r.line, r.others.container }) do
        assert.are.same({ "TOPLEFT", "TOPRIGHT" }, { last(f)[1], last(f)[3] })
        assert.are.equal(r.container, last(f)[2])
      end
      assert.is_true(last(r.line)[4] + r.line._w < last(r.others.container)[4])
    end
    assert.is_nil(ns.Frames.overlays[_G.PlayerFrame].auras)
  end)

  it("show the others' while the mouse is over the bars, then over the row, in combat too", function()
    local ns = H.load()
    local r, bars = row(ns), ns.Frames.overlays[H.party[1]].bars
    local function open(over, n)
      H.over = over
      look(r)
      local x = row(ns, n or 1)
      assert.are.equal(x.others.container:IsShown(), x.line:IsShown())
      return x.others.container:IsShown()
    end
    H.combat = true
    assert.is_false(open(r.zone)) -- the row alone does not open them
    assert.is_true(open(bars))
    assert.is_false(open(bars, 2))
    assert.is_true(open(r.zone))
    assert.is_false(open(H.party[1])) -- the portrait
  end)

  it("come after the slots, and leave out what these show", function()
    local ns = H.load({ book = BOOK, units = { party1 = { "Laure", "PRIEST" } },
      db = { buffs = { blessing = { players = { Laure = "might" }, classes = {} } } } })
    local r, slot = row(ns), ns.Frames.overlays[H.party[1]].buffs[1]
    for _, container in ipairs({ r.container, r.others.container }) do
      local without = container._groups.buffs.filters.excludeSpellIDs
      assert.is_true(without[19740] and without[25916])
      assert.is_nil(without[19742]) -- another paladin's
    end
    assert.is_nil(next(row(ns, 2).container._groups.buffs.filters.excludeSpellIDs)) -- nothing chosen
    local at = last(slot.button)
    assert.is_true(at[4] - slot.size / 2 >= 48 and at[4] + slot.size / 2 <= last(r.container)[4])
    assert.is_truthy(slot.container._slots.buff.frame._time)
  end)

  it("come after the debuffs, edged in red", function()
    local r = row(H.load())
    local group = r.container._groups.debuffs
    assert.are.equal("HARMFUL", group.filter)
    assert.are.equal(3, group.options.maxFrameCount)
    assert.is_true(group.options.layout.layoutIndex < r.container._groups.buffs.options.layout.layoutIndex)
    assert.are.equal(2, #group.button._textures) -- the icon and its red edge
  end)
end)
