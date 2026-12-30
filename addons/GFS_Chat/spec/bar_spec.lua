local H = require("spec.helpers")

describe("the bar shared by the suite's addons", function()
  -- a button's place: its point, x, y
  local function at(button)
    local p = button._points[1]
    return { p[1] == p[3] and p[1] or p[1] .. ">" .. p[3], p[4], p[5] }
  end
  local function names(...)
    local t = {}
    for i, name in ipairs({ ... }) do t[i] = at(_G["GFS_Chat" .. name .. "Button"]) end
    return t
  end
  local function resize(height)
    _G.GFS_ChatBar:Frame()._h = height
    _G.GFS_ChatBar:Frame()._scripts.OnSizeChanged()
  end

  it("lines the buttons up from the game's two, in order whichever addon comes first", function()
    H.load()
    assert.are.same({ { "TOP", 0, -31 } }, names("GameMenu"))
    assert.are.same({ { "BOTTOM", 0, 36 }, { "BOTTOM", 0, 62 }, { "BOTTOM", 0, 88 } }, names("Emotes", "Copy", "Log"))
    local bar = _G.GFS_ChatBar
    local dice = bar:Add({ id = "dice", group = "top", order = 20 })
    local first = bar:Add({ id = "first", group = "top", order = 5 })
    assert.are.same({ { "TOP", 0, -31 }, { "TOP", 0, -83 } }, { at(first), at(dice) })
    assert.are.equal(dice, bar:Add({ id = "dice", group = "top", order = 20 }))
  end)

  it("leaves no hole for a button that is not wanted", function()
    local ns = H.load()
    local dice = _G.GFS_ChatBar:Add({ id = "dice", group = "top", order = 20 })
    assert.are.same({ "TOP", 0, -57 }, at(dice))
    ns.db.gameMenu = false
    ns.Buttons.Arrange()
    assert.are.same({ "TOP", 0, -31 }, at(dice))
  end)

  it("puts what does not fit in a short chat above, or in a second column where there is room", function()
    H.load()
    local dice = _G.GFS_ChatBar:Add({ id = "dice", group = "top", order = 20 })
    resize(400)
    assert.are.same({ "TOP", 0, -57 }, at(dice))
    resize(161) -- the game's default: three fit
    assert.are.same({ { "BOTTOM>TOP", 0, 4 } }, names("GameMenu"))
    assert.are.same({ "BOTTOM>TOP", 0, 30 }, at(dice))
    assert.are.same({ "BOTTOM", 0, 88 }, at(_G.GFS_ChatLogButton))
    resize(111) -- the smallest chat
    assert.are.same({ { "BOTTOM", 0, 36 }, { "BOTTOM>TOP", 0, 56 }, { "BOTTOM>TOP", 0, 82 } },
      names("Emotes", "Copy", "Log"))
    -- the game's toast above its bar is left clear
    H.newFrame("Button", "QuickJoinToastButton"):SetSize(32, 32)
    resize(161)
    assert.are.same({ "BOTTOM>TOP", 0, 63 }, at(dice))
    local frame = _G.GFS_ChatBar:Frame()
    frame._left, frame._right, _G.UIParent._right = 100, 129, 1366
    resize(161)
    assert.are.same({ { "TOP", -26, 0 } }, names("GameMenu"))
    assert.are.same({ "TOP", -26, -26 }, at(dice))
    _G.ChatFrame1.buttonSide = "right"
    resize(161)
    assert.are.same({ "TOP", 26, -26 }, at(dice))
  end)

  it("gives a button back to its addon when the game hides its bar, unless others keep it in use", function()
    local ns = H.load()
    local bar, placed = _G.GFS_ChatBar, nil
    bar:Add({ id = "dice", group = "top", order = 20, Placed = function(inBar) placed = inBar end })
    _G.ChatFrame1.buttonFrame:Hide()
    bar:Update()
    assert.is_true(placed) -- with the buttons of GFS Chat
    ns.Buttons.Arrange()
    for i = #bar.buttons, 1, -1 do
      if bar.buttons[i].def.id ~= "dice" then table.remove(bar.buttons, i) end
    end
    bar:Update()
    assert.is_false(placed)
    _G.ChatFrame1.buttonFrame:Show()
    H.fire("PLAYER_ENTERING_WORLD") -- looked at again after the other addons
    H.runTimers()
    assert.is_true(placed)
  end)

  it("is the same one for every copy, unless a newer one is there", function()
    local newer = { version = 99, buttons = {}, Add = function() return H.newFrame("Button") end, Update = H.noop,
      Frame = function() return H.newFrame("Frame") end }
    H.load({ bar = newer })
    assert.are.equal(newer, _G.GFS_ChatBar)
    assert.are.equal(H.noop, newer.Update)
    local older = { version = 0, buttons = {} }
    H.load({ bar = older })
    assert.are.equal(older, _G.GFS_ChatBar)
    assert.is_function(older.Update)
  end)
end)
