-- luacheck configuration for GFS Chat (Lua 5.1, as embedded in the WoW client).
std = "lua51"
max_line_length = 120
self = false

-- Globals the addon defines.
globals = {
  "GFS_ChatDB", "GFS_ChatCharDB", -- SavedVariables
  "GFS_ChatBar", -- Shared/ChatBar.lua
  "GFS_Chat_OnAddonCompartmentClick", -- named by the .toc
  "SlashCmdList",
  "SLASH_GFSCHAT1",
}

-- WoW API used (read only).
read_globals = {
  "AddChatWindowMessages", "BNGetNumFriends", "C_BattleNet", "C_ChatInfo", "C_Timer", "DEFAULT_CHAT_FRAME",
  "CHAT_FRAMES", "ChatFrameUtil", "ChatTypeInfo", "ColorPickerFrame", "CURRENT_CHAT_FRAME_ID",
  "EventRegistry", "FCFDock_SelectWindow", "FCFTab_UpdateColors", "IsInGuild", "GetChannelName", "MicroMenu", "MicroMenuContainer", "IsInGroup", "IsInRaid",
  "FCF_GetChatWindowInfo", "FloatingChatFrame_UpdateBackgroundAnchors",
  "FCF_OpenNewWindow", "FCF_SetWindowAlpha", "FCF_SetWindowColor", "GENERAL_CHAT_DOCK",
  "date", "FCFDock_GetSelectedWindow", "FCF_SelectDockFrame", "FCF_SetTemporaryWindowType", "GameTooltip",
  "GetChatWindowChannels", "GetChatWindowInfo", "GetChatWindowMessages", "GetCVar", "hooksecurefunc",
  "InCombatLockdown", "InputUtil", "IsInInstance",
  "PlaySound", "ReloadUI", "RemoveChatWindowChannel", "RemoveChatWindowMessages",
  "SetChatWindowAlpha", "SetChatWindowColor", "SetChatWindowDocked", "SetChatWindowLocked", "SetChatWindowName",
  "SetChatWindowShown", "SetChatWindowSize", "SOUNDKIT", "time", "UIParent", "UISpecialFrames",
  "UnitFactionGroup", "UnitGUID", "UnitName",
  "C_AddOns", "ButtonFrameTemplate_HidePortrait", "CreateColor", "CreateFrame", "GetAddOnMetadata",
  "GetLocale", "HelpTip", "SetClampedTextureRotation", "issecretvalue", "Settings",
}

files["spec/"] = { std = "+busted", globals = { "_G" } }
files["GFS_Chat/Locales.lua"] = { max_line_length = false }
