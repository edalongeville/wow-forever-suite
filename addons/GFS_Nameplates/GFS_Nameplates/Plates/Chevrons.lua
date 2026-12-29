-- The chevrons above the names, and the hand-over to the quest icons (QuestMarks.lua).

local _, ns = ...
local Core = ns.Core
local P = ns.Plate

local chevrons, Color, Factor, Method, NoticeOnce = P.chevrons, P.Color, P.Factor, P.Method, P.NoticeOnce
local singles = P.singles

-- Chevron geometry, in UI units at chevsize 1 (scaled by chevsize). Each "V" is the
-- anti-aliased white texture chevron.tga (64x32, coloured with SetVertexColor), V_WIDTH x
-- V_HEIGHT; the upper "V" is fully opaque, the lower one sits STEP below it at LOWER_ALPHA.
-- A texture scales smoothly, unlike rotated solid rectangles, which
-- looked pixelated when enlarged. Those rectangles (ARM) remain the fallback when the
-- texture cannot be loaded.
local CHEVRON_TEXTURE = "Interface\\AddOns\\GFS_Nameplates\\chevron.tga"
-- The rounded square behind the chevron previews of the options page (tinted grey).
local BACKDROP_TEXTURE = "Interface\\AddOns\\GFS_Nameplates\\backdrop.tga"
-- The black outline: OUTLINE_DIRS black copies of each "V" (same texture), each moved by the thickness in
-- one of eight directions (the diagonals scaled to the same distance), drawn below the "V". The
-- thickness is OUTLINE_UNIT * the section's factor (memberoutlinesize for members, friends and
-- guildmates, hostileoutlinesize: 1 to 5, default 2) * the chevron size, so the outline
-- grows with the chevron. The fallback rectangles (texture not found) have no outline.
local OUTLINE_UNIT = 0.1875
local OUTLINE_DIRS = {
  { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 },
  { 0.7071, 0.7071 }, { -0.7071, 0.7071 }, { 0.7071, -0.7071 }, { -0.7071, -0.7071 },
}
local V_WIDTH = 10
local V_HEIGHT = 5
local STEP = 4
local LOWER_ALPHA = 0.5
local GAP = 2 -- between the top of the name and the bottom of the chevron
local SUBTITLE_GAP = 1 -- between the top of a friendly NPC's subtitle and the bottom of its name
local CHEVRON_WIDTH = V_WIDTH
local CHEVRON_HEIGHT = V_HEIGHT + STEP
-- The hostiles' chevron is a single "V" (the upper one of the double chevron, fully opaque), as
-- tall as one "V".
local SINGLE_HEIGHT = V_HEIGHT
-- The fallback rectangles' arm length, thickness and angle.
local ARM = { LENGTH = 6, THICKNESS = 1.5, ANGLE = 40 }

-- LayoutArm sizes and places one arm of a "V" (fallback drawing) for the size factor f.
local function LayoutArm(frame, tex, f)
  local a = math.rad(ARM.ANGLE)
  local length = ARM.LENGTH * f
  tex:SetSize(length, ARM.THICKNESS * f)
  tex:ClearAllPoints()
  local cx = tex.side * (length / 2) * math.cos(a)
  local cy = tex.baseY * f + (length / 2) * math.sin(a)
  tex:SetPoint("CENTER", frame, "BOTTOM", cx, cy)
  if type(tex.SetRotation) == "function" then
    tex:SetRotation(tex.side * a)
  end
end

