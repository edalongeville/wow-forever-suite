-- The buttons above the game's chat menu button: game menu, emotes, copy, combat log; and the bar of buttons on
-- every tab. The game puts its buttons on the General window, and they go with it: here they are on
-- a frame of the addon, at the same place, which stays.
--
-- They change frame once, while they are on the screen. Moved at each change of tab, they would show
-- again from the addon: the game's menu then builds itself with the addon's taint, and what it sends
-- in chat could be blocked in a boss fight.
local _, ns = ...
local L = ns.L

local Buttons = {}
ns.Buttons = Buttons

local bar

local function Button(name, icon, above, title, onClick)
  local b = CreateFrame("Button", name, bar)
  b:SetSize(22, 22)
  b:SetPoint("BOTTOM", above, "TOP", 0, 4)
  local tex = b:CreateTexture(nil, "ARTWORK")
  tex:SetAllPoints()
  tex:SetTexture("Interface\\Icons\\" .. icon)
  b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
  b:SetScript("OnClick", onClick)
  b:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(title)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return b
end

function Buttons.Build()
  local menu = _G.ChatFrameMenuButton
  if not menu or Buttons.emotes then return end
  local place = menu:GetParent()
  bar = CreateFrame("Frame", nil, UIParent)
  bar:SetFrameStrata("MEDIUM")
  bar:SetAllPoints(place) -- the windows of the row of tabs all have the same place
  for _, button in ipairs({ menu, _G.ChatFrameChannelButton }) do
    -- the game hides its bar with a gamepad: then nothing moves
    if button:IsVisible() and not ns.Try(InputUtil and InputUtil.IsGamepadUIEnabled) then
      button:SetParent(bar) -- its place is still told against the game's bar
      button:SetFrameStrata("MEDIUM") -- as the game sets it
    end
  end
  Buttons.menu = Button("GFS_ChatGameMenuButton", "INV_Misc_QuestionMark", menu, L.MENU_TITLE, ns.GameMenu.Toggle)
  Buttons.emotes = Button("GFS_ChatEmotesButton", "INV_Mask_01", menu, L.EMOTES_TITLE, ns.Emotes.Toggle)
  Buttons.copy = Button("GFS_ChatCopyButton", "INV_Misc_Note_01", Buttons.emotes, L.COPY_TITLE, ns.Copy.Toggle)
  Buttons.log = Button("GFS_ChatLogButton", "Ability_DualWield", Buttons.copy, L.LOG_TITLE, ns.TabRow.ToggleLog)
  Buttons.Arrange()
end

-- Without the game menu's button, the others come down.
function Buttons.Arrange()
  if not Buttons.menu then return end
  local on = ns.GameMenu.On()
  Buttons.menu:SetShown(on and true or false)
  Buttons.emotes:ClearAllPoints()
  Buttons.emotes:SetPoint("BOTTOM", on and Buttons.menu or _G.ChatFrameMenuButton, "TOP", 0, 4)
end
