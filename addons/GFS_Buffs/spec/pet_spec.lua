-- A hunter's pet: call, revive, feed.
local H = dofile("spec/helpers.lua")

local BOOK = { 883, 982, 2641, 6991 }
local FEED = "/cast Feed Pet\n/use item:"

local function hunter(char)
  return H.load({ class = "HUNTER", book = BOOK, char = char })
end
local function bear(fields) return H.unit("pet", fields or { level = 10, player = false }) end

describe("the pet", function()
  it("is called from the first login, but not after being sent away", function()
    hunter()
    H.login()
    assert.are.equal("/cast Call Pet", H.click())
    bear()
    H.wait(1)
    H.units.pet = nil
    H.wait(1)
    assert.are.equal("/cast Call Pet", H.click())
    bear()
    H.wait(1)
    H.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "x", 2641)
    H.wait(1) -- still there for a moment
    H.units.pet = nil
    H.wait(1)
    assert.is_nil(H.click())
  end)

  it("is called again once it came back", function()
    hunter({ pet = { seen = true, away = true } })
    bear()
    H.login()
    H.units.pet = nil
    H.wait(1)
    assert.are.equal("/cast Call Pet", H.click())
  end)

  it("is revived, also when its body is gone and after a reload", function()
    hunter()
    bear({ level = 10, dead = true, player = false })
    H.login()
    assert.are.equal("/cast Revive Pet", H.click())
    H.units.pet = nil
    H.wait(1)
    assert.are.equal("/cast Revive Pet", H.click())
    hunter({ pet = { seen = true, dead = true } })
    H.login()
    assert.are.equal("/cast Revive Pet", H.click())
  end)

  it("waits after a ride, for the game brings it back", function()
    hunter({ pet = { seen = true } })
    H.login()
    H.fire("PLAYER_MOUNT_DISPLAY_CHANGED")
    H.wait(3)
    assert.is_nil(H.click())
    H.wait(2)
    assert.are.equal("/cast Call Pet", H.click())
  end)

  it("believes the game's error after a click", function()
    _G.PETTAME_DEAD, _G.ERR_NO_PET = "Your pet is dead.", "You do not have a pet."
    hunter({ pet = { seen = true } })
    H.login()
    H.fire("UI_ERROR_MESSAGE", 1, "Your pet is dead.") -- not after a click of ours
    H.wait(1)
    assert.are.equal("/cast Call Pet", H.click())
    H.button()._scripts.PostClick(H.button(), "LeftButton")
    H.fire("UI_ERROR_MESSAGE", 1, "Your pet is dead.")
    H.wait(1)
    assert.are.equal("/cast Revive Pet", H.click())
    H.button()._scripts.PostClick(H.button(), "LeftButton")
    H.fire("UI_ERROR_MESSAGE", 1, "You do not have a pet.")
    H.wait(1)
    assert.is_nil(H.click())
  end)
end)

describe("feeding", function()
  local function hungry(items)
    hunter()
    bear()
    H.happiness = 2
    H.items, H.bags = items, {}
    for id in pairs(items) do H.bags[#H.bags + 1] = id end
    H.login()
  end

  it("gives the plainest food that suits the pet, never a quest item", function()
    hungry({
      [1] = { name = "Boar Meat", class = 7, level = 1, eaten = true },
      [2] = { name = "Jerky", class = 0, level = 5, eaten = true },
      [3] = { name = "Steak", class = 0, level = 25, eaten = true },
      [4] = { name = "Quest Meat", class = 12, level = 1, eaten = true },
      [5] = { name = "Bread", class = 0, level = 1, eaten = false },
    })
    assert.are.equal(FEED .. 2, H.click())
  end)

  it("stops once the pet is happy or eating, and without food", function()
    local food = { [2] = { name = "Jerky", class = 0, level = 5, eaten = true } }
    hungry(food)
    H.auras("pet", { H.aura(1539) })
    H.wait(1)
    assert.is_nil(H.click())
    H.auras("pet", {})
    H.happiness = 3
    H.wait(1)
    assert.is_nil(H.click())
    hungry({})
    assert.is_nil(H.click())
  end)

  it("does not insist on a food the game refused", function()
    _G.SPELL_FAILED_FOOD_LOWLEVEL = "Too low"
    hungry({ [2] = { name = "Jerky", class = 0, level = 5, eaten = true } })
    H.button()._scripts.PostClick(H.button(), "LeftButton")
    H.fire("UI_ERROR_MESSAGE", 1, "Too low")
    H.wait(1)
    assert.is_nil(H.click())
  end)
end)
