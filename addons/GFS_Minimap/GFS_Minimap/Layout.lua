-- Moves the game's own minimap widgets. The game puts them back on Edit Mode changes, so this runs
-- again after it (secure hooks). It never writes a field on, nor calls a layout method of, a game
-- frame: that would taint Edit Mode, and with it the action bars.
local _, ns = ...
local G, Try, Read = ns.Geometry, ns.Try, ns.Read

local Layout = {}
ns.Layout = Layout

local BAR_ATLAS = "ui-hud-minimap-header-button"
local NORTH = "Interface\\AddOns\\GFS_Minimap\\Media\\north" -- made by tools/make_north.py
local under = false
local gameWidth, gameHeight -- the frame's size as the game computed it
local clockPlate            -- the clock's background, created with it
local waiting = false       -- a resize refused in combat

local function place(frame, point, relativeTo, relativePoint, x, y)
  frame:ClearAllPoints()
  frame:SetPoint(point, relativeTo, relativePoint, x, y)
end

-- The game's bar art stretched without deforming its corners.
local function slice(texture, margin)
  texture:SetAllPoints()
  Try(texture.SetTextureSliceMargins, texture, margin, margin, margin, margin)
end

local function sliceBar()
  local button = MinimapCluster.ZoneTextButton
  slice(button.StateTexture, 8)
  slice(button.AddTexture, 8)
end

local function mapScale()
  return Read(MinimapCluster.MinimapContainer.GetScale, MinimapCluster.MinimapContainer) or 1
end

local function compute()
  return G.Compute(mapScale(), under)
end

-- The game's north pointer sticks out of the ring. North is always up on a fixed map: the game's own
-- ring without the pointer, at the size the game draws it under the pointer of a rotating map. On a
-- rotating map that ring is already there, and the texture above it is only the pointer, which the
-- game rotates around the map's centre: ours points inwards instead, and is rotated the same way.
local function northMarker()
  local compass = MinimapCompassTexture
  if Read(C_CVar.GetCVarBool, "rotateMinimap") then
    compass:SetTexture(NORTH)
    compass:SetTexCoord(0, 1, 0, 1) -- the game's atlas left its own
    compass:SetSize(G.NORTH_SIZE, G.NORTH_SIZE)
    return
  end
  local info = Try(C_Texture.GetAtlasInfo, "UI-HUD-Minimap-Frame-Pointer")
  if not info or not Try(C_Texture.GetAtlasInfo, "UI-HUD-Minimap-Frame-Circle") then return end
  compass:SetAtlas("UI-HUD-Minimap-Frame-Circle")
  compass:SetSize(info.width, info.height)
end

local function resize(geometry)
  local cluster = MinimapCluster
  -- an action bar snapped to the minimap makes the frame protected: not resized in combat
  if InCombatLockdown() and cluster:IsProtected() then
    waiting = true
    return
  end
  waiting = false
  if ns.db.tight then
    cluster:SetSize(geometry.width, geometry.height)
  elseif gameWidth then
    cluster:SetSize(gameWidth, gameHeight)
  end
end

local function placeMail()
  local g = compute()
  place(MinimapCluster.IndicatorFrame, "TOPLEFT", MinimapCluster, "TOP", g.mailX, g.mailY)
  MinimapCluster.IndicatorFrame:SetFrameLevel(12) -- over the ring, like the day and night disc
end

-- The eye, a little further out than the game puts it, unless the player moved it in Edit Mode. Its
-- SetPoint is Edit Mode's, which writes on frames: the plain widget methods are the "Base" ones.
local function placeEye()
  local eye = _G.QueueStatusButton
  if not eye or not eye.SetPointBase or not Try(eye.IsInDefaultPosition, eye) then return end
  local scale = mapScale() / (Read(eye.GetScale, eye) or 1)
  eye:ClearAllPointsBase()
  eye:SetPointBase("CENTER", Minimap, "CENTER", G.EYE_X * scale, G.EYE_Y * scale)
end

