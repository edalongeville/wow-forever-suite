-- The layers: one per kind of point on the map (transports today; flight masters, mount vendors…
-- later). Each layer file in Layers/ registers itself here. Nothing in this file knows about a
-- particular layer, and nothing here makes frames, so the specs can drive it.
--
-- A layer: {
--   id       = "transports", the key of its settings and of its /gfsmap command,
--   label    = locale key of its name ("Transports"),
--   order    = sort order in lists and help,
--   points   = list of points; every point has map (uiMapID), x, y (percent) and side ("A", "H", "N"),
--   defaults = optional, its own settings on top of the shared ones (see SHARED_DEFAULTS),
--   commands = optional, { [word] = function(layerSettings) return message end } for /gfsmap <id> <word>,
--   anyFaction, noMerge = optional: not filtered by faction; icons never merged,
--   Icon(point, kind) = optional, a texture that is the whole icon (no ring, no disc) and its size
--                      against the marker size, true for an atlas; kind: the world map shown, nil on the minimap,
--   OnClick(point, mouseButton) = optional, a click on the icon,
--   LoadChar(charDB) = optional, takes what the layer saves per character,
--   button           = optional, the key in settings.map of the world map button that hides it
--                      ("shown" by default),
--   pinLevel         = optional, the world map's frame level for its icons (the game's points of
--                      interest level by default),
--   noMinimap        = optional: never on the minimap,
--   Load()           = optional, fills `points` from the game (at login, and on its events),
--   events           = optional, the game events after which Load runs again,
--   IsVisible(point, layerSettings, player) = optional, the layer's own filter (after the shared ones),
--   Art(point)       = optional, texture (file ID or path) on a darkened disc inside the icon's ring;
--                      without it, the disc alone, in the point's faction colour,
--   Title(point)     = the tooltip's first line,
--   Lines(point)     = the tooltip's lines after the title (see ns.Line),
-- }
local _, ns = ...

ns.layers = {}
local byId = {}

-- Settings every layer has.
ns.SHARED_DEFAULTS = { enabled = true }

function ns.RegisterLayer(layer)
  assert(type(layer.id) == "string" and not byId[layer.id], "layer id")
  assert(type(layer.points) == "table" and layer.Title and layer.Lines, layer.id)
  byId[layer.id] = layer
  ns.layers[#ns.layers + 1] = layer
  table.sort(ns.layers, function(a, b) return (a.order or 0) < (b.order or 0) end)
  return layer
end

function ns.Layer(id) return byId[id] end

---------------------------------------------------------------------------------------------------
-- Shared helpers for layers

-- A place's name in the client's language, or the English fallback.
function ns.AreaName(area, fallback)
  local name = area and ns.Try(C_Map and C_Map.GetAreaInfo, area)
  if type(name) == "string" and name ~= "" then return name end
  return fallback or ""
end

function ns.MapName(mapID)
  local info = mapID and ns.Try(C_Map and C_Map.GetMapInfo, mapID)
  return type(info) == "table" and info.name or ""
end

local SIDE_COLOR = { A = { 0.25, 0.55, 1 }, H = { 1, 0.25, 0.25 }, N = { 1, 0.82, 0 } }
function ns.SideColor(side)
  local c = SIDE_COLOR[side] or SIDE_COLOR.N
  return c[1], c[2], c[3]
end

-- A tooltip line: { text, right = optional, r, g, b, rr, rg, rb, wrap }.
function ns.Line(text, r, g, b, wrap)
  return { text, r = r, g = g, b = b, wrap = wrap }
end

function ns.DoubleLine(left, right, r, g, b, rr, rg, rb)
  return { left, right = right, r = r, g = g, b = b, rr = rr, rg = rg, rb = rb }
end

---------------------------------------------------------------------------------------------------
-- What every layer shares: visibility, the tooltip's title

-- settings: the account's saved settings; player = { side = "A"|"H"|nil, skyborne = bool,
-- factions = { A, H, N = shown } } (factions are chosen per character)
function ns.IsVisible(layer, point, settings, player)
  local ls = settings.layers[layer.id]
  if not ls.enabled then return false end
  if not layer.anyFaction and not player.factions[point.side] then return false end
  if layer.IsVisible and not layer.IsVisible(point, ls, player) then return false end
  return true
end

---------------------------------------------------------------------------------------------------
-- Grouping: icons that would overlap show as one

-- points: visible points of one layer, in data order. Close(a, b) says whether two points' icons
-- would overlap where they are drawn (Pins.lua measures it on screen). Each point joins the first
-- group whose first point is close to it. Returns groups: { map, x, y, side, points }, placed at
-- their first point; a group's side is "N" when its points are not all of one faction.
function ns.Group(points, Close)
  local groups = {}
  for _, p in ipairs(points) do
    local home
    for _, g in ipairs(groups) do
      if Close(g.points[1], p) then
        home = g
        break
      end
    end
    if home then
      home.points[#home.points + 1] = p
      if home.side ~= p.side then home.side = "N" end
    else
      groups[#groups + 1] = { map = p.map, x = p.x, y = p.y, side = p.side, points = { p } }
    end
  end
  return groups
end

-- A string naming a grouping (which points are together), to see whether it changed.
function ns.GroupingKey(groups)
  local parts = {}
  for i, g in ipairs(groups) do
    local ids = {}
    for j, p in ipairs(g.points) do ids[j] = tostring(p) end
    parts[i] = table.concat(ids, "+")
  end
  return table.concat(parts, "|")
end

-- A group's tooltip: the title once when every point has the same one (Auberdine's three docks),
-- each point's title before its lines otherwise.
function ns.TooltipLines(layer, group)
  local lines = {}
  local titles, same = {}, true
  for i, p in ipairs(group.points) do
    titles[i] = layer.Title(p)
    if titles[i] ~= titles[1] then same = false end
  end
  for i, p in ipairs(group.points) do
    if i == 1 or not same then lines[#lines + 1] = ns.Line(titles[i], 1, 1, 1) end
    for _, line in ipairs(layer.Lines(p)) do lines[#lines + 1] = line end
  end
  return lines
end
