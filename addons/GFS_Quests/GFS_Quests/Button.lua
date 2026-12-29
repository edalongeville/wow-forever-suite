-- The button in the title bar of the game's list of tracked quests: a map pin, lit in automatic mode.
local _, ns = ...
local L = ns.L

local Button = {}
ns.Button = Button

local ATLAS = { [true] = "Waypoint-MapPin-Tracked", [false] = "Waypoint-MapPin-Untracked" } -- the game's map pin

local button
local tried -- temporary, see IconTest.lua

function Button.Refresh()
  if not button then return end
  if tried then
    ns.IconTest.Put(button.icon, tried, button:GetWidth(), ns.db.auto == true)
    ns.IconTest.Put(button.glow, tried, button:GetWidth(), true)
  else
    button.icon:SetAtlas(ATLAS[ns.db.auto == true])
  end
  if GameTooltip:IsOwned(button) then Button.ShowTooltip() end
end

-- Temporary, see IconTest.lua.
function Button.Try(icon)
  tried = icon
  if not button then return end
  for _, texture in ipairs({ button.icon, button.glow }) do
    texture:ClearAllPoints()
    texture:SetPoint("CENTER", button, "CENTER")
  end
  Button.Refresh()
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
  button:SetSize(20, 20)
  -- as far right as it goes: beside the game's own button that folds the list
  if header.MinimizeButton then
    button:SetPoint("RIGHT", header.MinimizeButton, "LEFT", -3, 0)
  else
    button:SetPoint("RIGHT", header, "RIGHT", -2, 0)
  end
  button.icon = button:CreateTexture(nil, "ARTWORK")
  button.icon:SetAllPoints(button)
  local glow = button:CreateTexture(nil, "HIGHLIGHT")
  glow:SetAllPoints(button)
  glow:SetAtlas("Waypoint-MapPin-Highlight")
  glow:SetBlendMode("ADD")
  button.glow = glow
  button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  button:SetScript("OnClick", function(_, mouse)
    if mouse == "RightButton" then ns.Tracking.SetAuto(not ns.db.auto) else ns.Tracking.TrackZone() end
  end)
  button:SetScript("OnEnter", Button.ShowTooltip)
  button:SetScript("OnLeave", function() GameTooltip:Hide() end)
  Button.frame = button
  Button.Refresh()
end
