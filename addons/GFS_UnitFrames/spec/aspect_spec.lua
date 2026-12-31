-- Tests for GFS UnitFrames: the hunter's aspect.
local H = dofile("spec/helpers.lua")
local click, blinking = H.click, H.blinking

describe("the hunter's aspect", function()
  local MONKEY = { 13163, "Aspect of the Monkey", "", true, false, 0 }
  local HAWK = { 13165, "Aspect of the Hawk", "Rank 1", true, false, 0 }
  local AURA = { 1299346, "Trueshot Aura", "Rank 1", true, false, 0 }
  local UNITS = { party1 = { "Laure", "PRIEST" }, party2 = { "Brom", "HUNTER" } }
  local ns
  local function load(book, db) ns = H.load({ class = "HUNTER", book = book, units = UNITS, db = db }) end
  local function mine() return ns.Frames.overlays[_G.PlayerFrame].buffs end
  local function pick(round, name)
    round.button:GetScript("PostClick")(round.button, "RightButton")
    H.context[name].pick()
  end

  it("is the hawk without a choice, or the first one known before it", function()
    load({ MONKEY })
    assert.are.same({ "spell", "Aspect of the Monkey" }, { click(mine()[1].button, 1) })
    load({ MONKEY, HAWK })
    assert.are.same({ "spell", "Aspect of the Hawk" }, { click(mine()[1].button, 1) })
    assert.are.equal("player", mine()[1].button._attributes["*unit1"])
    assert.are.equal("icon13165", blinking(mine()[1]))
  end)

  it("is there with any aspect of the player's own", function()
    load({ MONKEY, HAWK })
    local light = mine()[1].container._slots.buff
    assert.are.equal("HELPFUL|PLAYER", light.filter)
    for _, id in ipairs({ 13163, 25296, 1299447, 5118, 13159, 20190 }) do
      assert.is_true(light.filters.includeSpellIDs[id])
    end
    assert.is_nil(light.filters.includeSpellIDs[1299346])
  end)

  it("can be chosen, or turned off", function()
    load({ MONKEY, HAWK })
    pick(mine()[1], "Aspect of the Monkey")
    assert.are.equal("monkey", mine()[1].buff.key)
    pick(mine()[1], "None")
    assert.is_nil(mine()[1].buff)
    assert.is_nil(blinking(mine()[1]))
  end)

  it("is hidden until the character knows one", function()
    load({})
    assert.is_false(mine()[1].button:IsShown())
  end)

  it("is on the player's frames only, before Trueshot Aura", function()
    for _, mode in ipairs({ "original", "bars", "tiles" }) do
      load({ MONKEY, HAWK, AURA }, { party = { mode = mode }, preview = true })
      local owns = 0
      for frame, overlay in pairs(ns.Frames.overlays) do
        if ns.UnitOf(frame) == "player" and #overlay.buffs > 0 then
          owns = owns + 1
          assert.are.equal("aspect", overlay.buffs[1].slot.key)
          assert.are.equal("trueshot", overlay.buffs[2].slot.key)
          assert.is_true(overlay.buffs[2].button:IsShown())
        end
      end
      assert.are.equal(mode == "original" and 1 or 3, owns)
      local party = ns.Frames.overlays[H.party[2]].buffs -- even on another hunter
      assert.are.equal(1, #party)
      assert.are.equal("trueshot", party[1].slot.key)
      assert.are.same({}, H.printed)
    end
  end)
end)
