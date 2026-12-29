-- The column of round buttons in the top left corner of the world map, shared by the suite's addons
-- that put something on it: each adds its own, the column keeps them in order and side by side.
-- MIT licence, like the suite (also in an addon under another licence).
--
-- The source is shared/MapBar.lua at the root of the repository; every addon that uses it ships its
-- own identical copy (tools/check.sh compares them), so each works alone. In game the newest copy
-- loaded serves them all: raise VERSION with every change, and keep Add's and Update's meaning.
--
-- GFS_MapBar:Add(def) returns the button, or nil without a world map. def = {
--   id        = unique name,
--   order     = place in the column: 10 transports and other places, 20 flight masters, 30 quests,
--   icon, iconSize = texture path, or atlas = name of a game atlas,
--   title, hide, show = the addon's name, and what a click does when shown / hidden (the tooltip),
--   IsOn()    = is what it controls shown?  Toggle() = the click,
--   Visible() = is there anything to control on the map shown? }
-- GFS_MapBar:Update() after one of these answers changed.
local ADDON = ...
local VERSION = 2

local Bar = _G.GFS_MapBar
if Bar and Bar.version >= VERSION then return end
Bar = Bar or { buttons = {} }
Bar.version = VERSION
_G.GFS_MapBar = Bar

local DISC = "Interface\\AddOns\\" .. ADDON .. "\\Media\\disc"
local RING_X, RING_Y = 17, -16.5 -- the centre of the ring drawn by the border texture
-- 32 apart, under the pin button the game puts at (3, 0) (Camelot/Blizzard_WorldMap.lua)
local LEFT, STEP = 3, 32

local function ShowTooltip(button)
  local def = button.def
  GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
  -- the first line is the large one: what a click does, then whose button it is
  GameTooltip:AddLine(def.IsOn() and def.hide or def.show, 1, 0.82, 0)
  GameTooltip:AddLine(def.title, 1, 1, 1)
  GameTooltip:Show()
end

local function OnClick(button)
  button.def.Toggle()
  if SOUNDKIT then PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON) end
  Bar:Update()
  ShowTooltip(button)
end

-- A round button like those around the minimap.
local function NewButton(anchor, def)
  local b = CreateFrame("Button", nil, anchor)
  b.def, b.anchor = def, anchor
  b:SetSize(32, 32)
  b:SetFrameLevel((anchor.GetFrameLevel and anchor:GetFrameLevel() or 0) + 3000) -- above the map's pins

  local background = b:CreateTexture(nil, "BACKGROUND")
  background:SetTexture(DISC)
  background:SetVertexColor(0.04, 0.04, 0.04)
  background:SetSize(25, 25)
  background:SetPoint("CENTER", b, "TOPLEFT", RING_X, RING_Y)

  b.icon = b:CreateTexture(nil, "ARTWORK")
  if def.atlas then b.icon:SetAtlas(def.atlas) else b.icon:SetTexture(def.icon) end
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

function Bar:Add(def)
  local map = _G.WorldMapFrame
  if not map then return nil end
  for _, b in ipairs(self.buttons) do
    if b.def.id == def.id then return b end
  end
  local button = NewButton(map.ScrollContainer or map, def)
  table.insert(self.buttons, button)
  table.sort(self.buttons, function(a, b) return a.def.order < b.def.order end)
  self:Update()
  return button
end

-- The visible buttons, one under the other without a hole; greyed while what they control is hidden.
function Bar:Update()
  local place = 0
  for _, b in ipairs(self.buttons) do
    if b.def.Visible() then
      place = place + 1
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", b.anchor, "TOPLEFT", LEFT, -STEP * place)
      local on = b.def.IsOn()
      b.icon:SetDesaturated(not on)
      b.icon:SetAlpha(on and 1 or 0.5)
      b:Show()
    else
      b:Hide()
    end
  end
end
