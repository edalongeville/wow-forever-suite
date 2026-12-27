-- Events, saved settings and /gfs__LOWER__.
local ADDON, ns = ...
local L = ns.L

local function initDB()
  __ADDON__DB = __ADDON__DB or {}
end

local events = {}

function events.ADDON_LOADED(name)
  if name ~= ADDON then return end
  initDB()
  ns.Options.Build()
end

local frame = CreateFrame("Frame")
frame:SetScript("OnEvent", function(_, event, ...) events[event](...) end)
for event in pairs(events) do frame:RegisterEvent(event) end

-- A click on the addon's entry in the game's add-on menu by the minimap (## AddonCompartmentFunc
-- in the .toc, which can only name a global).
function __ADDON___OnAddonCompartmentClick()
  ns.Options.Open()
end

SLASH___UPPER__1 = "/gfs__LOWER__"
SlashCmdList.__UPPER__ = function(msg)
  local cmd = (msg or ""):lower():match("^%s*(%S*)")
  if cmd == "" then ns.Options.Open() else ns.Print("\n" .. L.HELP) end
end
