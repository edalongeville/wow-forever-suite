-- The icons of every layer on the world map, the continent maps and the minimap
-- (HereBeDragons-Pins), and their tooltip.
local ADDON, ns = ...

local HBD = LibStub("HereBeDragons-2.0")
local HBDPins = LibStub("HereBeDragons-Pins-2.0")

-- The ring, in the faction's colour: blue Alliance, red Horde, gold both factions.
local RING_ATLAS = { A = "TaxiNode_Continent_Alliance", H = "TaxiNode_Continent_Horde", N = "TaxiNode_Continent_Neutral" }
local RING_FALLBACK = "Interface\\Minimap\\Tracking\\FlightMaster"
local DISC = "Interface\\AddOns\\GFS_Map\\Media\\disc"
local DARK = 0.35 -- how bright the disc stays under art
local BARE = 0.85 -- an icon without ring, against the marker size
local OUTLINE = 1.25 -- its outline, against the icon

-- Called each time the world map markers are placed: the button and the hint follow the map shown.
ns.onWorldMapUpdate = {}

-- The icon's size (pixels) and opacity (0-1) on the world map ("world") or the minimap.
local function Size(where)
  return where == "world" and ns.settings.map.size or ns.settings.minimap.size
end

local function Alpha(where)
  return (where == "world" and ns.settings.map.alpha or ns.settings.minimap.alpha) / 100
end

local function ShowTooltip(frame)
  GameTooltip:SetOwner(frame, (frame:GetCenter() or 0) > (UIParent:GetCenter() or 0) and "ANCHOR_LEFT" or "ANCHOR_RIGHT")
  for _, line in ipairs(ns.TooltipLines(frame.layer, frame.group)) do
    if line.right then
      GameTooltip:AddDoubleLine(line[1], line.right, line.r, line.g, line.b, line.rr, line.rg, line.rb)
    else
      GameTooltip:AddLine(line[1], line.r, line.g, line.b, line.wrap)
    end
  end
  GameTooltip:Show()
end

-- The icon of a group of points (one or more points close together).
local function NewIcon(layer, group)
  local point = group.points[1]
  local f = CreateFrame("Button", nil, UIParent)
  f.layer, f.group = layer, group
  f:EnableMouse(true)
  f:SetScript("OnEnter", ShowTooltip)
  f:SetScript("OnLeave", function() GameTooltip:Hide() end)
  if layer.OnClick then
    f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    f:SetScript("OnClick", function(_, mouseButton) layer.OnClick(point, mouseButton) end)
  end
  if layer.Icon then
    local texture = layer.Icon(point)
    -- a black copy, a little larger, behind the icon: an outline that stands out on any map
    f.outline = f:CreateTexture(nil, "BORDER")
    f.outline:SetPoint("CENTER")
    f.outline:SetTexture(texture)
    f.outline:SetVertexColor(0, 0, 0)
    f.icon = f:CreateTexture(nil, "ARTWORK")
    f.icon:SetAllPoints()
    f.icon:SetTexture(texture)
    if layer.color then f.icon:SetVertexColor(layer.color[1], layer.color[2], layer.color[3]) end
    return f
  end
  f.ring = f:CreateTexture(nil, "BACKGROUND")
  f.ring:SetAllPoints()
  local atlas = RING_ATLAS[group.side] or RING_ATLAS.N
  if f.ring.SetAtlas and C_Texture and ns.Try(C_Texture.GetAtlasInfo, atlas) then
    f.ring:SetAtlas(atlas)
  else
    f.ring:SetTexture(RING_FALLBACK)
  end
  -- the inside of the ring: a disc in the faction's colour; with the layer's art on it, the disc
  -- is darker so the white art stands out
  f.disc = f:CreateTexture(nil, "BORDER")
  f.disc:SetPoint("CENTER")
  f.disc:SetTexture(DISC)
  local r, g, b = ns.SideColor(group.side)
  local art = layer.Art and layer.Art(point)
  if art then
    f.disc:SetVertexColor(r * DARK, g * DARK, b * DARK)
    f.art = f:CreateTexture(nil, "ARTWORK")
    f.art:SetPoint("CENTER")
    f.art:SetTexture(art)
    -- a game icon (file ID) has a frame painted into its edge: cut it off
    if type(art) == "number" then f.art:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
  else
    f.disc:SetVertexColor(r, g, b)
  end
  return f
