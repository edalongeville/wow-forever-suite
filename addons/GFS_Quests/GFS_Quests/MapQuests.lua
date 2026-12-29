-- The quests to take on the world map, and their button in the column the suite's addons share
-- (Shared/MapBar.lua). Hidden until the player asks for them.
local ADDON, ns = ...
local L, Read, Try = ns.L, ns.Read, ns.Try

local MapQuests = {}
ns.MapQuests = MapQuests

local ATLAS = "QuestNormal" -- the game's yellow exclamation mark
local SIZE = 20
-- just above the game's own quest markers, the followed one included, and under the player's arrow
local LEVEL = "PIN_FRAME_LEVEL_VEHICLE_BELOW_GROUP_MEMBER"

local HBDPins = LibStub("HereBeDragons-Pins-2.0")
local icons = {} -- reused from one map to the next
local hovered

-- The region, city or dungeon shown on the open world map, or nil.
local ZONE = 3 -- Enum.UIMapType
local function ShownMap()
  local map = WorldMapFrame
  if not map or not map:IsVisible() then return nil end
  local id = Read(map.GetMapID, map)
  local info = id and Try(C_Map.GetMapInfo, id)
  return info and (ns.Plain(info.mapType) or 0) >= ZONE and id or nil
end

local function ShowTooltip(icon)
  hovered = icon
  GameTooltip:SetOwner(icon, "ANCHOR_RIGHT")
  GameTooltip:AddLine(L.OFFERS_HERE, 1, 1, 1)
  for _, quest in ipairs(icon.place.quests) do
    local color = quest.level and Try(GetQuestDifficultyColor, quest.level) or { r = 1, g = 0.82, b = 0 }
    -- the game sends the name of a quest never met a moment after it is asked for
    local title = Read(C_QuestLog.GetTitleForQuestID, quest.id) or L.OFFERS_LOADING
    GameTooltip:AddLine(quest.level and ("[%d] %s"):format(quest.level, title) or title, color.r, color.g, color.b)
  end
  GameTooltip:Show()
end

local function NewIcon()
  local f = CreateFrame("Frame", nil, UIParent)
  f:SetSize(SIZE, SIZE)
  f:EnableMouse(true)
  f.texture = f:CreateTexture(nil, "ARTWORK")
  f.texture:SetAllPoints()
  f.texture:SetAtlas(ATLAS)
  f:SetScript("OnEnter", ShowTooltip)
  f:SetScript("OnLeave", function()
    hovered = nil
    GameTooltip:Hide()
  end)
  return f
end

local asked = {}
local function AskTitle(id)
  if asked[id] or Read(C_QuestLog.GetTitleForQuestID, id) then return end
  asked[id] = true
  Try(C_QuestLog.RequestLoadQuestByID, id)
end

function MapQuests.Refresh()
  HBDPins:RemoveAllWorldMapIcons(ADDON)
  GFS_MapBar:Update()
  local map = ns.db.offers and ShownMap()
  if not map then return end
  for i, place in ipairs(ns.Offers.Look(map, ns.db.offersGrey)) do
    local icon = icons[i] or NewIcon()
    icons[i] = icon
    icon.place = place
    icon.texture:SetDesaturated(place.grey)
    for _, quest in ipairs(place.quests) do AskTitle(quest.id) end
    HBDPins:AddWorldMapIconMap(ADDON, icon, map, place.x / 100, place.y / 100, nil, LEVEL)
  end
end

-- The quest log's events come in bursts.
local pending = false
function MapQuests.RefreshSoon()
  if pending or not ns.db.offers or not ShownMap() then return end
  pending = true
  C_Timer.After(0.5, function()
    pending = false
    MapQuests.Refresh()
  end)
end

function MapQuests.TitleLoaded(id)
  if not hovered then return end
  for _, quest in ipairs(hovered.place.quests) do
    if quest.id == id then return ShowTooltip(hovered) end
  end
end

function MapQuests.Set(on)
  ns.db.offers = on
  MapQuests.Refresh()
end

function MapQuests.SetUp()
  local map = WorldMapFrame
  if MapQuests.button or not map then return end
  MapQuests.button = GFS_MapBar:Add({
    id = "GFS_Quests.offers", order = 30, atlas = ATLAS, iconSize = 20,
    title = ns.TITLE, hide = L.OFFERS_HIDE, show = L.OFFERS_SHOW,
    IsOn = function() return ns.db.offers end,
    Toggle = function() MapQuests.Set(not ns.db.offers) end,
    Visible = function() return ShownMap() ~= nil end,
  })
  hooksecurefunc(map, "OnMapChanged", function() Try(MapQuests.Refresh) end)
  map:HookScript("OnShow", function() Try(MapQuests.Refresh) end)
end
