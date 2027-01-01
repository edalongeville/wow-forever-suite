-- luacheck configuration for GFS Buffs (Lua 5.1, as embedded in the WoW client).
std = "lua51"
max_line_length = 120
self = false

-- Globals the addon defines.
globals = {
  "GFS_BuffsDB", "GFS_BuffsCharDB", -- SavedVariables
  "GFS_Buffs_OnAddonCompartmentClick", -- named by the .toc
  "SlashCmdList",
  "SLASH_GFSBUFFS1",
}

-- WoW API used (read only).
read_globals = {
  "GFS_ChatBar", -- Shared/ChatBar.lua
  "C_Container", "C_Item", "C_Minimap", "C_NamePlateManager", "CheckInteractDistance", "C_PetInfo", "C_Secrets", "C_Spell", "C_Texture", "C_SpellBook", "C_UnitAuras", "Enum",
  "GameTooltip", "GetBindingKey", "GetBindingText", "GetFlyoutInfo", "GetFlyoutSlotInfo", "GetInventoryItemID",
  "GetNumGroupMembers", "GetNumSubgroupMembers", "GetTime", "GetUnitSpeed", "InCombatLockdown", "IsInRaid", "IsMounted",
  "IsResting", "IsShiftKeyDown", "IsStealthed", "RAID_CLASS_COLORS", "UIParent", "UNKNOWNOBJECT",
  "UnitAffectingCombat", "UnitCanAssist", "UnitCastingInfo", "UnitChannelInfo", "UnitClass", "UnitExists",
  "UnitGUID", "UnitHasIncomingResurrection", "UnitInParty", "UnitInRaid", "UnitInVehicle", "UnitIsConnected", "UnitIsDead", "UnitIsDeadOrGhost",
  "UnitIsFeignDeath", "UnitIsGhost", "UnitIsPlayer", "UnitIsPVP", "UnitIsUnit", "UnitIsVisible", "UnitLevel", "UnitName",
  "UnitOnTaxi",
  "C_AddOns", "CreateColor", "CreateFrame", "GetAddOnMetadata", "GetLocale", "issecretvalue", "Settings",
}

files["GFS_Buffs/Shared/"] = { ignore = { ".*" } }
files["spec/"] = { std = "+busted", globals = { "_G" } }
files["spec/helpers.lua"] = { max_line_length = 130 }
files["GFS_Buffs/Locales.lua"] = { max_line_length = false }
