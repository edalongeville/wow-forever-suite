local H = dofile("spec/helpers.lua")

describe("the background", function()
  local function pick(r, g, b, alpha)
    H.picked = { r, g, b, alpha }
    _G.FCF_SetChatWindowBackGroundColor()
    _G.FCF_SetChatWindowOpacity()
  end

  it("picked for one tab goes to all of them, and is saved", function()
    H.load()
    _G.CURRENT_CHAT_FRAME_ID = 5
    pick(1, 0.5, 0, 0.7)
    for id = 1, 11 do assert.are.same({ 1, 0.5, 0, 0.7 }, H.looks[id]) end
    assert.is_true(H.saved[1])
    assert.is_nil(H.saved[11]) -- a conversation's window is not the game's to save
  end)

  it("goes back to each tab's own when the choice is cancelled", function()
    H.load()
    _G.CURRENT_CHAT_FRAME_ID = 5
    pick(1, 1, 1, 1)
    pick(1, 0, 1, 1)
    _G.ColorPickerFrame:Hide()
    _G.FCF_CancelWindowColorSettings({ 0, 0, 0, 0.05 })
    H.runTimers()
    for id = 1, 11 do assert.are.same({ 0, 0, 0, id / 100 }, H.looks[id]) end
    pick(1, 1, 1, 1) -- kept this time
    _G.ColorPickerFrame:Hide()
    H.runTimers()
    pick(0, 1, 0, 1)
    _G.FCF_CancelWindowColorSettings({ 1, 1, 1, 1 })
    assert.are.same({ 1, 1, 1, 1 }, H.looks[2])
  end)

  it("does not change before the player picks one, and a new tab takes General's", function()
    H.load()
    assert.are.same({ 0, 0, 0, 0.07 }, H.looks[7])
    _G.FCF_OpenNewWindow("x")
    assert.are.same({ 0, 0, 0, 0.01 }, H.looks[7])
    assert.are.same({ 0, 0, 0, 0.05 }, H.looks[5])
  end)
end)
