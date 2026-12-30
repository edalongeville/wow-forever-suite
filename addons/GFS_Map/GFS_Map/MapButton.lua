-- This addon's two buttons on the world map, in the column the suite's addons share
-- (Shared/MapBar.lua): one hides or shows the markers there (ships, zeppelins, portals, personal
-- markers), the other the flight masters. The minimap is not concerned.
local _, ns = ...
local L = ns.L

-- key: the setting in settings.map that the button flips. A layer's button goes with the layer.
local BUTTONS = {
  { key = "shown", order = 10, icon = "Interface\\AddOns\\GFS_Map\\Media\\compass", iconSize = 18,
    hide = "Hide markers", show = "Show markers" },
  { key = "flights", order = 20, icon = "Interface\\Minimap\\Tracking\\FlightMaster", iconSize = 20,
    hide = "Hide flight masters", show = "Show flight masters", layer = "flights" },
}

-- Only on the maps that can have markers: the kinds ticked in the settings, never Azeroth.
local function Allowed()
  local kind = ns.ShownMapKind()
  return not (kind == "world" or (kind and not ns.settings.map[kind]))
end

local function Add(def)
  return GFS_MapBar:Add({
    id = "GFS_Map." .. def.key, order = def.order, icon = def.icon, iconSize = def.iconSize,
    title = ns.TITLE, hide = L[def.hide], show = L[def.show],
    IsOn = function() return ns.settings.map[def.key] end,
    Toggle = function()
      ns.settings.map[def.key] = not ns.settings.map[def.key]
      ns.SettingsChanged()
    end,
    Visible = function()
      return Allowed() and (not def.layer or ns.settings.layers[def.layer].enabled)
    end,
  })
end

function ns.BuildMapButton()
  if ns.mapButton then return end
  ns.mapButton, ns.flightButton = Add(BUTTONS[1]), Add(BUTTONS[2])
end

ns.onWorldMapUpdate[#ns.onWorldMapUpdate + 1] = function() GFS_MapBar:Update() end
