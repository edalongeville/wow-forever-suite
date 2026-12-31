-- The game's yellow boxes about its menu buttons ("You have unspent talent points"...) point at a button
-- of the row. While GameMenu.lua keeps the row away, they point at the "?" of the bar beside the chat.
--
-- The box stays the game's: only its place changes, by widget methods. Nothing is written in its table
-- nor in the menu's, whose code would then run with the addon's taint. So the arrow turned sideways is
-- the addon's own, and the game's is made see-through meanwhile.
local _, ns = ...
local Try = ns.Try

local MenuAlert = {}
ns.MenuAlert = MenuAlert

local WIDTH, DISTANCE = 226, 20 -- of the game's box; from what it points at (HelpTip.lua)
local hooked = {} -- boxes are used again by the game, for other subjects too
local arrow, moved -- the addon's arrow; the box it is on

local function Arrow()
  if arrow then return arrow end
  arrow = CreateFrame("Frame", nil, UIParent, "GlowBoxArrowTemplate")
  arrow:SetSize(61, 61)
  arrow.Arrow:ClearAllPoints()
  arrow.Arrow:SetPoint("CENTER")
  return arrow
end

-- Beside the button, on the side where there is room: above it, the box would leave the screen.
local function Beside(tip, button)
  local scale = tip:GetEffectiveScale()
  local right = button:GetRight() * button:GetEffectiveScale() + (DISTANCE + WIDTH) * scale
  local onRight = right <= UIParent:GetRight() * UIParent:GetEffectiveScale()
  local near, far, way = "LEFT", "RIGHT", 1
  if not onRight then near, far, way = "RIGHT", "LEFT", -1 end
  local a = Arrow()
  tip:ClearAllPoints()
  tip:SetPoint(near, button, far, way * DISTANCE, 0)
  a:SetParent(tip)
  a:ClearAllPoints()
  a:SetPoint("CENTER", tip, near, -way * 5, 0)
  SetClampedTextureRotation(a.Arrow, onRight and 90 or 270)
  SetClampedTextureRotation(a.Glow, onRight and 90 or 270)
  a.Glow:ClearAllPoints()
  a.Glow:SetPoint("CENTER", a.Arrow, "CENTER", -way * 4, 0)
  a:Show()
  tip.Arrow:SetAlpha(0)
  moved = tip
end

local function DropArrow(tip)
  if moved ~= tip then return end
  moved = nil
  arrow:Hide()
  tip.Arrow:SetAlpha(1)
end

-- Where the game had it: above the row's button. The game only places it again when its side changes.
local GAME = { { "BOTTOMLEFT", -35 }, { "BOTTOM", 0 }, { "BOTTOMRIGHT", 35 } } -- by HelpTip.Alignment
local function Back(tip)
  if moved ~= tip then return end
  DropArrow(tip)
  local point = GAME[tip.appliedAlignment] or GAME[2]
  tip:ClearAllPoints()
  tip:SetPoint(point[1], tip.relativeRegion, "TOP", point[2], DISTANCE)
end

local function Place(tip)
  if not tip.info or tip.info.system ~= "MicroButtons" then return end
  local button = ns.Buttons.menu
  if not ns.GameMenu.Away() or not button or not button:IsVisible() or not button:GetRight() then
    return Back(tip)
  end
  if moved == tip and select(2, tip:GetPoint(1)) == button then return end -- already there
  Beside(tip, button)
end

local function Each()
  for tip in HelpTip.framePool:EnumerateActive() do
    if not hooked[tip] and tip.info and tip.info.system == "MicroButtons" then
      hooked[tip] = true
      -- the game looks at the box's side at each frame while it is shown, and may move it
      hooksecurefunc(tip, "AnchorAndRotate", function(self) Try(Place, self) end)
      hooksecurefunc(tip, "Reset", function(self) Try(DropArrow, self) end) -- put away
    end
    Place(tip)
  end
end

function MenuAlert.Refresh() Try(Each) end

function MenuAlert.Start()
  if not HelpTip or not HelpTip.framePool then return end
  hooksecurefunc(HelpTip, "Show", MenuAlert.Refresh)
  MenuAlert.Refresh()
end
