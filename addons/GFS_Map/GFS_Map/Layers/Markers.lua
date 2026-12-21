-- Layer: the character's own markers, a speech bubble with a name the player typed.
-- Saved per character in GFS_MapCharDB.markers = { { map, x, y (percent), side = "N", name }, ... }.
-- Adding and editing them on the map: MarkerEditor.lua.
local _, ns = ...
local L = ns.L

ns.MARKER_NAME_LENGTH = 60

local layer = {
  id = "markers",
  label = "Personal markers",
  order = 20,
  points = {}, -- the character's saved list, set by LoadChar
  anyFaction = true, -- not hidden by the faction choice
  noMerge = true, -- each marker keeps its own icon, so each can be right-clicked
  color = { 1, 0.82, 0 }, -- the game's gold, over the white bubble
}

local function Valid(p)
  return type(p) == "table" and type(p.map) == "number" and type(p.x) == "number" and type(p.y) == "number"
end

local function Name(text)
  local name = type(text) == "string" and text:match("^%s*(.-)%s*$") or ""
  return name ~= "" and name or L["Marker"]
end

-- Takes the character's saved markers, dropping broken entries.
function layer.LoadChar(db)
  local list = {}
  for _, p in ipairs(type(db.markers) == "table" and db.markers or {}) do
    if Valid(p) then
      p.side, p.name = "N", Name(p.name)
      list[#list + 1] = p
    end
  end
  db.markers = list
  layer.points = list
end

function layer.Add(map, x, y, name)
  local p = { map = map, x = x, y = y, side = "N", name = Name(name) }
  layer.points[#layer.points + 1] = p
  return p
end

function layer.Rename(point, name) point.name = Name(name) end

function layer.Remove(point)
  for i, p in ipairs(layer.points) do
    if p == point then
      table.remove(layer.points, i)
      return
    end
  end
end

-- The icon alone, without the ring of the other layers: the bubble of the game's NPC dialogues.
function layer.Icon() return "Interface\\GossipFrame\\GossipGossipIcon" end

function layer.Title(point) return point.name end

function layer.Lines()
  return { ns.Line(L["Right-click to edit"], 0.6, 0.6, 0.6) }
end

function layer.OnClick(point, mouseButton)
  if mouseButton == "RightButton" and ns.EditMarker then ns.EditMarker(point) end
end

ns.RegisterLayer(layer)
