-- The addon's windows: the game's portrait frame, moved by its title bar, closed by Escape.
-- Without an icon, the frame has no portrait. Where the player puts each one is saved.
local _, ns = ...
local Try = ns.Try

function ns.Window(name, title, icon, width, height)
  local f = CreateFrame("Frame", name, UIParent, "PortraitFrameTemplate")
  f:SetSize(width, height)
  local place = ns.db.places[name]
  if place then
    f:SetPoint(place[1], UIParent, place[2], place[3], place[4])
  else
    f:SetPoint("CENTER")
  end
  f:SetFrameStrata("DIALOG")
  f:SetToplevel(true)
  f:SetClampedToScreen(true)
  f:EnableMouse(true)
  f:SetMovable(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    self:SetUserPlaced(false) -- saved here, not by the game
    local point, _, relativePoint, x, y = self:GetPoint(1)
    ns.db.places[name] = { point, relativePoint, x, y }
  end)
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
