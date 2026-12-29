-- The button in the title bar of the game's list of tracked quests: the game's quest icon, grey, in
-- colour in automatic mode.
local _, ns = ...
local L = ns.L

local Button = {}
ns.Button = Button

local ATLAS = "gamepad-radial-icon-quests" -- the game's, from its gamepad menu
local SIZE = 20

local button

-- In the middle of the button, as large as fits without stretching it.
local function draw(texture)
  local info = ns.Try(C_Texture and C_Texture.GetAtlasInfo, ATLAS)
  local w, h = info and info.width or 1, info and info.height or 1
  local scale = SIZE / math.max(w, h)
  texture:SetAtlas(ATLAS)
  texture:SetSize(w * scale, h * scale)
  texture:SetPoint("CENTER", button, "CENTER")
end

function Button.Refresh()
  if not button then return end
  button.icon:SetDesaturated(ns.db.auto ~= true)
  if GameTooltip:IsOwned(button) then Button.ShowTooltip() end
end

function Button.ShowTooltip()
  local auto = ns.db.auto
  GameTooltip:SetOwner(button, "ANCHOR_LEFT")
  GameTooltip:SetText(L.BUTTON_TITLE)
  GameTooltip:AddLine(L.BUTTON_LEFT, 1, 1, 1)
  GameTooltip:AddLine(auto and L.BUTTON_RIGHT_OFF or L.BUTTON_RIGHT_ON, 1, 1, 1)
  if auto then
    GameTooltip:AddLine(L.BUTTON_AUTO_ON, 0.2, 1, 0.2)
  else
    GameTooltip:AddLine(L.BUTTON_AUTO_OFF, 0.6, 0.6, 0.6)
  end
  GameTooltip:Show()
end

function Button.Create(tracker)
  local header = tracker.Header
  if button or not header then return end
  button = CreateFrame("Button", nil, header)
  button:SetSize(SIZE, SIZE)
  -- as far right as it goes: beside the game's own button that folds the list
  if header.MinimizeButton then
    button:SetPoint("RIGHT", header.MinimizeButton, "LEFT", -3, 0)
  else
    button:SetPoint("RIGHT", header, "RIGHT", -2, 0)
  end
  button.icon = button:CreateTexture(nil, "ARTWORK")
  draw(button.icon)
  local glow = button:CreateTexture(nil, "HIGHLIGHT")
  draw(glow)
  glow:SetBlendMode("ADD")
  button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  button:SetScript("OnClick", function(_, mouse)
    if mouse == "RightButton" then ns.Tracking.SetAuto(not ns.db.auto) else ns.Tracking.TrackZone() end
  end)
  button:SetScript("OnEnter", Button.ShowTooltip)
  button:SetScript("OnLeave", function() GameTooltip:Hide() end)
  Button.frame = button
  Button.Refresh()
end
