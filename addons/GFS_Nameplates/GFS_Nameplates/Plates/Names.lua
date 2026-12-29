-- Our own name labels over Blizzard's.

local _, ns = ...
local Core = ns.Core
local P = ns.Plate

local SUBTITLE_GAP, ChosenFontObject, Field, FindName = P.SUBTITLE_GAP, P.ChosenFontObject, P.Field, P.FindName
local labels, Method, nameFails, NoticeOnce = P.labels, P.Method, P.nameFails, P.NoticeOnce
local Readable, Results = P.Readable, P.Results

-- ---------------------------------------------------------------------------------------
-- Full name: our own FontString over Blizzard's, so the name is never cut to the bar width.

-- Blizzard's name FontString lives on a pooled UnitFrame, so a name we faded travels to the
-- next unit (an enemy, say) unless it is given back. Earlier builds read the alpha to give back
-- with GetAlpha when the name was faded, and dropped the record of the fade whatever the
-- SetAlpha that gave it back did (Method swallows errors). A name that was ever faded
-- without being given back (one silent failure, or any path we never saw) was then read as
-- "originally 0" the next time and given back as 0: the name stayed invisible for good, even
-- on a plate refreshed as the target (enemies without a name, a third time).
-- So now:
--   * Blizzard's nameplate code never sets the name's alpha (Blizzard_NamePlates and
--     CompactUnitFrame, 12.1.5 UI source: only Show/Hide, SetText and colours), so a name
--     we do not cover is always given alpha 1, never a value read back;
--   * fadedNames remembers every name we faded until a SetAlpha(1) is known to have worked;
--   * every refresh of a plate ends with SyncName, which gives Blizzard's name alpha 1 unless
--     our own name covers it right now, whatever the records say (see Refresh).

-- baseFonts: name FontString ->{ path, size, flags } as Blizzard had set it, cached the first
-- time we read it (plates are recycled, so it is weak-keyed). Only used for our own name when
-- Blizzard's has no font object. Blizzard's name is never given a font with SetFont: that
-- would replace its font object, whose alphabet fallbacks draw Cyrillic, Korean and Chinese
-- names (an earlier build did, so those names showed as boxes, even on recycled plates).
local baseFonts = setmetatable({}, { __mode = "k" })

-- BaseFont returns { path, size, flags } of the name as Blizzard set it (cached the first
-- time), or nil when it cannot be read.
local function BaseFont(fs)
  if type(fs) ~= "table" or type(fs.GetFont) ~= "function" then
    return nil
  end
  local base = baseFonts[fs]
  if not base then
    local ok, path, size, flags = pcall(fs.GetFont, fs)
    path, size, flags = Readable(path), Readable(size), Readable(flags)
    if not ok or type(path) ~= "string" or type(size) ~= "number" then
      return nil
    end
    base = { path, size, flags }
    baseFonts[fs] = base
  end
  return base
end

-- fadedNames: Blizzard's name FontString -> true while we may have left it at alpha 0.
local fadedNames = setmetatable({}, { __mode = "k" })
local restoreFailures = 0 -- names whose SetAlpha(1) failed (retried later), for /gfsnameplates

-- FadeName fades Blizzard's name out under ours.
local function FadeName(fs)
  fadedNames[fs] = true
  Method(fs, "SetAlpha", 0)
end

-- RestoreName gives Blizzard's name alpha 1. It returns true when that is known to have
-- worked (the call did not fail, and the alpha reads 1 when it can be read); otherwise the name
-- stays in fadedNames, to be retried by the next SyncName or RefreshAll.
local function RestoreName(fs)
  if not Results(fs, "SetAlpha", 1) then
    restoreFailures = restoreFailures + 1
    NoticeOnce("restorefail", "could not give a nameplate name back (retried on the next refresh)")
    return false
  end
  local a = Method(fs, "GetAlpha")
  if type(a) == "number" and a < 0.99 then
    restoreFailures = restoreFailures + 1
    NoticeOnce("restorefail", "could not give a nameplate name back (retried on the next refresh)")
    return false
  end
  fadedNames[fs] = nil
  return true
end

-- HideFullName hides our name on the plate and gives Blizzard's its alpha back.
local function HideFullName(uf)
  local rec = labels[uf]
  if not rec then
    return
  end
  Method(rec.frame, "Hide")
  if rec.name then
    local fs = rec.name
    rec.name = nil
    RestoreName(fs)
  end
end

