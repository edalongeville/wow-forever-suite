-- The addon's windows: the game's portrait frame, moved by its title bar, closed by Escape.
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
  Try(f.SetPortraitToAsset, f, icon)
  table.insert(UISpecialFrames, name)
  f:Hide()
  return f
end
