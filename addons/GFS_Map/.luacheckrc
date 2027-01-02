-- luacheck configuration for GFS Map (Lua 5.1, as embedded in the WoW client).
std = "lua51"
max_line_length = 130
self = false -- methods are declared with ":" even when they do not use self

-- Third-party libraries, vendored as they are.
exclude_files = { "GFS_Map/Libs/" }

-- Globals the addon defines.
globals = {
  "GFS_MapDB", -- SavedVariables
  "GFS_MapBar", -- Shared/MapBar.lua
  "SlashCmdList",
  "StaticPopupDialogs",
  "SLASH_GFSMAP1",
  "GFS_MapCharDB", -- SavedVariablesPerCharacter
  "GFS_Map_OnAddonCompartmentClick", -- the .toc's AddonCompartmentFunc
}

-- WoW API, global strings and libraries used (read only).
read_globals = {
  "CreateColor", "C_TaxiMap", "InCombatLockdown",
  "C_Map", "C_Minimap", "C_SuperTrack", "C_Texture", "Minimap", "WorldMapFrame", "hooksecurefunc", "CreateFrame", "GameTooltip", "GetLocale", "LibStub",
  "UiMapPoint", "UIParent", "UnitFactionGroup", "UnitRace", "UnitLevel", "QuestDifficultyColors", "GetQuestDifficultyColor", "FACTION_ALLIANCE", "FACTION_HORDE",
  "HBD_PINS_WORLDMAP_SHOW_WORLD", "Enum", "Settings", "SettingsPanel", "PlaySound", "SOUNDKIT", "IsAltKeyDown", "StaticPopup_Show", "SAVE", "CANCEL", "DELETE", "C_AddOns", "GetAddOnMetadata",
}

files["GFS_Map/Locales.lua"] = { max_line_length = false }

-- the specs stub the game's API, so they write the game's globals
files["spec/"] = { std = "+busted", globals = { "_G" }, allow_defined_top = true, max_line_length = 150 }
