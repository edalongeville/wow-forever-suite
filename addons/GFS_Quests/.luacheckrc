-- luacheck configuration for GFS Quests (Lua 5.1, as embedded in the WoW client).
std = "lua51"
max_line_length = 120
self = false

-- Globals the addon defines.
globals = {
  "GFS_MapBar", -- Shared/MapBar.lua
  "GFS_QuestsDB", "GFS_QuestsCharDB", -- SavedVariables
  "GFS_Quests_OnAddonCompartmentClick", -- named by the .toc
  "SlashCmdList",
  "SLASH_GFSQUESTS1",
}

-- WoW API used (read only).
read_globals = {
  "C_QuestLine", "C_Reputation", "C_SpellBook", "GetProfessionInfo", "GetProfessions", "HBD_PINS_WORLDMAP_SHOW_CONTINENT",
  "IsPlayerSpell", "LibStub",
  "PlaySound", "SOUNDKIT", "UIParent", "UnitFactionGroup", "UnitLevel", "UnitQuestTrivialLevelRange", "WorldMapFrame",
  "InCombatLockdown",
  "C_Container", "C_Item", "C_Map", "C_QuestLog", "C_Timer", "Enum", "EventRegistry", "GameTooltip",
  "GetCursorPosition", "GetInstanceInfo", "GetQuestDifficultyColor", "GetQuestLogSpecialItemInfo", "GetQuestUiMapID", "GetRealZoneText",
  "NUM_BAG_SLOTS", "NUM_TOTAL_EQUIPPED_BAG_SLOTS", "TooltipDataProcessor", "UnitClass", "UnitOnTaxi", "UnitRace",
  "hooksecurefunc", "UIErrorsFrame",
  -- the game's list of tracked quests
  "ObjectiveTrackerHeaderFont", "ObjectiveTrackerLineFont", "ObjectiveTrackerManager",
  "C_AddOns", "CreateColor", "C_Texture", "CreateFontFamily", "CreateFrame", "GetAddOnMetadata", "GetLocale", "issecretvalue", "Settings",
}

files["spec/"] = { std = "+busted", globals = { "_G" } }
files["GFS_Quests/Locales.lua"] = { max_line_length = false }
files["GFS_Quests/Data.lua"] = { max_line_length = false } -- generated
-- run in a clone of QuestieDB, with its loader
files["tools/generate-data.lua"] = { read_globals = { "GetLibQuestieDB" } }
exclude_files = { "GFS_Quests/Libs/" }
