-- The two buttons above the game's chat menu button: emotes, and copy.
local _, ns = ...
local L = ns.L

local Buttons = {}
ns.Buttons = Buttons

local function Button(name, icon, above, title, text, onClick)
  local b = CreateFrame("Button", name, above:GetParent())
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
    GameTooltip:AddLine(text, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return b
end

function Buttons.Build()
  local menu = _G.ChatFrameMenuButton
  if not menu or Buttons.emotes then return end
  Buttons.emotes = Button("GFS_ChatEmotesButton", "INV_Mask_01", menu, L.EMOTES_TITLE, L.EMOTES_TIP, ns.Emotes.Toggle)
  Buttons.copy = Button("GFS_ChatCopyButton", "INV_Misc_Note_01", Buttons.emotes, L.COPY_TITLE, L.COPY_TIP,
    ns.Copy.Toggle)
end
