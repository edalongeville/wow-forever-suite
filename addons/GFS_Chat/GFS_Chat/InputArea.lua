-- The background of the chat goes down behind the input box, and the bar beside it as far.
--
-- Only the bottom of the game's own background is moved: its borders, the bar of buttons (with its
-- background and buttons) and the texture of Texture.lua are all attached to it, and follow.
local _, ns = ...
local Try = ns.Try

local InputArea = {}
ns.InputArea = InputArea

local GAME_BOTTOM = -6 -- of the background, from the bottom of the messages (FloatingChatFrame.lua)
local BOTTOM = -34 -- the bottom of the input box: 32 high, 2 under the messages (FloatingChatFrame.xml)

local function Extend(frame)
  local background = frame.Background
  for i = 1, background:GetNumPoints() do
    local point, to, toPoint, x = background:GetPoint(i)
    if point == "BOTTOMLEFT" or point == "BOTTOMRIGHT" then background:SetPoint(point, to, toPoint, x, BOTTOM) end
  end
  -- the handle to resize the chat, and the arrow and scroll bar above it, stay where they were
  if frame.ResizeButton then
    frame.ResizeButton:SetPoint("BOTTOMRIGHT", background, "BOTTOMRIGHT", 0, GAME_BOTTOM - BOTTOM)
  end
end

function InputArea.Start()
  for _, name in pairs(CHAT_FRAMES or {}) do
    if _G[name] then Try(Extend, _G[name]) end
  end
  -- the game places it again for the combat log, and for the window of one conversation when it is made
  if type(FloatingChatFrame_UpdateBackgroundAnchors) == "function" then
    hooksecurefunc("FloatingChatFrame_UpdateBackgroundAnchors", function(frame) Try(Extend, frame) end)
  end
end