end

-- One frame per group and per place (a frame can't be on the world map and the minimap at once),
-- kept by the group's points and faction: the same group gets the same frame at each refresh.
local icons = { world = {}, minimap = {} }

local function GroupKey(group)
  local key = group.side
  for _, p in ipairs(group.points) do key = key .. ":" .. tostring(p) end
  return key
end

local function Icon(layer, group, where)
  local key = GroupKey(group)
  local f = icons[where][key]
  if not f then
    f = NewIcon(layer, group)
    icons[where][key] = f
  end
  f.group = group
  local size = Size(where)
  f:SetAlpha(Alpha(where))
  if layer.Icon then
    f:SetSize(size * BARE, size * BARE)
    f.outline:SetSize(size * BARE * OUTLINE, size * BARE * OUTLINE)
    return f
  end
  f:SetSize(size, size)
  f.disc:SetSize(size * 0.5, size * 0.5)
  if f.art then f.art:SetSize(size * 0.4, size * 0.4) end
  return f
end

---------------------------------------------------------------------------------------------------
-- Which icons overlap: measured where they are drawn, so they merge when zoomed out and split
-- again when zoomed in far enough to show both.

local OVERLAP = 1.1 -- icons closer than this many icon widths count as overlapping

-- A point's world position (yards and instance), worked out once.
local world = {}
local function WorldPos(p)
  local w = world[p]
  if not w then
    local x, y, inst = ns.Try(HBD.GetWorldCoordinatesFromZone, HBD, p.x / 100, p.y / 100, p.map)
    w = { x = x, y = y, inst = inst }
    world[p] = w
  end
  return w.x, w.y, w.inst
end

-- When a position is unknown: same zone map and less than 3% apart.
local function FallbackClose(a, b)
  return a.map == b.map and (a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 <= 9
end

-- World map: positions on the map shown, in the map frame's pixels at its current zoom. The game's
-- map pins (HereBeDragons uses them) keep about the same size on screen whatever the zoom.
local function WorldMapClose()
  local map = WorldMapFrame
  local mapID = map and ns.Try(map.GetMapID, map)
  local canvas = map and ns.Try(map.GetCanvas, map)
  local scale = map and ns.Try(map.GetCanvasScale, map)
  if not (mapID and canvas and scale) then return nil end
  local w, h = canvas:GetWidth() * scale, canvas:GetHeight() * scale
  local limit = Size("world") * OVERLAP
  local onMap = {}
  local function Pos(p)
    local m = onMap[p]
    if not m then
      local wx, wy, inst = WorldPos(p)
      local x, y
      if wx then x, y = ns.Try(HBD.GetZoneCoordinatesFromWorldInstance, HBD, wx, wy, inst, mapID) end
      m = { x = x, y = y }
      onMap[p] = m
    end
    return m.x, m.y
  end
  return function(a, b)
    local ax, ay = Pos(a)
    local bx, by = Pos(b)
    if not (ax and bx) then return FallbackClose(a, b) end
    return ((ax - bx) * w) ^ 2 + ((ay - by) * h) ^ 2 <= limit ^ 2
  end
end

-- Minimap: distances in yards, against how many yards an icon covers at the minimap's zoom.
local function MinimapClose()
  local radius = C_Minimap and ns.Try(C_Minimap.GetViewRadius)
  local width = Minimap and ns.Try(Minimap.GetWidth, Minimap)
  if not (radius and width and width > 0) then return nil end
  local limit = radius / (width / 2) * Size("minimap") * OVERLAP
  return function(a, b)
    local ax, ay, ai = WorldPos(a)
    local bx, by, bi = WorldPos(b)
    if not (ax and bx) then return FallbackClose(a, b) end
    return ai == bi and (ax - bx) ^ 2 + (ay - by) ^ 2 <= limit ^ 2
  end
end

local function Never() return false end

-- The kind of map the world map shows: "world" (Azeroth), "continent" or "zone" (a region, a city,
-- a dungeon); nil when it shows none.
local WORLD_MAP_ID = 947
local MAP_TYPE = { Cosmic = 0, World = 1, Continent = 2 }
function ns.ShownMapKind()
  local map = WorldMapFrame
  local mapID = map and ns.Try(map.GetMapID, map)
  if not mapID then return nil end
  if mapID == WORLD_MAP_ID then return "world" end
  local types = (Enum and Enum.UIMapType) or MAP_TYPE
  local info = ns.Try(C_Map and C_Map.GetMapInfo, mapID)
  local mapType = type(info) == "table" and info.mapType
  if mapType == types.Cosmic or mapType == types.World then return "world" end
  if mapType == types.Continent then return "continent" end
  return "zone"
end

-- The visible points of each layer, worked out at each full refresh.
local visibleByLayer = {}
local shownKey = { world = nil, minimap = nil }

-- Whether markers show there now: the minimap setting; or, on the world map frame, its button and
-- the setting for the kind of map shown;
-- never on the world map of Azeroth. When the world map frame shows no map yet, they are placed,
-- and checked again when it opens.
local function Shown(where)
  local s = ns.settings
  if where == "minimap" then return s.minimap.enabled end
  local kind = ns.ShownMapKind()
  if kind == "world" then return false, kind end
  return s.map.shown and (kind == nil or s.map[kind]), kind
end

local function Place(where, force)
  if where == "world" then
    for _, update in ipairs(ns.onWorldMapUpdate) do update() end
  end
  local shown, kind = Shown(where)
  local grouped, keys = {}, {}
  if shown then
    local Close = (where == "world" and WorldMapClose() or MinimapClose()) or Never
    for i, layer in ipairs(ns.layers) do
      grouped[i] = ns.Group(visibleByLayer[layer] or {}, layer.noMerge and Never or Close)
      keys[i] = ns.GroupingKey(grouped[i])
    end
  else
    for i in ipairs(ns.layers) do grouped[i] = {} end
  end
  local key = tostring(shown) .. tostring(kind) .. "/" .. table.concat(keys, "#")
  if not force and key == shownKey[where] then return end
  shownKey[where] = key

  if where == "world" then
    HBDPins:RemoveAllWorldMapIcons(ADDON)
  else
    HBDPins:RemoveAllMinimapIcons(ADDON)
  end
  for i, layer in ipairs(ns.layers) do
    for _, group in ipairs(grouped[i]) do
      local x, y = group.x / 100, group.y / 100
      if where == "world" then
        -- shown on every map that holds the point; Shown() picks the kinds of map
        HBDPins:AddWorldMapIconMap(ADDON, Icon(layer, group, "world"), group.map, x, y, HBD_PINS_WORLDMAP_SHOW_WORLD)
      else
        HBDPins:AddMinimapIconMap(ADDON, Icon(layer, group, "minimap"), group.map, x, y, true, false)
      end
    end
  end
end

-- Puts every visible point on the maps again (after a setting or the player's faction changed).
function ns.RefreshPins()
  local s, player = ns.settings, ns.Player()
  for _, layer in ipairs(ns.layers) do
    local visible = {}
    for _, point in ipairs(layer.points) do
      if ns.IsVisible(layer, point, s, player) then visible[#visible + 1] = point end
    end
    visibleByLayer[layer] = visible
  end
  Place("world", true)
  Place("minimap", true)
end

-- Regroups when the world map changes map or zoom, or the minimap zooms.
local hooked = false
function ns.HookMaps()
  if hooked then return end
  hooked = true
  local map = WorldMapFrame
  if map and hooksecurefunc then
    local function Regroup()
      if ns.settings then Place("world") end
    end
    for _, method in ipairs({ "OnMapChanged", "OnCanvasScaleChanged", "OnCanvasSizeChanged" }) do
      if type(map[method]) == "function" then hooksecurefunc(map, method, Regroup) end
    end
    if map.HookScript then map:HookScript("OnShow", Regroup) end
  end
  local f = CreateFrame("Frame")
  f:RegisterEvent("MINIMAP_UPDATE_ZOOM")
  f:SetScript("OnEvent", function()
    if ns.settings then Place("minimap") end
  end)
end
