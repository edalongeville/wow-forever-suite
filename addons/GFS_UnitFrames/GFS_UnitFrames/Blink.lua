-- What blinks in red on a round button (Buttons.lua) while its buff is missing.
--
-- In combat an addon may not know which buffs a unit has. So it blinks all the time, under the icon that
-- the game draws over it when the buff is there.
local _, ns = ...
local Buttons = ns.Buttons

local Blink = {}
ns.Blink = Blink

local RED = { 1, 0.15, 0.15 }
local DARK_RED = { 0.5, 0, 0 } -- behind the "?", which stays readable on it
local SECONDS = 0.6 -- from red to faded, and back

local function create(round)
  local blink = CreateFrame("Frame", nil, round.back)
  blink:SetAllPoints(round.back)
  blink:SetFrameLevel(round.unitFrame:GetFrameLevel() + Buttons.LEVELS.blink)
  blink.icon = Buttons.RoundIcon(blink, round.size)
  blink.icon:SetDesaturated(true)
  blink.icon:SetVertexColor(unpack(RED))
  blink.fill = Buttons.RoundIcon(blink, round.size)
  blink.fill:SetColorTexture(unpack(DARK_RED))
  blink.mark = blink:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  blink.mark:SetFont(STANDARD_TEXT_FONT, round.size * 0.6, "OUTLINE")
  blink.mark:SetPoint("CENTER", blink, "CENTER")
  blink.mark:SetTextColor(unpack(RED))
  blink.mark:SetText("?")

  local group = blink:CreateAnimationGroup()
  group:SetLooping("BOUNCE")
  local fade = group:CreateAnimation("Alpha")
  fade:SetFromAlpha(1)
  fade:SetToAlpha(0.1)
  fade:SetDuration(SECONDS)
  fade:SetSmoothing("IN_OUT")
  -- the game stops the animations of a hidden frame
  blink:SetScript("OnShow", function() group:Play() end)
  blink:SetScript("OnHide", function() group:Stop() end)
  group:Play()
  return blink
end

-- After the unit changed, went offline or came back: nothing blinks for someone offline. Allowed in
-- combat.
function Blink.Update(round)
  local what = not ns.Offline(ns.UnitOf(round.unitFrame)) and round.missing or nil
  if what and not round.blink then round.blink = create(round) end
  local blink = round.blink
  if not blink then return end
  local unchosen = what == "?"
  blink:SetShown(what ~= nil)
  blink.mark:SetShown(unchosen)
  blink.fill:SetShown(unchosen)
  blink.icon:SetShown(what ~= nil and not unchosen)
  if what and not unchosen then blink.icon:SetTexture(what) end
end

-- what: the texture of a missing buff, "?" on a red disc that fills the button when nothing is chosen,
-- nil for nothing.
function Blink.Set(round, what)
  round.missing = what
  Blink.Update(round)
end
