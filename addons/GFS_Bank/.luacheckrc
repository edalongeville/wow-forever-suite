-- luacheck configuration for GFS Bank (Lua 5.1, as embedded in the WoW client).
std = "lua51"
max_line_length = 120
self = false

-- Globals the addon defines.
globals = {
  "GFS_BankDB", -- SavedVariables
  "GFS_BankCharDB", -- SavedVariablesPerCharacter
  "GFS_Bank_OnAddonCompartmentClick", -- named by the .toc
  "SlashCmdList",
  "SLASH_GFSBANK1",
}

-- WoW API used (read only).
read_globals = {
  "InCombatLockdown", "hooksecurefunc", "UIParent", "UIErrorsFrame", "GameTooltip", "GetTime", "GetCursorInfo", "UnitName",
  "C_Bank", "C_Container", "C_Cursor", "C_Item", "C_Timer", "C_TooltipInfo", "Enum", "Item", "ItemLocation",
  "CooldownFrame_Set", "ITEM_CREATED_BY", "SetItemButtonCount", "SetItemButtonDesaturated", "SetItemButtonQuality",
  "SetItemButtonTexture", "StaticPopup_Show", "TEXTURE_ITEM_QUEST_BANG", "TEXTURE_ITEM_QUEST_BORDER",
  "C_AddOns", "CreateColor", "CreateFrame", "GetAddOnMetadata", "GetLocale", "Settings",
}

files["spec/"] = { std = "+busted", globals = { "_G" }, max_line_length = 150 }
files["GFS_Bank/Locales.lua"] = { max_line_length = false }
