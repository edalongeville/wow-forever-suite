-- The equipped bags tab, and the game's bar of bags it replaces.
local H = require("spec.helpers")

local function setup(opts)
  opts = opts or {}
  local ns = H.load({
    db = opts.db, charDB = { tab = "equipped" }, reagentBag = opts.reagentBag,
    bags = {
      [0] = { size = 4, items = {} },
      [1] = { size = 14, name = "Bag", items = { [1] = H.info(1) } },
      [3] = { size = 6, name = "Pouch", items = {} },
    },
  })
  _G.GameTooltip = H.newTooltip()
  H.fire("ADDON_LOADED", "GFS_Bags")
  H.fire("PLAYER_LOGIN")
  H.runTimers()
  _G.ToggleAllBags(); H.runTimers()
  return ns
end
local function button(bag) return _G["GFS_BagsEquipped" .. bag] end
local function click(bag) button(bag)._scripts.OnClick(button(bag), "LeftButton") end

describe("the equipped bags tab", function()
  it("shows one button per bag slot, with the free slots of each bag", function()
    local ns = setup()
    assert.equal("equipped", ns.UI:Tab())
    assert.equal("Equipped bags (2)", ns.UI.frame.tabs[5].tooltipTitle)
    local shown = {}
    for bag = 0, 5 do shown[bag] = button(bag) and { button(bag)._icon, button(bag).free:GetText() } end
    assert.same({ { "bag31", "13" }, { ns.TEX.EMPTY_BAG, "" }, { "bag33", "6" }, { ns.TEX.EMPTY_BAG, "" } }, shown)
    for _, b in pairs(ns.UI.Buttons()) do assert.is_false(b:IsShown()) end
    ns.UI:SetTab("bags")
    for bag = 1, 4 do assert.is_false(button(bag):IsShown()) end
  end)

  it("has the reagent bag's slot when the client has one", function()
    setup({ reagentBag = true })
    assert.is_true(button(5):IsShown())
  end)

  it("takes a bag off, and drops the held item in its slot, not in combat", function()
    setup()
    click(1)
    assert.same({ 31 }, H.picked)
    click(2) -- nothing there
    H.cursor = 50
    click(2)
    assert.same({ 32 }, H.dropped)
    H.combat, H.cursor = true, 50
    click(2)
    H.cursor = nil
    click(1)
    assert.same({ { 32 }, { 31 } }, { H.dropped, H.picked })
    assert.equal(2, #H.errors)
  end)

  it("follows a bag put on or taken off", function()
    local ns = setup()
    H.bags[1] = nil
    H.fire("BAG_CONTAINER_UPDATE")
    H.runTimers()
    assert.equal(ns.TEX.EMPTY_BAG, button(1)._icon)
    assert.equal("Equipped bags (1)", ns.UI.frame.tabs[5].tooltipTitle)
  end)
end)

describe("the game's bar of bags", function()
  local function away()
    local gone = _G.BagsBar._alpha == 0
    assert.equal(not gone, _G.CharacterBag0Slot._mouse ~= false)
    assert.is_true(_G.BagsBar:IsShown())
    return gone
  end

  it("is put away, except in the game's edit mode", function()
    local ns = setup()
    assert.is_true(away())
    H.callbacks["EditMode.Enter"]()
    assert.is_false(away())
    H.callbacks["EditMode.Exit"]()
    assert.is_true(away())
    ns.db.settings.hideBar = false
    ns.Equipped.UpdateBar()
    assert.is_false(away())
  end)

  it("is left alone when the option is off", function()
    setup({ db = { settings = { hideBar = false } } })
    assert.is_false(away())
  end)
end)