-- Covered returns true when our own name covers fs on the UnitFrame uf right now (then
-- Blizzard's name is meant to be faded).
local function Covered(uf, fs)
  local rec = labels[uf]
  return rec ~= nil and rec.name == fs
end

-- SyncName makes Blizzard's name on uf visible unless our own name covers it. It reads no
-- record of what was there before: alpha 1 is the only value Blizzard ever uses.
local function SyncName(uf)
  local fs = FindName(uf)
  if not fs or Covered(uf, fs) then
    return
  end
  local a = Method(fs, "GetAlpha")
  if fadedNames[fs] or (type(a) == "number" and a < 0.99) then
    RestoreName(fs)
  end
end

-- NameText returns the name text of fs, or nil when there is none, and true when the client
-- gives it as a secret value. A secret text cannot be compared (not even with ""), but
-- SetText, ".." and string.format take it, so it is drawn like any other name.
local function NameText(fs)
  local get = Field(fs, "GetText")
  if type(get) ~= "function" then
    return nil
  end
  local ok, text = pcall(get, fs)
  if not ok or type(text) ~= "string" then
    return nil
  end
  if Readable(text) == nil then
    return text, true
  end
  if text == "" then
    return nil
  end
  return text, false
end

-- TextWidth returns the width of one of our own labels' text at scale 1, in its own units
-- (GetUnboundedStringWidth, else GetStringWidth), or nil when it cannot be read (no such method,
-- an error, a secret or non-positive value).
local function TextWidth(l)
  for _, method in ipairs({ "GetUnboundedStringWidth", "GetStringWidth" }) do
    if type(Field(l, method)) == "function" then
      local w = Method(l, method)
      if type(w) == "number" and w > 0 then
        return w
      end
    end
  end
  return nil
end

-- FailReason says why our own name cannot be drawn over fs, or nil when it can.
local function FailReason(fs, text, font)
  if not text then
    return "name text missing or empty"
  elseif not font then
    return "name font unreadable"
  elseif type(CreateFrame) ~= "function" then
    return "no CreateFrame"
  elseif Method(fs, "IsShown") == false then
    return "Blizzard's name hidden"
  end
  return nil
end

-- FontOf returns the font of our labels over fs: a font object (the chosen one, else Blizzard's),
-- or { path, size, flags } when Blizzard's name has none, or nil; and whether it is a font object.
local function FontOf(fs)
  local object = ChosenFontObject() or Method(fs, "GetFontObject")
  if type(object) == "table" then
    return object, true
  end
  return BaseFont(fs), false
end

-- NewLabel returns the label rec[key], created on first use: one centred line, never wrapped.
local function NewLabel(rec, key)
  local label = rec[key]
  if not label then
    label = rec.frame:CreateFontString(nil, "OVERLAY")
    Method(label, "SetWordWrap", false)
    Method(label, "SetJustifyH", "CENTER")
    rec[key] = label
  end
  return label
end

-- LabelsOf returns the plate's labels record, its frame created on first use.
local function LabelsOf(uf)
  local rec = labels[uf]
  if not rec then
    local frame = CreateFrame("Frame", nil, uf)
    Method(frame, "SetAllPoints", uf)
    rec = { frame = frame }
    NewLabel(rec, "text")
    labels[uf] = rec
  end
  return rec
end

-- Dresser returns the function that gives a label of ours fs's font (see FontOf) and shadow, and the
-- colour r, g, b, and takes it off its place. The outline comes with the font.
local function Dresser(fs, font, isObject, r, g, b)
  local offset = Results(fs, "GetShadowOffset")
  local shadow = Results(fs, "GetShadowColor")
  local function numbers(t, n)
    for i = 1, n do
      if not t or type(t[i]) ~= "number" then
        return false
      end
    end
    return true
  end
  return function(label)
    if isObject then
      label:SetFontObject(font)
    else
      label:SetFont(font[1], font[2], font[3])
    end
    if numbers(offset, 2) then
      Method(label, "SetShadowOffset", offset[1], offset[2])
      if numbers(shadow, 3) then
        Method(label, "SetShadowColor", shadow[1], shadow[2], shadow[3],
          type(shadow[4]) == "number" and shadow[4] or 1)
      end
    end
    label:SetTextColor(r, g, b, 1)
    label:ClearAllPoints()
  end
end

-- Stack puts the labels of names (drawn over the same spot) with their bottom on base's bottom, y up,
-- or on top of sub when there is one, which then takes that place.
local function Stack(names, sub, base, y)
  if sub then
    sub:SetPoint("BOTTOM", base, "BOTTOM", 0, y)
  end
  for _, label in ipairs(names) do
    if sub then
      label:SetPoint("BOTTOM", sub, "TOP", 0, SUBTITLE_GAP)
    else
      label:SetPoint("BOTTOM", base, "BOTTOM", 0, y)
    end
  end
end

-- ShowLow draws the low copy of the name and subtitle, at alpha 0 (FollowBar shows it), with its
-- bottom on low's bottom; it returns the copy's name. Without low, the copy is hidden.
local function ShowLow(rec, low, dress, text, subtitle, y)
  if not low then
    rec.low = nil
    for _, key in ipairs({ "lowtext", "lowsub" }) do
      if rec[key] then
        Method(rec[key], "SetAlpha", 0)
        rec[key]:Hide()
      end
    end
    return nil
  end
  local name, sub = NewLabel(rec, "lowtext"), NewLabel(rec, "lowsub")
  dress(name)
  Method(name, "SetAlpha", 0)
  name:SetText(text)
  if subtitle then
    dress(sub)
    Method(sub, "SetAlpha", 0)
    sub:SetText(subtitle)
    sub:Show()
  else
    sub:Hide()
  end
  Stack({ name }, subtitle and sub, low, y)
  name:Show()
  rec.low = true
  return name
end

-- ShowFullName draws fs's text with our own FontString, in fs's font object (so the same
-- alphabets) scaled by size (its frame's scale), in r, g, b, anchored on fs's bottom centre and
-- free to grow both ways, moved up by gap (Core.NameOffset), and fades fs out. The name is
-- never cut, never shrunk and always on one line: it may be wider than the health bar. With a
-- level (Core.UnitLevel; compact plates only), the text is "<name> (<level>)"
-- (Core.NameWithLevel); FollowBar may then drop the suffix while the health bar is shown, with a
-- second FontString (rec.short, the name alone, created only for a level) drawn over the same
-- spot. Here the suffix is always shown (rec.short at alpha 0). Blizzard's text itself is never
-- changed. subtitle (a friendly NPC's "<subtitle>", a player's "<guild>") is a second line below the
-- name, where Blizzard's name was. With low (a region: the health bar of a compact friendly NPC
-- plate), a second copy of the name and subtitle (rec.lowtext, rec.lowsub) is drawn in the faded
-- health bar's place, at alpha 0: FollowBar then shows one copy or the other.
-- It returns our FontString (the chevron's anchor) and the low copy's name (nil without low), or
-- nil when the name stays Blizzard's (see FailReason).
local function ShowFullName(uf, fs, size, r, g, b, gap, level, subtitle, low)
  local plain, secret = NameText(fs)
  local text, suffixed = plain, false
  if plain and level then
    -- A secret text cannot be compared with the plain one: remember that it has the suffix.
    text, suffixed = Core.NameWithLevel(plain, level, secret), true
  end
  local font, isObject = FontOf(fs)
  local fail = FailReason(fs, text, font)
  nameFails[uf] = fail
  if fail then
    HideFullName(uf)
    return nil
  end
  local rec = LabelsOf(uf)
  if rec.name and rec.name ~= fs then
    HideFullName(uf) -- the plate's name FontString changed: give the old one back
  end
  if suffixed then
    NewLabel(rec, "short")
  end
  local dress = Dresser(fs, font, isObject, r, g, b)
  local names = { rec.text, rec.short }
  for _, label in ipairs(names) do
    dress(label)
  end
  rec.text:SetText(text)
  Method(rec.text, "SetAlpha", 1)
  if rec.short then
    rec.short:SetText(plain)
    Method(rec.short, "SetAlpha", 0)
  end
  -- FollowBar's texts: the name with the level (nil without a level) and the name alone.
  rec.full, rec.plain = suffixed and text or nil, plain
  if subtitle then
    dress(NewLabel(rec, "sub"))
    rec.sub:SetText(subtitle)
    Method(rec.sub, "SetAlpha", 1)
    rec.sub:Show()
  elseif rec.sub then
    rec.sub:Hide()
  end
  -- The frame's scale is always the chosen size (never a SetFont size: the font object and its
  -- fallbacks stay whole), never lowered to fit the bar.
  local scale = (type(size) == "number" and size > 0) and size or 1
  Method(rec.frame, "SetScale", scale)
  local y = Core.NameOffset(gap, scale) -- the gap is in the parent's units; our frame is scaled
  Stack(names, subtitle and rec.sub, fs, y)
  local lowName = ShowLow(rec, low, dress, text, subtitle, y)
  rec.name = fs
  FadeName(fs)
  rec.frame:Show()
  return rec.text, lowName
end

-- PendingNames returns how many names are in fadedNames (covered or waiting for a retry).
local function PendingNames()
  local n = 0
  for _ in pairs(fadedNames) do
    n = n + 1
  end
  return n
end

-- RestoreFadedNames gives alpha 1 back to every name still in fadedNames that our own name does
-- not cover (a failed SetAlpha(1) earlier, or a UnitFrame no longer on any plate).
local function RestoreFadedNames()
  local covered = {}
  for _, rec in pairs(labels) do
    if rec.name then
      covered[rec.name] = true
    end
  end
  local pending = {}
  for fs in pairs(fadedNames) do
    if not covered[fs] then
      pending[#pending + 1] = fs
    end
  end
  for _, fs in ipairs(pending) do
    RestoreName(fs)
  end
end

P.Covered = Covered
P.fadedNames = fadedNames
P.HideFullName = HideFullName
P.PendingNames = PendingNames
P.RestoreFadedNames = RestoreFadedNames
P.ShowFullName = ShowFullName
P.SyncName = SyncName
P.TextWidth = TextWidth
function P.RestoreFailures()
  return restoreFailures
end
