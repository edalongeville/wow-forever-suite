-- Which zone a map belongs to. Two maps are the same place when they have the same zone: a cave
-- belongs to the zone around it, and the floors of a dungeon are one dungeon.
-- The dungeon the player is in is known by its instance ID, made negative: the game may have no map of it.
local _, ns = ...
local Read, Try = ns.Read, ns.Try

local Zones = {}
ns.Zones = Zones

-- Enum.UIMapType: 3 zone (cities included), 4 dungeon, 5 a cave or building inside a zone, 6 orphan
local INSIDE = { [5] = true, [6] = true }
local DUNGEON = 4

-- The map ID that stands for the zone of map, or nil. An instance (negative) stands for itself.
function Zones.Of(map)
  map = ns.Plain(map)
  if type(map) == "number" and map < 0 then return map end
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

local function Name(map)
  local info = map and Try(C_Map.GetMapInfo, map)
  return info and ns.Plain(info.name)
end

-- The instance the player is in: its ID made negative and its names, the one to show first. The quest
-- log may head its quests with the area's name rather than the instance's. nil out of an instance.
local function Instance()
  local info = Try(function() return { GetInstanceInfo() } end) or {}
  local name, kind, id = ns.Plain(info[1]), ns.Plain(info[2]), ns.Plain(info[8])
  if not id or id <= 0 or not kind or kind == "none" then return nil end
  local names = {}
  local area = ns.Data.instances[id]
  for _, n in pairs({ name, Read(GetRealZoneText), area and Read(C_Map.GetAreaInfo, area) }) do
    if n ~= "" then names[#names + 1] = n end
  end
  return -id, names
end

-- The player's map (where the game's quest markers are asked for; nil in a dungeon, which needs none),
-- its zone, and the names of that zone.
function Zones.Current()
  local instance, names = Instance()
  if instance then return nil, instance, names end
  local map = Read(C_Map.GetBestMapForUnit, "player")
  local zone = Zones.Of(map)
  return map, zone, { Name(zone) }
end
