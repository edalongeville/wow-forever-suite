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

  it("is black at 65 % in every tab when General still has the game's, once", function()
    H.load({ db = { texture = false } })
    H.looks[1] = { 0, 0, 0, 0.2509 }
    H.enter(true)
    for id = 1, 11 do assert.are.same({ 0, 0, 0, 0.65 }, H.looks[id]) end
    H.looks[1] = { 0, 0, 0, 0.25 } -- the player's choice now
    H.enter(true)
    assert.are.equal(0.25, H.looks[1][4])
  end)

  it("is General's in every tab when the player had picked one", function()
    H.load({ db = { texture = false } })
    H.looks[1] = { 0.5, 0, 0, 0.25 }
    H.enter(true)
    for id = 1, 11 do assert.are.same({ 0.5, 0, 0, 0.25 }, H.looks[id]) end
  end)
end)

describe("the textured background", function()
  local function grain(id) return _G["ChatFrame" .. id]._textures[1] end

  it("is not made until the option is on", function()
    local ns = H.load({ db = { texture = false } })
    assert.is_nil(grain(1))
    ns.db.texture = true
    ns.Texture.Refresh()
    for id = 1, 11 do assert.are.equal("bank-frame-background", grain(id)._atlas) end
    assert.are.equal("ADD", grain(1)._blend)
    ns.db.texture = false
    ns.Texture.Refresh()
    assert.is_false(grain(1):IsShown())
  end)

  it("sets the opacity to 90 %, and gives the former one back", function()
    local ns = H.load() -- on by default
    H.looks[1] = { 0.2, 0, 0, 0.5 }
    H.enter(true)
    for id = 1, 11 do assert.are.same({ 0.2, 0, 0, 0.9 }, H.looks[id]) end
    ns.db.texture = false
    ns.Background.FollowTexture()
    for id = 1, 11 do assert.are.same({ 0.2, 0, 0, 0.5 }, H.looks[id]) end
  end)

  it("leaves an opacity picked since then", function()
    local ns = H.load({ db = { texture = true } })
    H.enter(true)
    H.looks[1][4] = 0.7
    H.enter(true)
    assert.are.equal(0.7, H.looks[1][4])
    ns.db.texture = false
    ns.Background.FollowTexture()
    assert.are.equal(0.7, H.looks[1][4])
  end)

  it("follows the opacity of the game's", function()
    H.load({ db = { texture = true } })
    _G.ChatFrame4Background:SetAlpha(0.3)
    assert.are.equal(0.3, grain(4)._alpha)
  end)
end)
