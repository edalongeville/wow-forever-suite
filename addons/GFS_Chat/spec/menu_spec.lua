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

  it("is left alone when turned off, and the other buttons come down", function()
    local ns = H.load({ db = { gameMenu = false } })
    assert.is_nil(_G.MicroMenu._alpha)
    assert.is_false(_G.GFS_ChatGameMenuButton:IsShown())
    assert.are.equal(_G.ChatFrameMenuButton, ns.Buttons.emotes._points[1][2])
    ns.db.gameMenu = true
    ns.Buttons.Arrange()
    ns.GameMenu.Refresh()
    assert.is_false(shown())
    assert.are.equal(_G.GFS_ChatGameMenuButton, ns.Buttons.emotes._points[1][2])
    ns.db.gameMenu = false
    ns.GameMenu.Refresh()
    assert.is_true(shown())
  end)
end)
