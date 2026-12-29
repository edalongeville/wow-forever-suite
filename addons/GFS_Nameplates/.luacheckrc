-- luacheck configuration for the GFS Nameplates addon (Lua 5.1, as embedded in the WoW client).
std = "lua51"
max_line_length = 120

-- Globals the addon defines.
globals = {
  "SlashCmdList",
  "GFS_NameplatesDB", -- SavedVariables of GFS Nameplates
  "SLASH_GFSNAMEPLATES1",
  "GFS_Nameplates_OnAddonCompartmentClick", -- ## AddonCompartmentFunc in the .toc
}

-- WoW API used (read only). Every one of them is checked for existence before use.
read_globals = {
  "C_AddOns",
  "C_BattleNet",
  "C_ClassColor",
  "C_CurveUtil",
  "C_CVar",
  "C_FriendList",
  "C_Item",
  "C_Map",
  "IsInInstance",
  "C_NamePlate",
  "C_PlayerInfo",
  "C_QuestLog",
  "C_Reputation",
  "C_Texture",
  "C_Timer",
  "C_TooltipInfo",
  "Enum",
  "AbandonQuest",
  "ColorPickerFrame",
  "CompactUnitFrame_UpdateName",
  "CreateColor",
  "CreateFrame",
  "GetAbandonQuestName",
  "GetAddOnMetadata",
  "GetAverageItemLevel",
  "GetBindLocation",
  "GetBuildInfo",
  "GetCVar",
  "GetDetailedItemLevelInfo",
  "GetFactionInfo",
  "GetGuildInfo",
  "GetRaidTargetIndex",
  "IsInGroup",
  "GetInventoryItemID",
  "GetInventoryItemLink",
  "GetItemInfo",
  "GetLocale",
  "GetMoney",
  "GetNumFactions",
  "GetProfessionInfo",
  "GetProfessions",
  "GetRealZoneText",
  "GetRealmName",
  "GetServerTime",
  "GetSubZoneText",
  "GetXPExhaustion",
  "GetZoneText",
  "InCombatLockdown",
  "IsAddOnLoaded",
  "IsInGuild",
  "IsPlayerInGuildFromGUID",
  "NUM_CHAT_WINDOWS",
  "RAID_CLASS_COLORS",
  "RequestTimePlayed",
  "Settings",
  "SetCVar",
  "SetUnitCursorTexture",
  "UIDropDownMenu_AddButton",
  "UIDropDownMenu_CreateInfo",
  "UIDropDownMenu_Initialize",
  "UIDropDownMenu_SetText",
  "UIDropDownMenu_SetWidth",
  "SetAbandonQuest",
  "C_Spell",
  "UnitCanAttack",
  "UnitIsEnemy",
  "UnitCreatureType",
  "UnitClass",
  "UnitClassFromGUID",
  "UnitFactionGroup",
  "UnitFullName",
  "UnitGUID",
  "UnitHealth",
  "UnitHealthMax",
  "UnitHealthPercent",
  "UnitInParty",
  "UnitIsInMyGuild",
  "UnitInRaid",
  "UnitIsFriend",
  "UnitIsPlayer",
  "UnitIsUnit",
  "UnitLevel",
  "UnitName",
  "UnitOwnerGUID",
  "UnitPlayerControlled",
  "UnitPlayerOrPetInParty",
  "UnitPlayerOrPetInRaid",
  "UnitRace",
  "UnitSelectionColor",
  "UnitXP",
  "UnitXPMax",
  "hooksecurefunc",
  "issecretvalue",
  "time",
}

files["spec/"] = { std = "+busted", max_line_length = 135 }

-- The slash command's messages name /gfsnameplates (longer than the old /gchev): a few lines run
-- past 120 characters.
files["GFS_Nameplates/Locales.lua"] = { max_line_length = false }
files["GFS_Nameplates/Plates/"] = { max_line_length = 135 }
files["GFS_Nameplates/Settings.lua"] = { max_line_length = 135 }
files["GFS_Nameplates/Options.lua"] = { max_line_length = 135 }
files["GFS_Nameplates/Commands.lua"] = { max_line_length = 135 }
