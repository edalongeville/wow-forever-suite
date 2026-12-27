-- luacheck configuration for GFS UnitFrames (Lua 5.1, as embedded in the WoW client).
std = "lua51"
max_line_length = 120
self = false

-- Globals the addon defines.
globals = {
  "GFS_UnitFramesCharDB", -- SavedVariablesPerCharacter
  "GFS_UnitFrames_OnAddonCompartmentClick", -- named by the .toc
  "SlashCmdList",
  "SLASH_GFSUNITFRAMES1",
}

-- WoW API used (read only).
read_globals = {
  "C_AddOns", "C_Spell", "C_SpellBook", "CreateColor", "CreateFrame", "Enum", "GameTooltip",
  "GetAddOnMetadata", "GetFlyoutInfo", "GetFlyoutSlotInfo", "GetLocale", "InCombatLockdown",
  "hooksecurefunc", "issecretvalue", "MenuUtil", "PartyFrame", "PlayerFrame", "PlayerFrame_GetHealthBarContainer",
  "PlayerFrame_GetManaBar", "PlayerFrame_UpdatePlayerNameTextAnchor", "PlayerName", "Settings",
  "UnitClass", "UnitName",
}

files["spec/"] = { std = "+busted", globals = { "_G" } }
files["GFS_UnitFrames/Locales.lua"] = { max_line_length = false }
