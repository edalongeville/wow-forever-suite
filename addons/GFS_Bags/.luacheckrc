-- luacheck configuration for GFS Bags (Lua 5.1, as embedded in the WoW client).
std = "lua51"
max_line_length = 120
self = false -- methods are declared with ":" even when they do not use self

-- Globals the addon defines.
globals = {
  "GFS_BagsDB",     -- SavedVariables (account)
  "GFS_BagsCharDB", -- SavedVariablesPerCharacter
  "GFS_Bags_OnAddonCompartmentClick", -- named by the .toc
  "SlashCmdList",
  "SLASH_GFSBAGS1",
  "UISpecialFrames",   -- the window is added so Escape closes it
}

-- WoW API and global strings used (read only).
read_globals = {
  "GetCursorPosition", "IsMouseButtonDown",
  "EQUIP_CONTAINER", "EQUIP_CONTAINER_REAGENT", "EventRegistry", "GetInventoryItemLink", "GetInventoryItemQuality",
  "GetInventoryItemTexture", "IsInventoryItemLocked", "PickupBagFromSlot", "PutItemInBag",
  "GetCurrentGuildBankTab", "GetGuildBankItemInfo",
  "GetGuildBankItemLink", "GetGuildBankTabInfo", "GetGuildInfo",
  "GetNumGuildBankTabs", "IsInGuild", "ITEM_QUALITY_COLORS",
  "QueryGuildBankTab",
  "C_GameRules", "C_Texture", "CreateColor", "GetAddOnMetadata", "GetInventoryItemID", "GetRaceAtlas", "issecretvalue",
  "RAID_CLASS_COLORS", "Settings", "TooltipDataProcessor", "UnitClass", "UnitGUID", "UnitRace", "UnitSex",
  "BackdropTemplateMixin", "C_ActionBar", "C_AddOns", "C_Container", "C_Item", "C_NewItems", "C_Timer", "C_TooltipInfo", "ITEM_CREATED_BY", "UnitName", "CloseAllBags", "CooldownFrame_Set",
  "ClearCursor", "InCombatLockdown", "CreateFrame", "MerchantFrame", "Enum", "GameTooltip", "UIErrorsFrame", "GetCoinTextureString", "GetCursorInfo", "GetLocale", "GetTime", "GetMoney",
  "HandleModifiedItemClick", "IsModifiedClick", "ItemLocation", "NUM_BAG_SLOTS", "PlaySound", "SOUNDKIT", "NineSliceUtil", "SetPortraitToTexture", "NUM_CONTAINER_FRAMES", "NUM_REAGENTBAG_SLOTS",
  "SetItemButtonCount", "SetItemButtonDesaturated", "SetItemButtonQuality", "SetItemButtonTexture",
  "TEXTURE_ITEM_QUEST_BANG", "TEXTURE_ITEM_QUEST_BORDER", "ToggleAllBags", "UIParent",
  "UpdateContainerFrameAnchors", "hooksecurefunc", "tinsert",
}

files["GFS_Bags/Locales.lua"] = { max_line_length = false }

-- the specs stub the game's API, so they write the game's globals
files["spec/"] = { std = "+busted", globals = { "_G" }, allow_defined_top = true, max_line_length = 150,
  read_globals = { "ToggleAllBags", "ContainerFrame1", "ContainerFrame2", "ContainerFrameCombinedBags", "C_Container", "MerchantFrame", "SlashCmdList", "MerchantSellAllJunkButton" } }
