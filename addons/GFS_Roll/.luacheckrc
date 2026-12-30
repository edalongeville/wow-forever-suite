-- luacheck configuration for GFS Roll (Lua 5.1, as embedded in the WoW client).
std = "lua51"
max_line_length = 120
self = false -- methods are declared with ":" even when they do not use self

-- Globals the addon defines.
globals = {
  "SlashCmdList",
  "GFS_ChatBar", -- Shared/ChatBar.lua
  "GFS_RollDB", -- SavedVariables
  "SLASH_GFSROLL1",
  "UISpecialFrames", -- the history window is added so Escape closes it
  "StaticPopupDialogs", -- the "clear the history?" confirmation
  "GFS_Roll_OnAddonCompartmentClick", -- ## AddonCompartmentFunc in the .toc
}

-- WoW API and global strings used (read only).
read_globals = {
  "EventRegistry",
  "CreateColor",
  "GetProfessions", "GetProfessionInfo", "GetNumSkillLines", "GetSkillLineInfo", "GetItemStats",
  "GetInventoryItemLink", "UnitLevel", "GetRealmName",
  "C_Texture", "ITEM_QUALITY_COLORS", "LOOT_BORDER_BY_QUALITY", "GroupLootContainer_Update",
  "Ambiguate", "IsShiftKeyDown", "CLASS_ICON_TCOORDS",
  "BackdropTemplateMixin",
  "C_AddOns",
  "C_Item",
  "C_LootHistory",
  "C_Timer",
  "CreateFrame",
  "CUSTOM_CLASS_COLORS",
  "Enum",
  "GameFontHighlightSmall",
  "GameTooltip",
  "GetAddOnMetadata",
  "GetBuildInfo",
  "GetItemIcon",
  "GetItemInfo",
  "GetLocale",
  "GetLootRollItemLink",
  "GetNumGroupMembers",
  "GetTime",
  "GREED",
  "HideUIPanel",
  "NO",
  "Settings",
  "StaticPopup_Show",
  "YES",
  "hooksecurefunc",
  "InCombatLockdown",
  "IsInRaid",
  "NEED",
  "NUM_GROUP_LOOT_FRAMES",
  "PASS",
  "RAID_CLASS_COLORS",
  "SetItemRef",
  "UIErrorsFrame",
  "UIParent",
  "UnitClass",
  "UnitName",
  "date",
  "time",
  "tinsert",
  "wipe",
}

files["spec/"] = { std = "+busted" }

-- stat tables and translated sentences read better on one line
files["GFS_Roll/AdviceData.lua"] = { max_line_length = 140 }
files["GFS_Roll/Locales.lua"] = { max_line_length = false }
files["spec/roll_spec.lua"] = { max_line_length = 150 }
