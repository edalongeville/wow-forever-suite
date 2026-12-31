-- One background for every chat tab: the colour and opacity picked for one ("Background" in the menu
-- of its tab) go to all the others, and one by default. The game keeps one per window.
local _, ns = ...
local Try = ns.Try

local Background = {}
ns.Background = Background

local LAST_SAVED = 10 -- above: the window of one conversation, which the game does not save

local GAME_ALPHA = 0.25 -- DEFAULT_CHATFRAME_ALPHA, on black
local DEFAULT = { 0, 0, 0, 0.65 }
local TEXTURED = 0.9 -- opacity when the texture is turned on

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

-- Once per character: every window takes General's background, or the suite's when General still has the
-- game's. Before the tabs are created: they copy General's.
function Background.First()
  if ns.char.background then return end
  local look = Look(1)
  if not look or not look[4] then return end
  ns.char.background = true
  if look[1] == 0 and look[2] == 0 and look[3] == 0 and math.abs(look[4] - GAME_ALPHA) < 0.01 then
    look = DEFAULT
  end
  Others(nil, function(frame) Set(frame, look) end)
end

-- The texture needs a more opaque background: turning it on sets the opacity once, turning it off gives
-- the former one back, unless the player has picked another meanwhile. The option is the account's, the
-- game's opacity the character's: also called when a character enters the world.
function Background.FollowTexture()
  local char, look = ns.char, Look(1)
  if not look or not look[4] or ns.db.texture == (char.opacity ~= nil) then return end
  local alpha = TEXTURED
  if ns.db.texture then
    char.opacity = look[4]
  else
    if math.abs(look[4] - TEXTURED) < 0.01 then alpha = char.opacity else alpha = look[4] end
    char.opacity = nil
  end
  Others(nil, function(frame) Set(frame, { look[1], look[2], look[3], alpha }) end)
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
