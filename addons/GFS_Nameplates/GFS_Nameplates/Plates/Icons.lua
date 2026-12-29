-- The service NPCs' icon above their name.

local _, ns = ...
local Core = ns.Core
local P = ns.Plate

local GAP, Factor, iconCaches, Method, unitAPI = P.GAP, P.Factor, P.iconCaches, P.Method, P.unitAPI

-- ---------------------------------------------------------------------------------------
-- Service NPC icon: one texture in its own frame, a child of the plate's UnitFrame (it fades
-- and hides with the plate), ICON_SIZE x ICON_SIZE UI units at npciconsize 1. The picture is the
-- client's own cursor icon for the unit (Core.CursorIcon).

local ICON_SIZE = 6

-- GetIcon returns the plate's icon frame, creating it on first use (nil without CreateFrame).
local function GetIcon(uf, cache)
  cache = cache or iconCaches.high
  local frame = cache[uf]
  if frame then
    return frame
  end
  if type(CreateFrame) ~= "function" then
    return nil
  end
  frame = CreateFrame("Frame", nil, uf)
  frame.tex = frame:CreateTexture(nil, "OVERLAY")
  Method(frame.tex, "SetAllPoints", frame)
  frame:Hide()
  cache[uf] = frame
  return frame
end

-- The hidden texture Core.ServiceLookup asks the cursor icon on (created on first use, never
-- shown).
local cursorProbe
function unitAPI.GetCursorProbe()
  if cursorProbe == nil and type(CreateFrame) == "function" then
    local frame = CreateFrame("Frame")
    frame:Hide()
    cursorProbe = frame:CreateTexture()
  end
  return cursorProbe
end

-- ShowIcon shows unit's cursor icon on the plate, its bottom GAP above anchor (else above uf), at
-- alpha 1. It returns false (and hides the icon) when the client gives no icon for unit. cache is
-- iconCaches.high (default) or iconCaches.low.
local function ShowIcon(uf, anchor, unit, cache)
  local frame = GetIcon(uf, cache)
  if not frame then
    return false
  end
  if not Core.CursorIcon(unitAPI, frame.tex, unit) then
    frame.unit = nil
    frame:Hide()
    return false
  end
  local size = ICON_SIZE * Factor("npciconsize")
  frame:SetSize(size, size)
  -- The opacity (npciconalpha) goes on the texture: the frame's own alpha picks the copy of the name
  -- shown (FollowBar), and the two multiply.
  Method(frame.tex, "SetAlpha", Factor("npciconalpha"))
  frame:ClearAllPoints()
  frame:SetPoint("BOTTOM", anchor or uf, "TOP", 0, GAP)
  frame.unit = unit
  Method(frame, "SetAlpha", 1)
  frame:Show()
  return true
end

-- HideIcon hides the plate's icon; with lowOnly, only the low copy's.
local function HideIcon(uf, lowOnly)
  for _, cache in ipairs(lowOnly and { iconCaches.low } or { iconCaches.high, iconCaches.low }) do
    local frame = cache[uf]
    if frame then
      frame.unit = nil
      frame:Hide()
    end
  end
end

P.HideIcon = HideIcon
P.ShowIcon = ShowIcon
