-- The buffs and debuffs of the target on the right of the game's target frame, instead of under it.
--
-- The game places them again each time they change: they are moved right after it. Its cast bar goes with
-- them, under their last line: it is put back under the frame.
local _, ns = ...
local Try = ns.Try

local Target = {}
ns.Target = Target

local AT = { -14, -20 } -- from the frame's top right corner, clear of the portrait
local LINE = 200 -- the width of a line; the game's is 122, narrower still by the target's target
local CAST = { 43, 5, underTarget = -46 } -- the game's own places when no buff is under the frame

-- In combat, only what the game does not protect.
local function canMove(region)
  return not InCombatLockdown() or Try(region.IsProtected, region) == false
end

local function moveAuras(frame)
  local auras = frame:GetAuraContainer()
  if not canMove(auras) then return end
  auras:ClearAllPoints()
  auras:SetPoint("TOPLEFT", frame, "TOPRIGHT", AT[1], AT[2])
end

local function widen(frame)
  local auras = frame:GetAuraContainer()
  Try(auras.SetNumConstrainedFlowLayoutLines, auras, 0)
  Try(auras.SetFlowLayoutMaximumLineSize, auras, LINE)
end

local function moveCastBar(bar)
  if not canMove(bar) then return end
  bar:ClearAllPoints()
  bar:SetPoint("TOPLEFT", TargetFrame, "BOTTOMLEFT", CAST[1], TargetFrame.haveToT and CAST.underTarget or CAST[2])
end

-- Once, out of combat. A client whose frame is made otherwise keeps it as it is.
function Target.Build()
  local frame = TargetFrame
  local auras = frame and Try(frame.GetAuraContainer, frame)
  if not auras or not frame.AnchorAuraContainer or not frame.ConfigureAuraContainer then return end
  hooksecurefunc(frame, "AnchorAuraContainer", moveAuras)
  hooksecurefunc(frame, "ConfigureAuraContainer", widen)
  widen(frame)
  moveAuras(frame)
  local bar = frame.spellbar
  if bar and bar.AdjustPosition then
    hooksecurefunc(bar, "AdjustPosition", moveCastBar)
    moveCastBar(bar)
  end
end
