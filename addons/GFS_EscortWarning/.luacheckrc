-- luacheck configuration for GFS EscortWarning (Lua 5.1, as embedded in the WoW client).
std = "lua51"
max_line_length = 120
self = false

-- Globals the addon defines.
globals = {
  "GFS_EscortWarningDB", -- SavedVariables
  "GFS_EscortWarning_OnAddonCompartmentClick", -- named by the .toc
  "SlashCmdList",
  "SLASH_GFSESCORTWARNING1",
  "StaticPopupDialogs", -- the "start the escort now?" confirmation
}

-- WoW API used (read only).
read_globals = {
  "InCombatLockdown",
  "AcceptQuest", "C_Timer", "CheckInteractDistance", "CreateFrame", "GetLocale",
  "GetObjectiveText", "issecretvalue", "GetTitleText", "IsInRaid", "PlaySound", "RaidNotice_AddMessage",
  "SOUNDKIT", "Settings", "CreateColor", "C_AddOns", "GetAddOnMetadata", "StaticPopup_Hide", "StaticPopup_Show", "UIParent", "UnitExists", "UnitHealth",
  "UnitHealthMax", "UnitInRange", "UnitIsConnected", "UnitIsDeadOrGhost", "UnitName", "UnitPower",
  "UnitPowerMax", "UnitPowerType",
}

files["spec/"] = { std = "+busted", globals = { "_G", "tostringAll" } }
files["GFS_EscortWarning/Locales.lua"] = { max_line_length = false }
files["spec/escortwarning_spec.lua"] = { max_line_length = 150 }
