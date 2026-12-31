local H = dofile("spec/helpers.lua")

describe("the background behind the input box", function()
  local function bottom(frame)
    local found = {}
    for i = 1, frame.Background:GetNumPoints() do
      local point, _, _, x, y = frame.Background:GetPoint(i)
      found[point] = { x, y }
    end
    return found
  end

  it("goes down to the bottom of the box in every window, the rest as the game has it", function()
    H.load()
    for id = 1, 11 do
      assert.are.same({ TOPLEFT = { -2, 3 }, TOPRIGHT = { 15, 3 }, BOTTOMLEFT = { -2, -34 },
        BOTTOMRIGHT = { 15, -34 } }, bottom(_G["ChatFrame" .. id]))
    end
  end)

  it("stays there when the game places it again", function()
    H.load()
    _G.FloatingChatFrame_UpdateBackgroundAnchors(_G.ChatFrame2)
    assert.are.same({ -2, -34 }, bottom(_G.ChatFrame2).BOTTOMLEFT)
  end)

  it("leaves the handle to resize the chat where it was", function()
    H.load()
    assert.are.same({ "BOTTOMRIGHT", _G.ChatFrame1.Background, "BOTTOMRIGHT", 0, 28 },
      { _G.ChatFrame1.ResizeButton:GetPoint(1) })
  end)
end)
