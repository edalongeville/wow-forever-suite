-- One background for every chat tab: the colour and opacity picked for one ("Background" in the menu
-- of its tab) go to all the others. The game keeps one per window.
local _, ns = ...
local Try = ns.Try

local Background = {}
ns.Background = Background

local LAST_SAVED = 10 -- above: the window of one conversation, which the game does not save

local function Look(id)
  local _, _, r, g, b, alpha = Try(FCF_GetChatWindowInfo, id)
  return r and { r, g, b, alpha }
end

local function Set(frame, look)
  if not look then return end
  local unsaved = frame:GetID() > LAST_SAVED
  Try(FCF_SetWindowColor, frame, look[1], look[2], look[3], unsaved)
  Try(FCF_SetWindowAlpha, frame, look[4], unsaved)
end

local function Others(id, fn)
  for _, name in pairs(CHAT_FRAMES or {}) do
    local frame = _G[name]
    if frame and frame:GetID() ~= id then fn(frame) end
  end
end

local before -- while the game's colour window is open: { [frame] = its look when it opened }

-- The player moves the colour or the opacity: every window follows at once.
local function Picked()
  local id = CURRENT_CHAT_FRAME_ID
  if not id then return end
  if not before then
    before = {}
    Others(id, function(frame) before[frame] = Look(frame:GetID()) end)
  end
  local look = Look(id)
  Others(id, function(frame) Set(frame, look) end)
end

local function Cancelled()
  for frame, look in pairs(before or {}) do Set(frame, look) end
end

function Background.Start()
  -- the game looks these up each time it opens the menu
  for name, fn in pairs({ FCF_SetChatWindowBackGroundColor = Picked, FCF_SetChatWindowOpacity = Picked,
    FCF_CancelWindowColorSettings = Cancelled }) do
    if type(_G[name]) == "function" then hooksecurefunc(name, function() Try(fn) end) end
  end
  if ColorPickerFrame then
    -- the game may close the window before it says that the choice is cancelled
    ColorPickerFrame:HookScript("OnHide", function() C_Timer.After(0, function() before = nil end) end)
  end
  -- a tab made from the game's menu starts with the game's background
  if type(FCF_OpenNewWindow) == "function" then
    hooksecurefunc("FCF_OpenNewWindow", function()
      local docked = GENERAL_CHAT_DOCK and GENERAL_CHAT_DOCK.selected -- the game shows the new tab
      if docked and docked:GetID() ~= 1 then Set(docked, Look(1)) end
    end)
  end
end
