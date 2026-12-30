-- The look of a health or power bar, like the game's own on the player's frame: darker at its left end, lighter
-- at its right one, with a thin shadow along the top and the bottom. It is laid out on the whole bar and cut
-- where the filled part ends, so it stays in place as the bar empties. The game does the cutting, so it works
-- with a health it hides.
local _, ns = ...
local Try = ns.Try

local Shade = {}
ns.Shade = Shade

local LEFT, RIGHT = 0.77, 1.2 -- how bright the ends are next to the middle, for a colour without measured ends
local TOP = { height = 2.5, alpha = 0.33 } -- the shadows: in units, and how dark at the very edge
local BOTTOM = { height = 2, alpha = 0.2 }

local function white(host, layer)
  local texture = host:CreateTexture(nil, layer)
  texture:SetColorTexture(1, 1, 1, 1)
  return texture
end

local function lit(colour, light)
  return { math.min(1, colour[1] * light), math.min(1, colour[2] * light), math.min(1, colour[3] * light) }
end

-- Left end, middle, right end. A colour may carry its own, as `ends`.
function Shade.Ends(colour)
  if colour.ends then return unpack(colour.ends) end
  return lit(colour, LEFT), colour, lit(colour, RIGHT)
end

local function solid(colour) return CreateColor(colour[1], colour[2], colour[3], 1) end

-- nil where the client cannot do it: the bar keeps its plain colour.
function Shade.Create(statusBar)
  return Try(function()
    local cut = CreateFrame("Frame", nil, statusBar)
    cut:SetClipsChildren(true) -- first: nothing may be drawn past the filled part
    cut:SetFrameLevel(statusBar:GetFrameLevel() + 1)
    cut:SetAllPoints(statusBar:GetStatusBarTexture())

    local left, right = white(cut, "ARTWORK"), white(cut, "ARTWORK") -- a gradient has two colours only
    left:SetPoint("TOPLEFT", statusBar, "TOPLEFT")
    left:SetPoint("BOTTOMRIGHT", statusBar, "BOTTOM")
    right:SetPoint("TOPLEFT", statusBar, "TOP")
    right:SetPoint("BOTTOMRIGHT", statusBar, "BOTTOMRIGHT")

    local top, bottom = white(cut, "OVERLAY"), white(cut, "OVERLAY")
    top:SetPoint("TOPLEFT", statusBar, "TOPLEFT")
    top:SetPoint("TOPRIGHT", statusBar, "TOPRIGHT")
    top:SetHeight(TOP.height)
    top:SetGradient("VERTICAL", CreateColor(0, 0, 0, 0), CreateColor(0, 0, 0, TOP.alpha))
    bottom:SetPoint("BOTTOMLEFT", statusBar, "BOTTOMLEFT")
    bottom:SetPoint("BOTTOMRIGHT", statusBar, "BOTTOMRIGHT")
    bottom:SetHeight(BOTTOM.height)
    bottom:SetGradient("VERTICAL", CreateColor(0, 0, 0, BOTTOM.alpha), CreateColor(0, 0, 0, 0))

    cut:Hide() -- until it has a colour
    return { cut = cut, left = left, right = right, top = top, bottom = bottom }
  end)
end

function Shade.Paint(shade, colour)
  if shade.colour == colour then return end
  shade.colour = colour
  local from, middle, to = Shade.Ends(colour)
  shade.cut:SetShown(Try(function()
    shade.left:SetGradient("HORIZONTAL", solid(from), solid(middle))
    shade.right:SetGradient("HORIZONTAL", solid(middle), solid(to))
    return true
  end) == true)
end
