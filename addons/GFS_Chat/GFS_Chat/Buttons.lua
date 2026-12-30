-- The buttons above the game's chat menu button: emotes, copy, combat log; the one under its channel
-- button: the game's menu; and the bar of buttons on every tab. The game puts its buttons on the General
-- window, and they go with it: here they are on the bar the suite's addons share (Shared/ChatBar.lua),
-- at the same place, which stays.
--
-- They change frame once, while they are on the screen. Moved at each change of tab, they would show
-- again from the addon: the game's menu then builds itself with the addon's taint, and what it sends
-- in chat could be blocked in a boss fight.
local _, ns = ...
local L = ns.L

local Buttons = {}
ns.Buttons = Buttons

local function Button(id, group, order, name, icon, title, onClick, visible)
  return GFS_ChatBar:Add({ id = "GFS_Chat." .. id, group = group, order = order, name = name,
    icon = "Interface\\Icons\\" .. icon, title = title, OnClick = onClick, Visible = visible })
end

function Buttons.Build()
  local menu = _G.ChatFrameMenuButton
  if not menu or Buttons.emotes then return end
  local bar = GFS_ChatBar:Frame()
  for _, button in ipairs({ menu, _G.ChatFrameChannelButton }) do
    -- the game hides its bar with a gamepad: then nothing moves
    if button:IsVisible() and not ns.Try(InputUtil and InputUtil.IsGamepadUIEnabled) then
      button:SetParent(bar) -- its place is still told against the game's bar
      button:SetFrameStrata("MEDIUM") -- as the game sets it
    end
  end
  Buttons.menu = Button("menu", "top", 10, "GFS_ChatGameMenuButton", "INV_Misc_QuestionMark", L.MENU_TITLE,
    ns.GameMenu.Toggle, ns.GameMenu.On)
  local dot = Buttons.menu:CreateTexture(nil, "OVERLAY")
  dot:SetSize(16, 16)
  dot:SetPoint("CENTER", Buttons.menu, "TOPRIGHT", -2, -2)
  ns.Try(dot.SetAtlas, dot, "UI-HUD-MicroMenu-Communities-Icon-Notification")
  dot:Hide()
  Buttons.menu.dot = dot
  Buttons.emotes = Button("emotes", "bottom", 10, "GFS_ChatEmotesButton", "INV_Mask_01", L.EMOTES_TITLE,
    ns.Emotes.Toggle)
  Buttons.copy = Button("copy", "bottom", 20, "GFS_ChatCopyButton", "INV_Misc_Note_01", L.COPY_TITLE, ns.Copy.Toggle)
  Buttons.log = Button("log", "bottom", 30, "GFS_ChatLogButton", "Ability_DualWield", L.LOG_TITLE, ns.TabRow.ToggleLog)
  ns.Try(ns.GameMenu.Notify)
end

-- The "?" is an option.
function Buttons.Arrange()
  if Buttons.menu then GFS_ChatBar:Update() end
end
