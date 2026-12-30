-- The list in the bank window: what it shows, how it follows the game's window, and what it never does.
local H = dofile("spec/helpers.lua")

local TRADE, CONSUMABLE, WEAPON = 7, 0, 2
local ITEMS = {
  [1] = { name = "Wool", classID = TRADE, subclassID = 5, subType = "Cloth", quality = 1 },
  [2] = { name = "Silk", classID = TRADE, subclassID = 5, subType = "Cloth", quality = 1 },
  [3] = { name = "Copper", classID = TRADE, subclassID = 7, subType = "Metal & Stone", quality = 1 },
  [4] = { name = "Tin", classID = TRADE, subclassID = 7, subType = "Metal & Stone", quality = 1 },
  [5] = { name = "Potion", classID = CONSUMABLE, quality = 1 },
  [6] = { name = "Sword", classID = WEAPON, quality = 2, equipLoc = "INVTYPE_WEAPON", refundable = true },
}

-- The bank's own slots (bag 6) and one bank bag (7), an account bank (12).
local function world(opts)
  local w = {
    items = ITEMS,
    character = { 6, 7 }, account = { 12 },
    bags = {
      [6] = { size = 4, items = { [1] = H.info(3), [2] = H.info(1), [4] = H.info(5) } },
      [7] = { size = 3, items = { [1] = H.info(4), [2] = H.info(2) } },
      [12] = { size = 2, items = { [1] = H.info(5) } },
    },
  }
  for k, v in pairs(opts or {}) do w[k] = v end
  return w
end

local FULL = {
  "Consumables (1): Potion", "Cloth (2): Silk Wool", "Metal & Stone (2): Copper Tin", "Empty slots (2): - -",
}

local function open(opts)
  local ns = H.load(world(opts))
  H.openBank()
  return ns
end

-- where the game's slots are: "shown", or "parked" under a hidden frame
local function gameSlots()
  local where
  for b in _G.BankPanel:EnumerateValidItems() do
    local here = b:GetParent() == _G.BankPanel and "shown" or "parked"
    if here == "parked" then assert.is_false(b:GetParent():IsShown()) end
    assert.is_true(where == nil or where == here)
    where = here
  end
  return where
end

describe("the list", function()
  it("replaces the game's slots with one list, sorted into categories", function()
    local ns = open()
    assert.are.same(FULL, H.list(ns))
    assert.are.equal("parked", gameSlots())
  end)

  it("speaks French on a French client", function()
    local ns = open({ locale = "frFR" })
    assert.truthy(H.list(ns)[1]:find("Consommables", 1, true))
  end)

  it("holds every page of the bank at once, and stays the same from page to page", function()
    local ns = open({ bags = { [6] = { size = 98 }, [7] = { size = 20, items = { [20] = H.info(5) } } } })
    local list = H.list(ns)
    assert.are.equal("Consumables (1): Potion", list[1])
    assert.truthy(list[2]:find("(117)", 1, true))
    _G.BankPanel:_refresh(0, 2)
    H.runTimers()
    assert.are.same(list, H.list(ns))
    assert.are.equal("parked", gameSlots())
  end)

  it("follows the game to the account bank and back", function()
    local ns = open()
    _G.BankPanel:_refresh(2)
    assert.are.same({ "Consumables (1): Potion", "Empty slots (1): -" }, H.list(ns))
    _G.BankPanel:_refresh(0)
    assert.are.same(FULL, H.list(ns))
  end)

  it("makes way for the game's message when no slot was bought yet", function()
    local ns = open()
    H.tabs[2] = {}
    _G.BankPanel:_refresh(2)
    assert.is_false(ns.UI:IsShown())
    assert.is_false(ns.UI.fold:IsShown())
    _G.BankPanel:_refresh(0)
    assert.is_true(ns.UI:IsShown())
  end)

  it("makes way for the game's message when the account bank is locked", function()
    local ns = open()
    _G.BankPanel:ShowLockPrompt()
    assert.is_false(ns.UI:IsShown())
  end)

  it("closes with the window", function()
    local ns = open()
    _G.BankPanel:Hide()
    assert.is_false(ns.UI:IsShown())
    H.openBank()
    assert.are.same(FULL, H.list(ns))
  end)

  it("gives the game's slots back when turned off, and takes them again when turned on", function()
    local ns = open()
    ns.SetEnabled(false)
    assert.is_false(ns.UI:IsShown())
    assert.are.equal("shown", gameSlots())
    _G.BankPanel:_refresh(0)
    assert.are.equal("shown", gameSlots())
    ns.SetEnabled(true)
    assert.are.same(FULL, H.list(ns))
    assert.are.equal("parked", gameSlots())
  end)

  it("shows a scroll bar only when the categories do not fit", function()
    local ns = open()
    assert.is_false(ns.UI.scrollBar:IsShown())
    ns = open({ bags = { [6] = { size = 98 }, [7] = { size = 98 } } })
    assert.is_true(ns.UI.scrollBar:IsShown())
  end)

  it("changes the slots' size with the setting", function()
    local ns = open()
    local before = ns.UI.Button(6, 1)._scale
    ns.SetSlotSize(60)
    assert.is_true(ns.UI.Button(6, 1)._scale > before)
  end)

  it("lights the slots of the bank bag under the mouse", function()
    local ns = open()
    _G.BankPanel:ToggleButtonGlowForItemsOfBankBag(7, true)
    assert.is_true(ns.UI.Button(7, 1).BagIndicator:IsShown())
    assert.is_false(ns.UI.Button(6, 1).BagIndicator:IsShown())
    _G.BankPanel:ToggleButtonGlowForItemsOfBankBag(7, false)
    assert.is_false(ns.UI.Button(7, 1).BagIndicator:IsShown())
  end)

  it("marks an item that starts a quest", function()
    local ns = open({ bags = { [6] = { size = 2, items = { [1] = H.info(5, { questID = 9 }), [2] = H.info(1) } } } })
    assert.is_true(ns.UI.Button(6, 1).IconQuestTexture:IsShown())
    assert.is_false(ns.UI.Button(6, 2).IconQuestTexture:IsShown())
  end)
end)

