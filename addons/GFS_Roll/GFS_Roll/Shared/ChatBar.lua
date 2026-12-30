-- The bar of small square buttons beside the chat, along the game's channel button (top) and chat menu
-- button (bottom), shared by the suite's addons that put something there: each adds its own, the bar
-- keeps them in order, without holes. MIT licence, like the suite (also in an addon under another licence).
--
-- The source is shared/ChatBar.lua at the root of the repository; every addon that uses it ships its
-- own identical copy (tools/check.sh compares them), so each works alone. In game the newest copy
-- loaded serves them all: raise VERSION with every change, and keep Add's and Update's meaning.
--
-- GFS_ChatBar:Add(def) returns the button. def = {
--   id        = unique name,
--   group     = "top", downwards from the channel button: what belongs to the game,
--               "bottom", upwards from the chat menu button: what belongs to the chat,
--   order     = place in its group, from the game's button.
--               top: 10 game menu, 20 loot rolls. bottom: 10 emotes, 20 copy, 30 combat log,
--   name, icon, title, OnClick = the button to make: global name, texture path, tooltip, click,
--   button    = or the addon's own button, SIZE wide and high while it is in the bar,
--   Visible() = is it wanted? (always when absent),
--   Placed(inBar) = optional, for a button with a place of its own outside the bar: called at each
--               update. With false (the game's bar is hidden: gamepad, another chat addon), the addon
--               must place it itself. Without this function a button is always in the bar. }
-- GFS_ChatBar:Update() after one of these answers changed.
-- GFS_ChatBar:Frame() is the bar's frame. It stays on every tab, unlike the game's.
local VERSION = 1

local Bar = _G.GFS_ChatBar
if Bar and Bar.version >= VERSION then return end
Bar = Bar or { buttons = {} }
Bar.version = VERSION
_G.GFS_ChatBar = Bar

local SIZE, GAP = 22, 4
local STEP = SIZE + GAP
local TOAST = 27 -- how far above its bar the game puts its group finder toast (ChatAlertFrame)

-- The game's own bar, on the window of the General tab: it goes with it, only its place is used.
local function GameBar()
  return _G.ChatFrame1 and _G.ChatFrame1.buttonFrame
end

function Bar:Frame()
  if self.frame then return self.frame end
  local f = CreateFrame("Frame", nil, UIParent)
  self.frame = f
  f:SetFrameStrata("MEDIUM")
  if GameBar() then f:SetAllPoints(GameBar()) end -- the docked windows all have the same place
  -- by the table, so that a newer copy answers
  f:SetScript("OnSizeChanged", function() Bar:Update() end)
  f:SetScript("OnEvent", function()
    C_Timer.After(2, function() Bar:Update() end) -- once every chat addon has done its work
  end)
  f:RegisterEvent("PLAYER_ENTERING_WORLD")
  pcall(function() -- the chat may have moved to the other side of the screen
    EventRegistry:RegisterCallback("EditMode.Exit", function() Bar:Update() end, Bar)
  end)
  return f
end

local function NewButton(parent, def)
  local b = CreateFrame("Button", def.name, parent)
  b:SetSize(SIZE, SIZE)
  local icon = b:CreateTexture(nil, "ARTWORK")
  icon:SetAllPoints()
  icon:SetTexture(def.icon)
  b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
  b:SetScript("OnClick", def.OnClick)
  b:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(def.title)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return b
end

function Bar:Add(def)
  for _, item in ipairs(self.buttons) do
    if item.def.id == def.id then return item.button end
  end
  local button = def.button or NewButton(self:Frame(), def)
  table.insert(self.buttons, { def = def, button = button })
  table.sort(self.buttons, function(a, b) return a.def.order < b.def.order end)
  self:Update()
  return button
end

local function Height(button, default)
  local h = button and button:GetHeight() or 0
  return h > 0 and h or default
end

-- How many buttons fit between the game's two.
local function Room(frame, above, below)
  local height = frame:GetHeight() or 0
  if height <= 0 then return math.huge end -- the game has not placed its chat yet
  return math.max(0, math.floor((height - above - below - GAP) / STEP))
end

-- The side away from the chat when a second column fits there, -1 left or 1 right, else nil.
local function OuterSide(frame)
  local left, right, edge = frame:GetLeft(), frame:GetRight(), UIParent:GetRight()
  if not (left and right and edge) then return nil end
  if _G.ChatFrame1.buttonSide == "right" then return edge - right >= STEP and 1 or nil end
  return left >= STEP and -1 or nil
end

local function Put(button, frame, point, x, y, relPoint)
  button:ClearAllPoints()
  button:SetPoint(point, frame, relPoint or point, x, y)
end

-- What does not fit in a short chat: a second column away from the chat, else above the bar.
local function PlaceRest(frame, rest)
  local side = OuterSide(frame)
  if side then
    for i, button in ipairs(rest) do Put(button, frame, "TOP", side * STEP, -(i - 1) * STEP) end
    return
  end
  local toast = _G.QuickJoinToastButton
  local y = GAP
  for i, button in ipairs(rest) do
    if i == 2 and toast and toast:IsShown() then y = TOAST + Height(toast, 32) + GAP end
    Put(button, frame, "BOTTOM", 0, y, "TOP")
    y = y + STEP
  end
end

function Bar:Update()
  local frame, game = self:Frame(), GameBar()
  -- in use: the game's bar is on, or a button that can only be there is
  local inUse = false
  for _, item in ipairs(self.buttons) do
    item.shown = not item.def.Visible or (item.def.Visible() and true or false)
    if item.shown and not item.def.Placed then inUse = true end
  end
  inUse = game ~= nil and (inUse or game:IsShown())

  local groups = { top = {}, bottom = {} }
  for _, item in ipairs(self.buttons) do
    local def, button = item.def, item.button
    if inUse and item.shown then table.insert(groups[def.group], button) end
    if def.Placed then def.Placed(inUse) end
    button:SetShown(item.shown and (inUse or def.Placed ~= nil))
  end
  if not inUse then return end

  local top, bottom = groups.top, groups.bottom
  local above, below = Height(_G.ChatFrameChannelButton, 27), Height(_G.ChatFrameMenuButton, 32)
  local rest, fromBottom = {}, {}
  for _ = 1, #top + #bottom - Room(frame, above, below) do -- the last ones of the top group go first
    if #top > 0 then
      table.insert(rest, 1, table.remove(top))
    else
      table.insert(fromBottom, 1, table.remove(bottom))
    end
  end
  for _, button in ipairs(fromBottom) do table.insert(rest, button) end
  for i, button in ipairs(top) do Put(button, frame, "TOP", 0, -above - GAP - (i - 1) * STEP) end
  for i, button in ipairs(bottom) do Put(button, frame, "BOTTOM", 0, below + GAP + (i - 1) * STEP) end
  PlaceRest(frame, rest)
end
