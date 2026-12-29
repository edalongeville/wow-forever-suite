-- Which zone a map belongs to. Two maps are the same place when they have the same zone: a cave
-- belongs to the zone around it, and the floors of a dungeon are one dungeon.
local _, ns = ...
local Read, Try = ns.Read, ns.Try

local Zones = {}
ns.Zones = Zones

-- Enum.UIMapType: 3 zone (cities included), 4 dungeon, 5 a cave or building inside a zone, 6 orphan
local INSIDE = { [5] = true, [6] = true }
local DUNGEON = 4

-- The map ID that stands for the zone of map, or nil.
function Zones.Of(map)
  map = ns.Plain(map)
  for _ = 1, 5 do -- never more than a few levels; stops a loop in the game's data
    if type(map) ~= "number" or map <= 0 then return nil end
    local info = Try(C_Map.GetMapInfo, map)
    local kind = info and ns.Plain(info.mapType)
    if kind == DUNGEON then
      local group = Read(C_Map.GetMapGroupID, map)
      local floors = group and Try(C_Map.GetMapGroupMembersInfo, group)
      for _, floor in ipairs(floors or {}) do map = math.min(map, floor.mapID) end
      return map
    end
    local parent = info and ns.Plain(info.parentMapID)
    if not INSIDE[kind] or not parent or parent == 0 then return map end
    map = parent
  end
end

function Zones.Name(map)
  local info = map and Try(C_Map.GetMapInfo, map)
  return info and ns.Plain(info.name)
end

-- The player's map (where the game's quest markers are asked for) and its zone.
function Zones.Current()
  local map = Read(C_Map.GetBestMapForUnit, "player")
  return map, Zones.Of(map)
end
