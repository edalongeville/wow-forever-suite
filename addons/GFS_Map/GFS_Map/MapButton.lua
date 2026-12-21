-- The button on the world map that hides or shows the markers there (not those of the minimap).
local _, ns = ...
local L = ns.L

local button
local RING_X, RING_Y = 17, -16.5 -- the centre of the ring drawn by the border texture

local function ShowTooltip(self)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine(ns.TITLE, 1, 1, 1)
  GameTooltip:AddLine(ns.settings.map.shown and L["Hide markers"] or L["Show markers"])
  GameTooltip:Show()
end

local function OnClick(self)
  local map = ns.settings.map
  map.shown = not map.shown
  if SOUNDKIT then ns.Try(PlaySound, SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON) end
  ns.SettingsChanged()
  ShowTooltip(self)
end

-- Shown on the maps that can have markers (the kinds ticked in the settings, never Azeroth);
-- its icon is greyed while the markers are hidden.
local function Update()
  if not button then return end
  local map = ns.settings.map
  local kind = ns.ShownMapKind()
  if kind == "world" or (kind and not map[kind]) then
    button:Hide()
    return
  end
  button.icon:SetDesaturated(not map.shown)
  button.icon:SetAlpha(map.shown and 1 or 0.5)
  button:Show()
end
ns.onWorldMapUpdate[#ns.onWorldMapUpdate + 1] = Update

-- A round button like those around the minimap, in the top left corner of the map, right of the
-- game's map pin button.
function ns.BuildMapButton()
  local map = WorldMapFrame
  if button or not map then return end
  local anchor = map.ScrollContainer or map
  local b = CreateFrame("Button", nil, anchor)
  b:SetSize(32, 32)
  b:SetPoint("TOPLEFT", anchor, "TOPLEFT", 38, 0)
  b:SetFrameLevel((ns.Try(anchor.GetFrameLevel, anchor) or 0) + 3000) -- above the map's pins

  local background = b:CreateTexture(nil, "BACKGROUND")
  -- fills the whole inside of the ring, like the map pin button next to it
  background:SetTexture("Interface\\AddOns\\GFS_Map\\Media\\disc")
  background:SetVertexColor(0.04, 0.04, 0.04)
  background:SetSize(25, 25)
  background:SetPoint("CENTER", b, "TOPLEFT", RING_X, RING_Y)

  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetTexture("Interface\\AddOns\\GFS_Map\\Media\\compass")
  b.icon:SetSize(18, 18)
  b.icon:SetPoint("CENTER", b, "TOPLEFT", RING_X, RING_Y)

  local border = b:CreateTexture(nil, "OVERLAY")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  border:SetSize(54, 54)
  border:SetPoint("TOPLEFT")

  b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  b:SetScript("OnClick", OnClick)
  b:SetScript("OnEnter", ShowTooltip)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  button = b
  ns.mapButton = b
  Update()
end
