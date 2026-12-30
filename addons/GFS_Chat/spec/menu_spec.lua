local H = dofile("spec/helpers.lua")

describe("the game's menu", function()
  local function click(over)
    _G.GFS_ChatGameMenuButton._over = over == "?"
    if over == "?" then _G.GFS_ChatGameMenuButton._scripts.OnClick() end
    H.fire("GLOBAL_MOUSE_UP")
    H.runTimers()
  end
  local function shown()
    local alpha = _G.MicroMenu._alpha or 1
    for _, button in ipairs(H.micro) do assert.are.equal(alpha == 1, button._mouse ~= false) end
    return alpha == 1
  end

  it("is put away until the button is clicked, then until the next click", function()
    H.load()
    assert.is_false(shown())
    assert.is_true(_G.MicroMenu:IsShown()) -- see-through, not hidden: see GameMenu.lua
    click("?")
    assert.is_true(shown())
    click("menu")
    assert.is_false(shown())
    click("elsewhere")
    assert.is_false(shown())
    click("?")
    click("?")
    assert.is_false(shown())
  end)

  local function place() return (select(2, _G.MicroMenu:GetPoint(1))) end

  it("comes above the chat's tabs, and goes back to its place", function()
    H.load()
    _G.GENERAL_CHAT_DOCK = _G.CreateFrame("Frame")
    _G.GENERAL_CHAT_DOCK._top = 300
    click("?")
    assert.are.equal(_G.GENERAL_CHAT_DOCK, place())
    _G.MicroMenu:AnchorToMenuContainer() -- the game lays its row out again meanwhile
    assert.are.equal(_G.GENERAL_CHAT_DOCK, place())
    click("menu")
    assert.are.equal(_G.MicroMenuContainer, place())
    _G.GENERAL_CHAT_DOCK._top = 740 -- no room above
    click("?")
    assert.are.equal(_G.MicroMenuContainer, place())
    assert.is_true(shown())
  end)

  it("is not moved when the game has taken it meanwhile", function()
    H.load()
    _G.GENERAL_CHAT_DOCK = _G.CreateFrame("Frame")
    click("?")
    _G.MicroMenu:SetParent(_G.ChatFrame1) -- a vehicle's bar
    _G.MicroMenu:ClearAllPoints()
    _G.MicroMenu:SetPoint("BOTTOMLEFT", _G.ChatFrame1, "BOTTOMLEFT", 0, 0)
    click("elsewhere")
    assert.are.equal(_G.ChatFrame1, place())
  end)

  it("gives its notification point to the button", function()
    H.load()
    local dot = _G.GFS_ChatGameMenuButton.dot
    assert.is_false(dot:IsShown())
    H.micro[1]:SetHasNotification(true)
    H.micro[2]:SetHasNotification(true)
    H.micro[1]:SetHasNotification(false)
    assert.is_true(dot:IsShown())
    H.micro[2]:SetHasNotification(false)
    assert.is_false(dot:IsShown())
  end)

  it("is there in the game's edit mode, and where the game moves it for a while", function()
    H.load()
    H.callbacks["EditMode.Enter"]()
    assert.is_true(shown())
    H.callbacks["EditMode.Exit"]()
    assert.is_false(shown())
    _G.MicroMenu:SetParent(_G.ChatFrame1) -- a vehicle's bar
    assert.is_true(shown())
    _G.MicroMenu:SetParent(_G.MicroMenuContainer)
    assert.is_false(shown())
  end)

  it("is left alone when turned off", function()
    local ns = H.load({ db = { gameMenu = false } })
    assert.is_nil(_G.MicroMenu._alpha)
    assert.is_false(_G.GFS_ChatGameMenuButton:IsShown())
    ns.db.gameMenu = true
    ns.Buttons.Arrange()
    ns.GameMenu.Refresh()
    assert.is_false(shown())
    assert.is_true(_G.GFS_ChatGameMenuButton:IsShown())
    ns.db.gameMenu = false
    ns.GameMenu.Refresh()
    assert.is_true(shown())
  end)
end)
