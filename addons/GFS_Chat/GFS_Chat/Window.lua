-- The addon's windows: the game's portrait frame, moved by its title bar, closed by Escape.
-- Without an icon, the frame has no portrait.
local _, ns = ...
local Try = ns.Try

function ns.Window(name, title, icon, width, height)
  local f = CreateFrame("Frame", name, UIParent, "PortraitFrameTemplate")
  f:SetSize(width, height)
  f:SetPoint("CENTER")
  f:SetFrameStrata("DIALOG")
  f:SetToplevel(true)
  f:SetClampedToScreen(true)
  f:EnableMouse(true)
  f:SetMovable(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  Try(f.SetTitle, f, title)
  if icon then
    Try(f.SetPortraitToAsset, f, icon)
  else
    Try(ButtonFrameTemplate_HidePortrait, f)
  end
  table.insert(UISpecialFrames, name)
  f:Hide()
  return f
end
