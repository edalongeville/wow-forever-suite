-- luacheck configuration for GFS Minimap (Lua 5.1, as embedded in the WoW client).
std = "lua51"
max_line_length = 120
self = false

-- Globals the addon defines.
globals = {
  "GFS_MinimapDB", -- SavedVariables
  "GFS_Minimap_OnAddonCompartmentClick", -- named by the .toc
  "SlashCmdList",
  "SLASH_GFSMINIMAP1",
}

-- WoW API used (read only).
read_globals = {
  "AddonCompartmentFrame", "C_AddOns", "C_CVar", "C_Texture", "CreateColor", "CreateFrame", "Enum", "GameTimeFrame",
  "GetAddOnMetadata", "GetLocale", "GetMinimapZoneText", "GetZoneText", "hooksecurefunc", "InCombatLockdown",
  "issecretvalue", "Minimap", "MinimapCluster", "MinimapCompassTexture", "MinimapZoneText", "Settings", "TimeManagerClockTicker",
}

files["spec/"] = { std = "+busted", globals = { "_G" } }
files["GFS_Minimap/Locales.lua"] = { max_line_length = false }
