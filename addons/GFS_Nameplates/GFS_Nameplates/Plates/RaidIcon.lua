-- The raid target icon above the name.

local _, ns = ...
local Core = ns.Core
local P = ns.Plate

local GAP, DriveAlpha, Field, FindName = P.GAP, P.DriveAlpha, P.Field, P.FindName
local FullHealthAlpha, iconCaches, labels, Method = P.FullHealthAlpha, P.iconCaches, P.labels, P.Method
local NoticeOnce, RaidIcon, unitAPI = P.NoticeOnce, P.RaidIcon, P.unitAPI

-- ---------------------------------------------------------------------------------------
-- Raid target icon above the name
--
-- Blizzard draws the raid target icon (RaidTargetFrame) beside the health bar, so a plate without
-- a bar (a compact plate, a friendly NPC such as an escort quest's) never showed it: compact mode
-- fades it with the rest. On every plate this addon draws (Mark, Compact), our own copy sits
-- centred GAP above the topmost of the name, the chevron or quest icons and the service icon, and
-- Blizzard's is faded (alpha 0, given back with RaidIcon.Hide), so it is never shown twice.

RaidIcon.SIZE = 16

-- RaidIcon.Get returns the plate's icon frame of cache (RaidIcon.high or RaidIcon.low), creating
-- it on first use; nil without CreateFrame or when the texture cannot be loaded.
function RaidIcon.Get(uf, cache)
  local frame = cache[uf]
  if frame then
    return frame
  end
  if type(CreateFrame) ~= "function" then
    return nil
  end
  frame = CreateFrame("Frame", nil, uf)
  frame.tex = frame:CreateTexture(nil, "OVERLAY")
  local ok, loaded = pcall(frame.tex.SetTexture, frame.tex, Core.RAID_TARGET_TEXTURE)
  frame:Hide()
  if not ok or loaded == false then
    NoticeOnce("noraidicons", "raid target icons not found: Blizzard's are left as they are")
    return nil
  end
  Method(frame.tex, "SetAllPoints", frame)
  cache[uf] = frame
  return frame
end

-- RaidIcon.Draw sets tex to unit's raid target icon. It returns "drawn", "none" (no mark) or
-- "cannot" (a mark this client keeps secret and cannot draw from). A secret index (seen in game)
-- is never compared: it is only handed to SetSpriteSheetCell, which accepts it.
function RaidIcon.Draw(tex, unit)
  local ok, index = pcall(unitAPI.GetRaidTargetIndex, unit)
  if not ok then
    return "none"
  end
  if type(unitAPI.issecretvalue) == "function" and unitAPI.issecretvalue(index) then
    local set = Field(tex, "SetSpriteSheetCell")
    return type(set) == "function" and pcall(set, tex, index, 4, 4) and "drawn" or "cannot"
  end
  local left, right, top, bottom = Core.RaidTargetCoords(index)
  if not left then
    return "none"
  end
  Method(tex, "SetTexCoord", left, right, top, bottom)
  return "drawn"
end

-- RaidIcon.Hide hides our icon on the plate.
function RaidIcon.Hide(uf)
  if RaidIcon.high[uf] then
    RaidIcon.high[uf]:Hide()
  end
end

-- RaidIcon.Place draws unit's mark above the name of a compact plate (RaidIcon.anchors, the low
-- copy of a friendly NPC's name when it has one: the one shown without the bar). It returns true
-- when ours can stand in for Blizzard's icon, which then follows the health bar (HealthBarParts);
-- false when Blizzard's must stay as it is. RaidIcon.Follow then sets its alpha.
function RaidIcon.Place(uf, unit)
  local anchors = RaidIcon.anchors[uf]
  local anchor = anchors and (anchors.low or anchors.high)
  local frame = anchor and RaidIcon.Get(uf, RaidIcon.high)
  if not frame then
    RaidIcon.Hide(uf)
    return false
  end
  local drawn = RaidIcon.Draw(frame.tex, unit)
  frame.drawn = drawn == "drawn"
  if drawn ~= "drawn" then
    frame:Hide()
    return drawn == "none"
  end
  frame:SetSize(RaidIcon.SIZE, RaidIcon.SIZE)
  frame:ClearAllPoints()
  frame:SetPoint("BOTTOM", anchor, "TOP", 0, GAP)
  frame:Show()
  return true
end

-- RaidIcon.Follow shows our icon exactly while the health bar is hidden: the opposite of the
-- bar's alpha with the health curve (applied, never compared), else from hurt.
function RaidIcon.Follow(uf, unit, curve, barDriven, hurt)
  local frame = RaidIcon.high[uf]
  if not frame or not frame.drawn then
    return
  end
  if curve and barDriven then
    local ok, full = FullHealthAlpha(unit)
    if ok and DriveAlpha(frame, full) then
      return
    end
  end
  Method(frame, "SetAlpha", hurt and 0 or 1)
end

-- TopOf returns the topmost thing drawn above the plate's name, for a mark to sit on: the raid icon
-- when ours shows, with totem the totem icon (Totems.lua), else the chevron, icon or name of a plate we
-- draw, else the plate's name (ours or Blizzard's), else the UnitFrame.
local function TopOf(uf, totem)
  local raid = RaidIcon.high[uf]
  if raid and raid.drawn and Method(raid, "IsShown") then
    return raid
  end
  local icon = totem and iconCaches.totem[uf]
  if icon and Method(icon, "IsShown") then
    return icon
  end
  local anchors = RaidIcon.anchors[uf]
  if anchors and anchors.high then
    return anchors.high
  end
  local rec = labels[uf]
  return rec and rec.name and rec.text or FindName(uf) or uf
end

P.TopOf = TopOf