describe("the game's frames", function()
  -- a value written by an addon on them would taint the game's own actions
  it("get no field from the addon", function()
    local function keys(f) local t = {} for k in pairs(f) do t[k] = true end return t end
    local ns = H.load(world())
    H.openBank()
    ns.SetEnabled(false)
    local before = {}
    for b in _G.BankPanel:EnumerateValidItems() do before[b] = keys(b) end
    before[_G.BankPanel], before[_G.BankItemSearchBox] = keys(_G.BankPanel), keys(_G.BankItemSearchBox)
    ns.SetEnabled(true)
    _G.BankPanel:_refresh(2)
    _G.BankPanel:_refresh(0)
    H.search("wool")
    for f, k in pairs(before) do assert.are.same(k, keys(f)) end
  end)

  it("keep our buttons' bag out of the field the game reads", function()
    local ns = open()
    for _, b in pairs(ns.UI.Buttons()) do
      assert.is_nil(rawget(b, "bagID"))
      assert.are.equal(b.gfsBag, b:GetParent():GetID())
    end
  end)
end)

describe("search", function()
  it("shows the matching items only, in one group, then the categories again", function()
    local ns = open()
    H.search("o")
    local results = H.list(ns)
    assert.are.equal(1, #results)
    assert.truthy(results[1]:find("(3)", 1, true)) -- Copper, Potion, Wool
    H.search("wool")
    assert.are.same({ "Results (1): Wool" }, H.list(ns))
    H.search("")
    assert.are.same(FULL, H.list(ns))
  end)
end)

describe("collapsing", function()
  it("folds a category with a click on its title, and remembers it for the character", function()
    local ns = open()
    H.run(H.header(ns, "Cloth"), "OnClick")
    assert.are.equal("Cloth (2): ", H.list(ns)[2])
    assert.are.same({ ["materials:7:5"] = true }, _G.GFS_BankCharDB.collapsed)
    H.run(H.header(ns, "Cloth"), "OnClick")
    assert.are.same(FULL, H.list(ns))
    assert.are.same({}, _G.GFS_BankCharDB.collapsed)
  end)

  it("folds and unfolds everything with the button beside the search field", function()
    local ns = open()
    H.run(ns.UI.fold, "OnClick")
    for _, line in ipairs(H.list(ns)) do assert.truthy(line:find(": $")) end
    assert.are.equal(ns.L.EXPAND_ALL, _G.GameTooltip.text)
    H.run(ns.UI.fold, "OnClick")
    assert.are.same(FULL, H.list(ns))
  end)

  it("does not touch the saved categories when search results are folded", function()
    local ns = open()
    H.search("wool")
    H.run(ns.UI.fold, "OnClick")
    assert.are.same({ "Results (1): " }, H.list(ns))
    assert.are.same({}, _G.GFS_BankCharDB.collapsed)
  end)
end)

describe("moving items", function()
  local function withdraw(bag, slot)
    H.bags[bag].items[slot] = nil
    H.fire("BAG_UPDATE", bag)
    H.fire("BAG_UPDATE_DELAYED")
    H.runTimers()
  end

  it("keeps every item in its place while the mouse is over the list, then sorts again", function()
    local ns = open()
    ns.UI.scroll._mouseOver = true
    withdraw(6, 2) -- Wool
    assert.are.same({ FULL[1], "Cloth (2): Silk -", FULL[3], FULL[4] }, H.list(ns))
    assert.are.equal("Interface\\PaperDoll\\UI-Backpack-EmptySlot", ns.UI.Button(6, 2)._icon)
    H.run(ns.UI.scroll, "OnUpdate", 0.3)
    assert.are.equal("Cloth (2): Silk -", H.list(ns)[2])
    ns.UI.scroll._mouseOver = false
    H.run(ns.UI.scroll, "OnUpdate", 0.3)
    assert.truthy(H.list(ns)[4]:find("- - -", 1, true))
    assert.is_nil(ns.UI.scroll:GetScript("OnUpdate"))
  end)

  it("puts the held item in the first free slot with a click on an empty part", function()
    local ns = open()
    ns.UI.scroll._mouseOver = true
    H.cursor = 2
    H.fire("CURSOR_CHANGED")
    H.run(ns.UI.child, "OnMouseUp")
    assert.are.same({ { 6, 3 } }, H.pickedUp)
    H.fire("CURSOR_CHANGED")
    H.runTimers()
    assert.are.equal("Cloth (3): Silk Silk Wool", H.list(ns)[2]) -- sorted at once: the player moved it
  end)

  it("drops the held item with a click on a title, without folding it", function()
    local ns = open()
    H.cursor = 2
    H.run(H.header(ns, "Cloth"), "OnClick")
    assert.are.same({ { 6, 3 } }, H.pickedUp)
    assert.are.same({}, ns.collapsed)
  end)

  it("says so when the bank is full or in combat, and moves nothing", function()
    local ns = open({ bags = { [6] = { size = 1, items = { [1] = H.info(1) } } } })
    H.cursor = 2
    H.run(ns.UI.child, "OnMouseUp")
    H.combat = true
    H.run(ns.UI.child, "OnMouseUp")
    assert.are.same({ ns.L.NO_FREE_SLOT, ns.L.NOT_IN_COMBAT }, H.errors)
    assert.are.same({}, H.pickedUp)
  end)

  -- the game asks before an item that can still be refunded goes in the account bank
  it("asks the game's question before a refundable item goes in the account bank", function()
    local ns = open()
    H.cursor = 6
    H.fire("CURSOR_CHANGED")
    H.runTimers()
    assert.is_false(ns.UI.Button(6, 1).gfsShield:IsShown())
    _G.BankPanel:_refresh(2)
    local shield = ns.UI.Button(12, 2).gfsShield
    assert.is_true(shield:IsShown())
    H.run(shield, "OnClick")
    assert.are.equal("ACCOUNT_BANK_DEPOSIT_NO_REFUND_CONFIRM", H.popup.which)
    assert.are.same({ 12, 2 }, H.popup.data.targetItemLocation)
    H.popup = nil
    H.run(ns.UI.child, "OnMouseUp")
    assert.is_not_nil(H.popup)
    assert.are.same({}, H.pickedUp)
  end)
end)

describe("combat", function()
  it("leaves the game's list when the buttons do not exist yet, until the fight ends", function()
    local ns = H.load(world())
    H.combat = true
    H.openBank()
    assert.is_false(ns.UI:IsShown())
    assert.are.equal("shown", gameSlots())
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    assert.are.same(FULL, H.list(ns))
    assert.are.equal("parked", gameSlots())
    assert.is_falsy(H.madeInCombat)
  end)

  it("keeps our list when every button exists", function()
    local ns = open()
    _G.BankPanel:Hide()
    H.combat = true
    H.openBank()
    assert.are.same(FULL, H.list(ns))
  end)

  it("goes back to the game's list when a new bank bag adds slots during a fight", function()
    local ns = open()
    H.combat = true
    H.bags[7].size = 6
    H.fire("BAG_UPDATE_DELAYED")
    H.runTimers()
    assert.is_false(ns.UI:IsShown())
    assert.is_falsy(H.madeInCombat)
  end)
end)
