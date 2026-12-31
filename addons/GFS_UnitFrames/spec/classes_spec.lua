-- Tests for GFS UnitFrames: the classes' data.
local H = dofile("spec/helpers.lua")

describe("the classes' data", function()
  local CLASSES = { "DRUID", "HUNTER", "MAGE", "PALADIN", "PRIEST", "ROGUE", "SHAMAN", "WARLOCK", "WARRIOR" }

  it("covers the nine classes of Forever, each loading with all its spells", function()
    for _, class in ipairs(CLASSES) do
      local data = H.load().Classes[class]
      assert.is_table(data, class)
      local book, pet = {}, {}
      for _, slot in ipairs(data.buffs or {}) do
        for _, buff in ipairs(slot.buffs) do book[#book + 1] = { buff.ids[1], buff.key, "", true } end
      end
      for _, dispel in pairs(data.dispels or {}) do
        if dispel.pet then
          pet[dispel.spells[1]] = true
        else
          book[#book + 1] = { dispel.spells[1], "dispel" .. dispel.spells[1], "", true }
        end
      end
      local ns = H.load({ class = class, book = book, pet = pet })
      for _, frame in ipairs({ _G.PlayerFrame, unpack(H.party) }) do
        local overlay = ns.Frames.overlays[frame]
        assert.are.equal(data.dispels ~= nil, overlay.dispel.button:IsShown(), class)
        assert.is_nil(overlay.dispel.error)
        local places = 0
        for _, slot in ipairs(data.buffs or {}) do
          if frame == _G.PlayerFrame or not slot.own then places = places + 1 end
        end
        assert.are.equal(places, #overlay.buffs, class)
        for _, round in ipairs(overlay.buffs) do
          assert.is_true(round.button:IsShown(), class)
          assert.is_nil(round.error)
        end
      end
      assert.are.same({}, ns.Spells.Helpful()) -- all of them have their own button
    end
  end)

  it("is consistent: unique spells, wanted buffs that exist, types where they are needed", function()
    local ns = H.load()
    for class, data in pairs(ns.Classes) do
      local seen, keys = {}, {}
      assert.is_true(#(data.buffs or {}) <= 3, class)
      for _, slot in ipairs(data.buffs or {}) do
        assert.is_nil(keys[slot.key], class)
        keys[slot.key] = true
        local wanted = slot.wanted == nil
        for _, buff in ipairs(slot.buffs) do
          wanted = wanted or buff.key == slot.wanted
          for _, ids in ipairs({ buff.ids, buff.group or {} }) do
            for _, id in ipairs(ids) do
              assert.is_nil(seen[id], class .. " " .. id)
              seen[id] = true
            end
          end
        end
        assert.is_true(wanted, class .. " " .. slot.key)
      end
      for side, dispel in pairs(data.dispels or {}) do
        assert.is_true(dispel.types ~= nil or side == "left" and not dispel.pet, class)
      end
    end
  end)
end)