-- LayoutChevron (re)sizes the whole chevron for the saved size factor sizeKind (chevsize or
-- hostilechevsize) and outline thickness; a no-op when unchanged.
-- The GAP above the name is not scaled (it is the frame's anchor offset).
local function LayoutChevron(frame, thickness, sizeKind)
  local f = Factor(sizeKind or (frame.single and "hostilechevsize" or "chevsize"))
  if frame.factor == f and frame.thickness == thickness then
    return
  end
  frame.factor, frame.thickness = f, thickness
  frame:SetSize(CHEVRON_WIDTH * f, (frame.single and SINGLE_HEIGHT or CHEVRON_HEIGHT) * f)
  for _, tex in ipairs(frame.vs) do
    tex:SetSize(V_WIDTH * f, V_HEIGHT * f)
    tex:ClearAllPoints()
    tex:SetPoint("BOTTOM", frame, "BOTTOM", 0, tex.baseY * f)
  end
  local offset = OUTLINE_UNIT * (thickness or Core.DEFAULT_FACTOR) * f
  for _, outline in ipairs(frame.outlines) do
    outline:SetSize(V_WIDTH * f, V_HEIGHT * f)
    outline:ClearAllPoints()
    outline:SetPoint("CENTER", outline.owner, "CENTER", outline.dx * offset, outline.dy * offset)
  end
  for _, tex in ipairs(frame.arms) do
    LayoutArm(frame, tex, f)
  end
end

-- AddV adds one textured "V" whose bottom is baseY above the frame's bottom. It returns false
-- (and adds nothing) when the client cannot load the texture.
local function AddV(frame, baseY, alpha)
  local tex = frame:CreateTexture(nil, "OVERLAY")
  local ok, loaded = pcall(tex.SetTexture, tex, CHEVRON_TEXTURE)
  if not ok or loaded == false then
    Method(tex, "Hide")
    return false
  end
  -- Free positioning and bilinear filtering: smooth at every size.
  Method(tex, "SetSnapToPixelGrid", false)
  Method(tex, "SetTexelSnappingBias", 0)
  tex.baseY, tex.baseAlpha = baseY, alpha
  tex:SetAlpha(alpha)
  frame.vs[#frame.vs + 1] = tex
  return true
end

-- AddOutlines adds, below each "V" of the frame, its black copies (same alpha), hidden until
-- SetOutline. If the texture cannot be loaded there is no outline (the "V"s have already said so).
local function AddOutlines(frame)
  for _, tex in ipairs(frame.vs) do
    for _, dir in ipairs(OUTLINE_DIRS) do
      local outline = frame:CreateTexture(nil, "ARTWORK")
      outline:SetTexture(CHEVRON_TEXTURE)
      Method(outline, "SetSnapToPixelGrid", false)
      Method(outline, "SetTexelSnappingBias", 0)
      outline.owner, outline.dx, outline.dy = tex, dir[1], dir[2]
      outline:SetVertexColor(0, 0, 0, 1)
      outline:SetAlpha(tex.baseAlpha)
      outline:Hide()
      frame.outlines[#frame.outlines + 1] = outline
    end
  end
end

-- SetOutline shows or hides the black outline of a chevron frame.
local function SetOutline(frame, on)
  for _, outline in ipairs(frame.outlines) do
    if on then
      outline:Show()
    else
      outline:Hide()
    end
  end
end

-- AddArm adds one arm of a "V" (fallback drawing) whose bottom point is baseY pixels above the
-- frame's bottom centre. side is -1 (left arm) or 1 (right arm).
local function AddArm(frame, side, baseY, alpha)
  local tex = frame:CreateTexture(nil, "OVERLAY")
  tex.side, tex.baseY = side, baseY
  tex:SetAlpha(alpha)
  frame.arms[#frame.arms + 1] = tex
end

local function ColorChevron(frame, r, g, b)
  for _, tex in ipairs(frame.vs) do
    tex:SetVertexColor(r, g, b, 1)
  end
  for _, tex in ipairs(frame.arms) do
    tex:SetColorTexture(r, g, b, 1)
  end
end

-- NewChevron creates a chevron frame and GetChevron returns the plate's, creating it on first use: the double chevron
-- of members, friends and guildmates, or with single the hostiles' single "V". It is a child of
-- the plate's UnitFrame, so it fades and hides with the plate.
local function NewChevron(uf, single)
  if type(CreateFrame) ~= "function" then
    return nil
  end
  local frame = CreateFrame("Frame", nil, uf)
  frame.vs, frame.arms, frame.outlines = {}, {}, {}
  frame.single = single and true or false
  local drawn
  if single then
    drawn = AddV(frame, 0, 1)
  else
    drawn = AddV(frame, STEP, 1) and AddV(frame, 0, LOWER_ALPHA)
  end
  if drawn then
    AddOutlines(frame)
  else
    frame.vs = {}
    NoticeOnce("notexture", "chevron texture not found (restart the game after an update): drawing a simpler chevron")
    local bottom = ARM.THICKNESS / 2
    if single then
      AddArm(frame, -1, bottom, 1)
      AddArm(frame, 1, bottom, 1)
    else
      AddArm(frame, -1, bottom + STEP, 1)
      AddArm(frame, 1, bottom + STEP, 1)
      AddArm(frame, -1, bottom, LOWER_ALPHA)
      AddArm(frame, 1, bottom, LOWER_ALPHA)
    end
  end
  LayoutChevron(frame)
  frame:Hide()
  return frame
end

local function GetChevron(uf, single)
  local cache = single and singles or chevrons
  if not cache[uf] then
    cache[uf] = NewChevron(uf, single)
  end
  return cache[uf]
end

-- HideChevrons hides the plate's chevrons, except keep (the one a style shows, or nil).
local function HideChevrons(uf, keep)
  for _, cache in ipairs({ chevrons, singles }) do
    local frame = cache[uf]
    if frame and frame ~= keep then
      frame:Hide()
    end
  end
end

-- ---------------------------------------------------------------------------------------
-- Quest hostiles' icons (QuestMarks.lua): the module gets what it needs from this file here.
local QuestMarks = ns.QuestMarks
QuestMarks.Setup({
  Factor = Factor,
  Method = Method,
  NoticeOnce = NoticeOnce,
  HostileColor = function() return Color("hostilecolor") end,
  PartyColor = function() return Color("partyquestcolor") end,
  OUTLINE_DIRS = OUTLINE_DIRS,
  OUTLINE_UNIT = OUTLINE_UNIT,
  GAP = GAP,
})

P.BACKDROP_TEXTURE = BACKDROP_TEXTURE
P.CHEVRON_HEIGHT = CHEVRON_HEIGHT
P.CHEVRON_TEXTURE = CHEVRON_TEXTURE
P.GAP = GAP
P.LOWER_ALPHA = LOWER_ALPHA
P.OUTLINE_DIRS = OUTLINE_DIRS
P.OUTLINE_UNIT = OUTLINE_UNIT
P.SINGLE_HEIGHT = SINGLE_HEIGHT
P.STEP = STEP
P.SUBTITLE_GAP = SUBTITLE_GAP
P.V_HEIGHT = V_HEIGHT
P.V_WIDTH = V_WIDTH
P.ColorChevron = ColorChevron
P.GetChevron = GetChevron
P.HideChevrons = HideChevrons
P.LayoutChevron = LayoutChevron
P.NewChevron = NewChevron
P.QuestMarks = QuestMarks
P.SetOutline = SetOutline
