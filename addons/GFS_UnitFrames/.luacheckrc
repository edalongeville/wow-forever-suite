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
  "C_AddOns", "C_CurveUtil", "C_CVar", "C_IncomingSummon", "C_RestrictedActions", "C_Secrets", "C_Spell", "C_SpellBook", "C_Texture", "C_Timer",
  "AuraUtil", "C_UnitAuras", "CreateColor", "CreateFrame", "CurveConstants", "DEAD", "Enum", "EventRegistry", "FocusFrame", "GameTooltip", "GameTooltip_SetDefaultAnchor", "GetAddOnMetadata",
  "GetFlyoutInfo", "GetFlyoutSlotInfo", "GetLocale", "GetMouseFoci", "GetReadyCheckStatus", "GetTime", "GetUnitName", "hooksecurefunc",
  "InCombatLockdown", "IsShiftKeyDown", "issecretvalue", "MenuUtil", "PartyFrame", "PLAYER_OFFLINE",
  "PlayerFrame", "PlayerFrame_GetHealthBarContainer", "PlayerFrame_GetManaBar",
  "PlayerFrame_UpdatePlayerNameTextAnchor", "PlayerName", "PlaySoundFile", "RegisterStateDriver", "SetPortraitTexture", "Settings",
  "SPELL_FAILED_OUT_OF_RANGE", "STANDARD_TEXT_FONT", "TargetFrame", "UIErrorsFrame", "UIParent", "UnitCanAttack", "UnitClass", "UnitExists",
  "UnitGroupRolesAssignedEnum", "UnitHealth", "UnitHealthMax", "UnitHealthPercent", "UnitInRange", "UnitIsConnected",
  "UnitIsDeadOrGhost", "UnitIsGroupLeader", "UnitIsUnit", "UnitIsVisible", "UnitName", "UnitPhaseReason", "UnitPower", "UnitPowerMax", "UnitPowerPercent",
  "UnitPowerType",
}

files["spec/"] = { std = "+busted", globals = { "_G" } }
files["GFS_UnitFrames/Locales.lua"] = { max_line_length = false }
