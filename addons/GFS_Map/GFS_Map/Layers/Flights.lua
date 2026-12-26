-- Layer: flight masters. No data file: the game lists them (C_TaxiMap.GetTaxiNodesForMap) with their
-- name, place, faction and whether this character has discovered them.
local _, ns = ...
local L = ns.L

local FALLBACK = "Interface\\Minimap\\Tracking\\FlightMaster"
local WORLD_MAP_ID = 947
local SCALE = 0.5 -- against the marker size: half the other icons
local SIDES = { [0] = "N", [1] = "H", [2] = "A" } -- Enum.FlightPathFaction

local points = {} -- filled by Load
local byNode = {} -- nodeID -> its point, kept so that its icon frame is reused

-- The maps to ask: every zone of Azeroth, and the zones the transports stop in (in case one of
-- WoW: Forever's zones is not listed under Azeroth).
local function ZoneMaps()
  local maps, seen = {}, {}
  local function Add(id)
    if id and not seen[id] then
      seen[id] = true
      maps[#maps + 1] = id
    end
  end
  local zone = (Enum and Enum.UIMapType and Enum.UIMapType.Zone) or 3
  for _, info in ipairs(ns.Try(C_Map and C_Map.GetMapChildrenInfo, WORLD_MAP_ID, zone, true) or {}) do
    Add(info.mapID)
  end
  for _, stop in ipairs(ns.DATA.transports or {}) do Add(stop.map) end
  return maps
end

-- Reads the flight masters from the game. A zone's list can hold a neighbour's node near a border:
-- the map that the game says is at its position wins.
local function Load()
  local found, order = {}, {}
  for _, map in ipairs(ZoneMaps()) do
    for _, node in ipairs(ns.Try(C_TaxiMap and C_TaxiMap.GetTaxiNodesForMap, map) or {}) do
      local pos = node.position
      local x, y = pos and pos.x, pos and pos.y
      if node.nodeID and x and y and x >= 0 and x <= 1 and y >= 0 and y <= 1 then
        local at = ns.Try(C_Map and C_Map.GetMapInfoAtPosition, map, x, y)
        local own = not at or at.mapID == map
        local old = found[node.nodeID]
        if not old then order[#order + 1] = node.nodeID end
        if not old or (own and not old.own) then
          found[node.nodeID] = { map = map, x = x * 100, y = y * 100, side = SIDES[node.faction] or "N",
            name = node.name, atlas = node.atlasName, undiscovered = node.isUndiscovered == true, own = own }
        end
      end
    end
  end
  for i = #points, 1, -1 do points[i] = nil end
  for _, id in ipairs(order) do
    local new, point = found[id], byNode[id]
    if point and point.map == new.map and point.x == new.x and point.y == new.y then
      point.side, point.name, point.atlas, point.undiscovered = new.side, new.name, new.atlas, new.undiscovered
    else
      point = new
      byNode[id] = point
    end
    points[#points + 1] = point
  end
end

local layer = {
  id = "flights",
  label = "Flight masters",
  help = "FLIGHTS_HELP",
  order = 20,
  button = "flights", -- its own button on the world map
  pinLevel = "PIN_FRAME_LEVEL_FLIGHT_POINT", -- under the other layers' icons
  noMinimap = true, -- the game already shows them there
  points = points,
  Load = Load,
  -- discovering a flight path, or opening a flight master's map
  events = { "TAXI_NODE_STATUS_CHANGED", "TAXIMAP_OPENED" },
}

-- The game's own flight point icon, as is: the one it gives for the node (faction, discovered or not).
function layer.Icon(point)
  if point.atlas and C_Texture and ns.Try(C_Texture.GetAtlasInfo, point.atlas) then
    return point.atlas, SCALE, true
  end
  return FALLBACK, SCALE
end

function layer.Title(point) return point.name or L["Flight masters"] end

function layer.Lines(point)
  local lines = { ns.Line(L["Flight master"], 1, 0.82, 0) }
  if point.undiscovered then lines[#lines + 1] = ns.Line(L["Not discovered yet"], 0.7, 0.7, 0.7) end
  return lines
end

ns.RegisterLayer(layer)
