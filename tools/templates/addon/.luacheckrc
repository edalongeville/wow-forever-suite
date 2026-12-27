-- luacheck configuration for GFS __NAME__ (Lua 5.1, as embedded in the WoW client).
std = "lua51"
max_line_length = 120
self = false

-- Globals the addon defines.
globals = {
  "__ADDON__DB", -- SavedVariables
  "__ADDON___OnAddonCompartmentClick", -- named by the .toc
  "SlashCmdList",
  "SLASH___UPPER__1",
}

-- WoW API used (read only).
read_globals = {
  "InCombatLockdown",
  "C_AddOns", "CreateColor", "CreateFrame", "GetAddOnMetadata", "GetLocale", "issecretvalue", "Settings",
}

files["spec/"] = { std = "+busted", globals = { "_G" } }
files["__ADDON__/Locales.lua"] = { max_line_length = false }
