-- This addon's three buttons on the world map, in the column the suite's addons share
-- (Shared/MapBar.lua): one hides or shows the travels there (ships, zeppelins, portals), one the
-- personal notes, one the flight masters. The minimap is not concerned.
local _, ns = ...
local L = ns.L

-- key: the setting in settings.map that the button flips. The button goes when its layer is off,
-- unless `stays`: the notes' layer has no box in the settings page, so its button turns it on again.
local MEDIA = "Interface\\AddOns\\GFS_Map\\Media\\"
local BUTTONS = {
  { key = "travel", order = 10, icon = MEDIA .. "anchor", iconSize = 20,
    hide = "Hide travels", show = "Show travels", layer = "transports" },
  { key = "notes", order = 15, icon = MEDIA .. "bubble", iconSize = 18,
    hide = "Hide notes", show = "Show notes", layer = "markers", stays = true },
  { key = "flights", order = 20, icon = "Interface\\Minimap\\Tracking\\FlightMaster", iconSize = 20,
    hide = "Hide flight masters", show = "Show flight masters", layer = "flights" },
}

-- Only on the maps that can have markers: the kinds ticked in the settings, never Azeroth.
local function Allowed()
  local kind = ns.ShownMapKind()
  return not (kind == "world" or (kind and not ns.settings.map[kind]))
end

local function Add(def)
  local function Layer() return ns.settings.layers[def.layer] end
  local function IsOn() return ns.settings.map[def.key] and Layer().enabled end
  return GFS_MapBar:Add({
    id = "GFS_Map." .. def.key, order = def.order, icon = def.icon, iconSize = def.iconSize,
    title = ns.TITLE, hide = L[def.hide], show = L[def.show],
    IsOn = IsOn,
    Toggle = function()
      local on = not IsOn()
      ns.settings.map[def.key] = on
      if on then Layer().enabled = true end
      ns.SettingsChanged()
    end,
    Visible = function() return Allowed() and (def.stays or Layer().enabled) end,
  })
end

function ns.BuildMapButtons()
  if ns.mapButtons or not WorldMapFrame then return end
  ns.mapButtons = {}
  for _, def in ipairs(BUTTONS) do ns.mapButtons[def.key] = Add(def) end
end

ns.onWorldMapUpdate[#ns.onWorldMapUpdate + 1] = function() GFS_MapBar:Update() end
