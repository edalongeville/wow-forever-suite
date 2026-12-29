-- Tests for GFS UnitFrames: the buffs under the party's frames.
local H = dofile("spec/helpers.lua")
local last = H.last

describe("the party members' buffs", function()
  local BOOK = { { 19740, "Blessing of Might", "Rank 1", true } }
  local function row(ns, i) return ns.Frames.overlays[H.party[i or 1]].auras end

  it("are drawn by the game: the player's own always, everyone else's on hover", function()
    local ns = H.load({ book = {} })
    for i = 1, 4 do
      local r = row(ns, i)
      local mine, others = r.main.container._groups.buffs, r.others.container._groups.buffs
      assert.are.same({ "party" .. i, "party" .. i }, { r.main.container._unit, r.others.container._unit })
      -- the player's own, not any player's
      assert.are.same({ "HELPFUL|PLAYER", "HELPFUL|!PLAYER" }, { mine.filter, others.filter })
      assert.is_nil(mine.filters.isFromPlayerOrPlayerPet)
      assert.are.same({ true, false }, { r.main.container:IsShown(), r.others.container:IsShown() })
      assert.is_true(mine.button._w > others.button._w)
      assert.is_truthy(mine.button._icon and mine.button._cooldown and mine.button._count and mine.button._time)
      assert.is_nil(others.button._time)
      -- after the player's buffs, however many
      local at = last(r.others.container)
      assert.are.same({ "TOPLEFT", r.main.container, "TOPRIGHT" }, { at[1], at[2], at[3] })
    end
    assert.is_nil(ns.Frames.overlays[_G.PlayerFrame].auras)
  end)

  it("show the others' while the mouse is over the bars, then over the row, in combat too", function()
    local ns = H.load()
    local r, bars = row(ns), ns.Frames.overlays[H.party[1]].bars
    local function open(over, n)
      H.over = over
      local x = row(ns, n or 1)
      r.zone._scripts.OnUpdate(r.zone, 0.2)
      return x.others.container:IsShown()
    end
    H.combat = true
    assert.is_false(open(r.zone)) -- the row alone does not open them
    assert.is_true(open(bars))
    assert.is_false(open(bars, 2))
    assert.is_true(open(r.zone))
    assert.is_true(r.main.container:IsShown())
    assert.is_false(open(H.party[1]))
  end)

  it("have a gold line between the two, which the game shows when there is a buff of someone else", function()
    local r = row(H.load({ book = BOOK, units = { party1 = { "Laure", "PRIEST" } },
      db = { buffs = { blessing = { players = { Laure = "might" }, classes = {} } } } }))
    local others = r.others.container
    local slot = others._slots.line
    assert.are.equal("HELPFUL|!PLAYER", slot.filter)
    assert.is_true(slot.filters.excludeSpellIDs[19740]) -- another paladin's blessing is in the slot
    assert.is_truthy(slot.frame._textures[1]._color)
    local x = last(slot.frame)[4] -- from the others' buffs, back towards the player's
    assert.is_true(x + slot.frame._w < 0 and last(others)[4] + x > 0)
    -- not on a button of the others: the game takes them in an order of its own
    assert.are.equal(1, #r.others.container._groups.buffs.button._textures)
  end)

  it("do without the line where the game refuses it", function()
    local ns = H.load()
    local frame = _G.CreateFrame("Frame")
    local create = _G.CreateFrame
    _G.CreateFrame = function(...)
      local f = create(...)
      if f._kind == "AuraContainer" then rawset(f, "AddAuraSlot", function() error("refused") end) end
      return f
    end
    local r = ns.PartyAuras.Create(frame, frame)
    _G.CreateFrame = create
    assert.is_truthy(r.main.container._groups.buffs and r.others.container._groups.buffs)
    assert.is_true(r.main.container:IsShown())
  end)

  it("come after the slots, and leave out what these show", function()
    local ns = H.load({ book = BOOK, units = { party1 = { "Laure", "PRIEST" } },
      db = { buffs = { blessing = { players = { Laure = "might" }, classes = {} } } } })
    local r, slot = row(ns), ns.Frames.overlays[H.party[1]].buffs[1]
    for _, container in ipairs({ r.main.container, r.others.container }) do
      local without = container._groups.buffs.filters.excludeSpellIDs
      assert.is_true(without[19740] and without[25916])
      assert.is_nil(without[19742]) -- another paladin's
    end
    assert.is_nil(next(row(ns, 2).main.container._groups.buffs.filters.excludeSpellIDs)) -- nothing chosen
    local at = last(slot.button)
    assert.is_true(at[4] - slot.size / 2 >= 48 and at[4] + slot.size / 2 <= last(r.main.container)[4])
    assert.is_truthy(slot.container._slots.buff.frame._time)
  end)

  it("are in two lines on the right of the bars, buffs then debuffs, as high as the frame", function()
    local ns = H.load()
    local r, view = row(ns), ns.Frames.overlays[H.party[1]].view
    local buffs, debuffs = r.main.container._groups.buffs.options, r.main.container._groups.debuffs.options
    assert.is_true(buffs.layout.layoutIndex < debuffs.layout.layoutIndex)
    assert.are.same({ false, true }, { buffs.layout.forceNewLine, debuffs.layout.forceNewLine })
    assert.are.equal(5, debuffs.maxFrameCount)
    local top, both = last(r.main.container)[5], 2 * buffs.layout.elementHeight + debuffs.layout.groupLineSpacing
    assert.is_true(math.abs(top - both / 2 - (last(view.life)[5] - (view.life._h + 2.97 + view.power._h) / 2)) < 0.1)
    assert.is_true(both <= view.frame._h + 1) -- clear of the next frame's
  end)

  it("come after the debuffs, edged in red, where they are in one line", function()
    local r = row(H.load({ db = { party = { mode = "bars", buffs = "below", portrait = false } } }))
    local group = r.main.container._groups.debuffs
    assert.are.equal("HARMFUL", group.filter)
    assert.are.equal(3, group.options.maxFrameCount)
    assert.is_true(group.options.layout.layoutIndex < r.main.container._groups.buffs.options.layout.layoutIndex)
    assert.are.equal(2, #group.button._textures) -- the icon and its red edge
  end)

  it("show all of them on the right of the tiles, on hover, at the same place for all", function()
    local ns = H.load({ db = { party = { mode = "tiles", buffs = "right", portrait = false } } })
    local x, y
    for i = 1, 4 do
      local overlay = ns.Frames.overlays[H.party[i]]
      local r, detail = overlay.auras, overlay.auras.detail.container
      assert.are.equal("party" .. i, detail._unit)
      assert.are.same({ "HELPFUL", "HARMFUL" }, { detail._groups.buffs.filter, detail._groups.debuffs.filter })
      assert.is_true(detail._groups.debuffs.options.layout.forceNewLine)
      assert.is_false(detail:IsShown())
      H.combat = true
      H.over = overlay.bars
      r.zone._scripts.OnUpdate(r.zone, 0.2)
      assert.are.same({ true, false, true },
        { detail:IsShown(), r.others.container:IsShown(), r.main.container:IsShown() })
      H.over = nil
      r.zone._scripts.OnUpdate(r.zone, 0.2)
      assert.is_false(detail:IsShown())
      H.combat = false
      local at, from = last(detail), last(overlay.view.frame)
      x, y = x or at[4] + from[4], y or at[5] + from[5]
      assert.is_true(math.abs(at[4] + from[4] - x) < 0.01 and math.abs(at[5] + from[5] - y) < 0.01)
      assert.is_true(from[4] + overlay.view.frame._w < x) -- clear of the tiles
    end
  end)

  it("open the right ones after a change of layout", function()
    local ns = H.load({ db = { party = { mode = "tiles", buffs = "right", portrait = false } } })
    ns.db.party.mode = "bars"
    ns.Frames.Update()
    local overlay = ns.Frames.overlays[H.party[1]]
    H.over = overlay.bars
    overlay.auras.zone._scripts.OnUpdate(overlay.auras.zone, 0.2)
    assert.are.same({ false, true },
      { overlay.auras.detail.container:IsShown(), overlay.auras.others.container:IsShown() })
  end)
end)
