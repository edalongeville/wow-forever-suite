-- The buttons on the world map, under the game's map pin button: one hides or shows the markers
-- there (ships, zeppelins, portals, personal markers), the one below it the flight masters. The
-- minimap is not concerned.
local _, ns = ...
local L = ns.L

local buttons = {}
local RING_X, RING_Y = 17, -16.5 -- the centre of the ring drawn by the border texture
local MEDIA = "Interface\\AddOns\\GFS_Map\\Media\\"

local BUTTONS = {
  -- key: the setting in settings.map that the button flips
  { key = "shown", y = -32, icon = MEDIA .. "compass", iconSize = 18, hide = "Hide markers", show = "Show markers" },
  { key = "flights", y = -64, icon = "Interface\\Minimap\\Tracking\\FlightMaster", iconSize = 20,
    hide = "Hide flight masters", show = "Show flight masters", layer = "flights" },
}

local function ShowTooltip(self)
  local def = self.def
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine(ns.TITLE, 1, 1, 1)
  GameTooltip:AddLine(L[ns.settings.map[def.key] and def.hide or def.show])
  GameTooltip:Show()
end

local function OnClick(self)
  local map = ns.settings.map
  map[self.def.key] = not map[self.def.key]
  if SOUNDKIT then ns.Try(PlaySound, SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON) end
  ns.SettingsChanged()
  ShowTooltip(self)
end

-- Shown on the maps that can have markers (the kinds ticked in the settings, never Azeroth); an
-- icon is greyed while its markers are hidden. A layer's button goes with the layer.
local function Update()
  local map = ns.settings.map
  local kind = ns.ShownMapKind()
  local allowed = not (kind == "world" or (kind and not map[kind]))
  for _, button in ipairs(buttons) do
    local def = button.def
    if allowed and (not def.layer or ns.settings.layers[def.layer].enabled) then
      button.icon:SetDesaturated(not map[def.key])
      button.icon:SetAlpha(map[def.key] and 1 or 0.5)
      button:Show()
    else
      button:Hide()
    end
  end
end
ns.onWorldMapUpdate[#ns.onWorldMapUpdate + 1] = Update

-- A round button like those around the minimap.
local function NewButton(anchor, def)
  local b = CreateFrame("Button", nil, anchor)
  b.def = def
  b:SetSize(32, 32)
  -- x = 3 and 32 apart, as the pin button the game puts at (3, 0) (Camelot/Blizzard_WorldMap.lua)
  b:SetPoint("TOPLEFT", anchor, "TOPLEFT", 3, def.y)
  b:SetFrameLevel((ns.Try(anchor.GetFrameLevel, anchor) or 0) + 3000) -- above the map's pins

  local background = b:CreateTexture(nil, "BACKGROUND")
  -- fills the whole inside of the ring, like the map pin button above it
  background:SetTexture(MEDIA .. "disc")
  background:SetVertexColor(0.04, 0.04, 0.04)
  background:SetSize(25, 25)
  background:SetPoint("CENTER", b, "TOPLEFT", RING_X, RING_Y)

  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetTexture(def.icon)
  b.icon:SetSize(def.iconSize, def.iconSize)
  b.icon:SetPoint("CENTER", b, "TOPLEFT", RING_X, RING_Y)

  local border = b:CreateTexture(nil, "OVERLAY")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  border:SetSize(54, 54)
  border:SetPoint("TOPLEFT")

  b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  b:SetScript("OnClick", OnClick)
  b:SetScript("OnEnter", ShowTooltip)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return b
end

function ns.BuildMapButton()
  local map = WorldMapFrame
  if buttons[1] or not map then return end
  local anchor = map.ScrollContainer or map
  for i, def in ipairs(BUTTONS) do buttons[i] = NewButton(anchor, def) end
  ns.mapButton, ns.flightButton = buttons[1], buttons[2]
  Update()
end
