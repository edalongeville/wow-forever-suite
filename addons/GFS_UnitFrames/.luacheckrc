-- luacheck configuration for GFS UnitFrames (Lua 5.1, as embedded in the WoW client).
std = "lua51"
max_line_length = 120
self = false

-- Globals the addon defines.
globals = {
  "GFS_UnitFramesDB", -- SavedVariables
  "GFS_UnitFramesCharDB", -- SavedVariablesPerCharacter
  "GFS_UnitFrames_OnAddonCompartmentClick", -- named by the .toc
  "SlashCmdList",
  "SLASH_GFSUNITFRAMES1",
}

-- WoW API used (read only).
read_globals = {
  "C_AddOns", "C_CVar", "C_RestrictedActions", "C_Secrets", "C_Spell", "C_SpellBook", "C_Texture", "C_Timer",
  "C_UnitAuras", "CreateColor", "CreateFrame", "Enum", "FocusFrame", "GameTooltip", "GetAddOnMetadata",
  "GetFlyoutInfo", "GetFlyoutSlotInfo", "GetLocale", "GetMouseFoci", "GetTime", "hooksecurefunc",
  "InCombatLockdown", "issecretvalue", "MenuUtil", "PartyFrame", "PartyMemberBuffTooltip", "PLAYER_OFFLINE",
  "PlayerFrame", "PlayerFrame_GetHealthBarContainer", "PlayerFrame_GetManaBar",
  "PlayerFrame_UpdatePlayerNameTextAnchor", "PlayerName", "PlaySoundFile", "RegisterStateDriver", "Settings",
  "SPELL_FAILED_OUT_OF_RANGE", "STANDARD_TEXT_FONT", "UIErrorsFrame", "UnitClass", "UnitExists", "UnitFramePortrait_Update",
  "UnitIsConnected", "UnitIsVisible", "UnitName",
}

files["spec/"] = { std = "+busted", globals = { "_G" } }
files["GFS_UnitFrames/Locales.lua"] = { max_line_length = false }
