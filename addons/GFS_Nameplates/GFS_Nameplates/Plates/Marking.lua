-- Giving a plate its look, and Blizzard's back.

local _, ns = ...
local P = ns.Plate

local GAP, BarPart, ColorChevron, Factor, FindName = P.GAP, P.BarPart, P.ColorChevron, P.Factor, P.FindName
local GetChevron, HideChevrons, HideFullName = P.GetChevron, P.HideChevrons, P.HideFullName
local HideIcon, iconCaches, labels, LayoutChevron = P.HideIcon, P.iconCaches, P.labels, P.LayoutChevron
local marks, Method, NoticeOnce, QuestMarks = P.marks, P.Method, P.NoticeOnce, P.QuestMarks
local RaidIcon, Readable, RestoreBar, ScaleBar = P.RaidIcon, P.Readable, P.RestoreBar, P.ScaleBar
local SetOutline, ShowFullName, ShowIcon = P.SetOutline, P.ShowFullName, P.ShowIcon

local lastNameField -- the field name found on the last marked plate ("" = none found)

local function ApplyColor(fs, ...)
  fs:SetTextColor(...)
  if type(fs.SetVertexColor) == "function" then
    fs:SetVertexColor(...)
  end
end

local function SameColor(r1, g1, b1, r2, g2, b2)
  local function near(x, y)
    return type(x) == "number" and type(y) == "number" and math.abs(x - y) < 0.01
  end
  return near(r1, r2) and near(g1, g2) and near(b1, b2)
end

-- ReadColor returns the FontString's current colour as { r, g, b, a }, or nil.
local function ReadColor(fs)
  if type(fs.GetTextColor) ~= "function" then
    return nil
  end
  local ok, r, g, b, a = pcall(fs.GetTextColor, fs)
  r, g, b, a = Readable(r), Readable(g), Readable(b), Readable(a)
  if not ok or type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then
    return nil
  end
  return { r, g, b, type(a) == "number" and a or 1 }
end

-- Mark colours the plate's name and shows the chevron in style (Styles.lua). marks[uf]
-- remembers Blizzard's colour across style changes (member <-> friend), so leaving every
-- marked mode gives Blizzard's colour back, never one of ours; on a style change the sizes of
-- the previous style are given back first.
local function Mark(uf, style)
  local fs, field = FindName(uf)
  lastNameField = field or ""
  local m = marks[uf]
  if m and m.kind ~= style.kind then
    RestoreBar(uf)
  end
  if not m or m.fs ~= fs then
    m = { fs = fs }
    marks[uf] = m
  end
  m.kind = style.kind
  local r, g, b = style.r, style.g, style.b
  if fs then
    -- The colour to restore later is Blizzard's: a colour that is still the one we applied
    -- last is ours, not Blizzard's.
    local cur = ReadColor(fs)
    local mine = m.applied and cur and SameColor(cur[1], cur[2], cur[3], m.applied[1], m.applied[2], m.applied[3])
    if cur and not mine then
      m.orig = cur
    end
    m.applied = { r, g, b }
    ApplyColor(fs, r, g, b)
  elseif style.chevron or style.icon then
    NoticeOnce("noname", "name text not found on the nameplate (tried UnitFrame.name, .Name, .unitName): "
      .. "only the chevron is shown")
  end
  local anchor, lowAnchor = fs, nil
  if fs then
    -- Compact friendly NPCs: a second copy of the name where the faded health bar is (FollowBar).
    local low = style.low and BarPart(uf) or nil
    local shown
    shown, lowAnchor = ShowFullName(uf, fs, style.size, r, g, b, style.gap, style.level,
      style.subtitle, low)
    anchor = shown or fs
  end
  local rec = labels[uf]
  if rec then
    rec.keepLevel = style.keeplevel and true or nil
  end
  -- A quest hostile's kill / loot icons replace its chevron (QuestMarks.Show: nil when they
  -- cannot be shown, then the chevron is drawn).
  local questMarks = style.quest and QuestMarks.Show(uf, anchor, style) or nil
  if not questMarks then
    QuestMarks.Hide(uf)
  end
  local chevron = not questMarks and style.chevron and GetChevron(uf, style.single) or nil
  if chevron then
    chevron:ClearAllPoints()
    chevron:SetPoint("BOTTOM", anchor or uf, "TOP", 0, GAP)
    LayoutChevron(chevron, style.outlinesize, style.chevsize)
    ColorChevron(chevron, r, g, b)
    SetOutline(chevron, (style.outlinesize or 0) > 0)
    chevron:Show()
  end
  -- A pooled UnitFrame may carry the other shape from its previous plate.
  HideChevrons(uf, chevron)
  -- The service NPCs' icon, above the name like a chevron (never both).
  local top = chevron or questMarks or anchor or uf
  local lowTop = lowAnchor
  if not (style.icon and ShowIcon(uf, anchor, style.icon)) then
    HideIcon(uf)
  elseif lowAnchor and ShowIcon(uf, lowAnchor, style.icon, iconCaches.low) then
    Method(iconCaches.low[uf], "SetAlpha", 0) -- FollowBar shows it
    top, lowTop = iconCaches.high[uf], iconCaches.low[uf]
  else
    HideIcon(uf, true)
    top = iconCaches.high[uf]
  end
  -- Where the raid target icon of a bar-less plate goes: on top of all that (RaidIcon.Place,
  -- from Compact).
  RaidIcon.anchors[uf] = { high = top, low = lowTop }
  if style.scales then
    ScaleBar(uf, BarPart(uf), Factor("barsize"))
  elseif style.bar then
    -- Another friendly player's full plate: only the health bar (otherbarsize); compact plates
    -- are scaled by Compact.
    ScaleBar(uf, BarPart(uf), style.bar)
  end
end

-- Unmark hides the plate's chevron. With restore, a name we coloured gets back the colour it
-- had before; without it (the plate now shows another unit, which Blizzard has coloured or
-- will colour), the colour is left alone.
local function Unmark(uf, restore)
  RaidIcon.Hide(uf)
  HideChevrons(uf, nil)
  QuestMarks.Hide(uf)
  HideIcon(uf)
  HideFullName(uf)
  if marks[uf] then
    RestoreBar(uf)
  end
  local m = marks[uf]
  marks[uf] = nil
  if restore and m and m.fs and m.orig then
    local o = m.orig
    ApplyColor(m.fs, o[1], o[2], o[3], o[4])
  end
end

P.Mark = Mark
P.ReadColor = ReadColor
P.Unmark = Unmark
function P.LastNameField()
  return lastNameField
end
