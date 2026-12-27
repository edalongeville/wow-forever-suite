-- The round look shared by the dispel button and the blessing slot: an icon cut to a circle, in the
-- ring of the minimap's buttons.
local _, ns = ...

local Round = {}
ns.Round = Round

local HOLE = 0.72 -- the inside of the ring, for a button of size 1

-- A round icon in the middle of a frame, filling the ring of a button of that size.
function Round.Icon(frame, size, layer)
  local icon = frame:CreateTexture(nil, layer)
  icon:SetSize(size * HOLE, size * HOLE)
  icon:SetPoint("CENTER", frame, "CENTER")
  local mask = frame:CreateMaskTexture()
  mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
  mask:SetAllPoints(icon)
  icon:AddMaskTexture(mask)
  return icon
end

function Round.Ring(button, size)
  local ring = button:CreateTexture(nil, "OVERLAY")
  ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  ring:SetSize(size * 53 / 31, size * 53 / 31)
  ring:SetPoint("TOPLEFT", button, "TOPLEFT", -size * 0.06, size * 0.03)
end

-- The dark disc under an icon.
function Round.Disc(frame)
  local disc = frame:CreateTexture(nil, "BACKGROUND")
  disc:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
  disc:SetAllPoints(frame)
end
