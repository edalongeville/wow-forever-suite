-- Enemy totem icons (#33): above the plate of a totem you can attack, the icon of its spell. Off by
-- default. Loaded after Focus.lua, so that the focus marker stacks above the icon.
local _, ns = ...
local Core = ns.Core

local P = ns.Plate
local Enabled, Factor, FindName, Flag, Method = P.Enabled, P.Factor, P.FindName, P.Flag, P.Method
local ICON_SIZE = 12 -- UI units at totemiconsize 1
-- UnitFrame -> its icon frame.
local icons = P.iconCaches.totem

local function Hide(uf)
  if icons[uf] then
    icons[uf]:Hide()
  end
end

local function Show(uf, texture)
  local frame = icons[uf]
  if not frame then
    frame = CreateFrame("Frame", nil, uf)
    frame.tex = frame:CreateTexture(nil, "OVERLAY")
    Method(frame.tex, "SetAllPoints", frame)
    icons[uf] = frame
  end
  frame.tex:SetTexture(texture)
  local size = ICON_SIZE * Factor("totemiconsize")
  frame:SetSize(size, size)
  local raid = P.RaidIcon.high[uf]
  local anchors = P.RaidIcon.anchors[uf]
  local rec = P.labels[uf]
  local anchor = raid and raid.drawn and Method(raid, "IsShown") and raid
    or anchors and anchors.high or rec and rec.name and rec.text or FindName(uf)
  frame:ClearAllPoints()
  frame:SetPoint("BOTTOM", anchor or uf, "TOP", 0, P.GAP)
  frame:Show()
end

local afterPlate = P.AfterPlate
function P.AfterPlate(uf, unit)
  local texture = unit and Enabled() and Flag("totemicons") and Core.TotemIcon(P.unitAPI, unit)
  if texture then
    Show(uf, texture)
  else
    Hide(uf)
  end
  afterPlate(uf, unit)
end