function Layout.PlaceClock()
  local clock = _G.TimeManagerClockButton
  if not clock then return end
  if not clockPlate then
    clockPlate = clock:CreateTexture(nil, "BACKGROUND")
    clockPlate:SetAtlas(BAR_ATLAS)
    slice(clockPlate, 7)
    place(TimeManagerClockTicker, "CENTER", clock, "CENTER", 0, 0)
    TimeManagerClockTicker:SetFontObject("GameFontHighlightMedium")
    if _G.TimeManager_ToggleTimeFormat then hooksecurefunc("TimeManager_ToggleTimeFormat", Layout.PlaceClock) end
  end
  local eye = _G.QueueStatusButton
  local width = Read(C_CVar.GetCVarBool, "timeMgrUseMilitaryTime") and G.CLOCK_WIDTH or G.CLOCK_WIDTH_12H
  local x, y = G.Clock(mapScale(), eye and Read(eye.GetScale, eye), width)
  clock:SetSize(width, G.CLOCK_HEIGHT)
  place(clock, "CENTER", Minimap, "BOTTOM", x, y)
  local coords = MinimapCluster.MinimapContainer.PlayerCoords
  if coords then
    place(coords, "LEFT", clock, "RIGHT", G.COORDS_GAP / mapScale(), 0)
    coords.CoordText:SetJustifyH("LEFT")
  end
end

function Layout.Apply()
  local cluster = MinimapCluster
  local scale = mapScale()
  local g = compute()
  local bar = cluster.ZoneTextButton
  bar:SetSize(g.barWidth, G.BAR_HEIGHT)
  place(bar, "TOP", cluster, "TOP", 0, g.barTop)
  sliceBar()
  northMarker()
  ns.ZoneText.SetWidth(g.barWidth - 2 * G.TEXT_PADDING)
  -- by its centre, which is the map's; offsets are in the moved frame's own scale
  place(cluster.MinimapContainer, "CENTER", cluster, "TOP", 0, g.mapCenter / scale)
  -- the game gives the disc the opposite of the map's scale: its offsets are in the frame's units
  if cluster.DielFrame then
    place(cluster.DielFrame, "CENTER", cluster, "TOP", g.moonX, g.moonY)
    cluster.DielFrame:SetFrameLevel(12) -- over the bar (10) and the ring
  end
  place(cluster.Tracking, "CENTER", cluster, "TOP", g.trackingX, g.buttonY)
  place(GameTimeFrame, "CENTER", cluster, "TOP", g.calendarX, g.buttonY)
  if under then
    place(AddonCompartmentFrame, "BOTTOM", GameTimeFrame, "TOP", 0, -1)
  else
    place(AddonCompartmentFrame, "TOP", GameTimeFrame, "BOTTOM", 0, 1)
  end
  placeMail()
  Layout.PlaceClock()
  placeEye()
  ns.Buttons.Arrange(g)
  ns.ZoneText.Update()
  resize(g)
end

function Layout.CombatEnded()
  if waiting then resize(compute()) end
end

function Layout.Build()
  local cluster = MinimapCluster
  ns.ZoneText.Build(cluster.ZoneTextButton)
  under = Try(function()
    return cluster:GetSettingValueBool(Enum.EditModeMinimapSetting.HeaderUnderneath)
  end) or false
  gameWidth, gameHeight = Read(cluster.GetSize, cluster)
  hooksecurefunc(cluster, "SetHeaderUnderneath", function(_, value)
    under = value and true or false
    Layout.Apply()
  end)
  hooksecurefunc(cluster, "Layout", function()
    gameWidth, gameHeight = Read(cluster.GetSize, cluster)
    resize(compute())
  end)
  hooksecurefunc(cluster, "UpdateMinimapConfig", Layout.Apply) -- rotation turned on or off
  hooksecurefunc(cluster.ZoneTextButton, "OnButtonStateChanged", sliceBar)
  if _G.MiniMapIndicatorFrame_UpdatePosition then
    hooksecurefunc("MiniMapIndicatorFrame_UpdatePosition", placeMail)
  end
  local eye = _G.QueueStatusButton
  if eye and eye.UpdateSystemSettingSize then
    hooksecurefunc(eye, "UpdateSystemSettingSize", Layout.PlaceClock)
  end
  if eye and eye.UpdateDefaultAnchor then hooksecurefunc(eye, "UpdateDefaultAnchor", placeEye) end
  Layout.Apply()
  ns.Buttons.Find()
end
