-- Events, saved settings and /gfschat.
local ADDON, ns = ...
local L = ns.L

local DEFAULTS = {
  autoGroup = true, shortNames = false, history = true, alerts = true, words = "",
  channel = true, emotesLocked = false,
  gameMenu = true, texture = true,
}

local function initDB()
  GFS_ChatDB = GFS_ChatDB or {}
  for key, value in pairs(DEFAULTS) do
    if GFS_ChatDB[key] == nil then GFS_ChatDB[key] = value end
  end
  GFS_ChatDB.places = GFS_ChatDB.places or {} -- of the windows, by name
  GFS_ChatCharDB = GFS_ChatCharDB or {}
  for _, key in ipairs({ "tabs", "history", "waiting", "channels" }) do
    GFS_ChatCharDB[key] = GFS_ChatCharDB[key] or {}
  end
  ns.db, ns.char = GFS_ChatDB, GFS_ChatCharDB
end

local events = {}

function events.ADDON_LOADED(name)
  if name ~= ADDON then return end
  initDB()
  ns.Options.Build()
  ns.GameMenu.Start()
  ns.Buttons.Build()
  ns.MenuAlert.Start()
  ns.Lines.Start()
  ns.Background.Start()
  ns.InputArea.Start()
  ns.Texture.Start()
  ns.TabRow.Start()
  ns.Channel.Start()
  ns.Glow.Watch()
end

function events.PLAYER_ENTERING_WORLD(login, reload)
  if login then ns.History.Forget() end
  -- the game sets its chat windows up, and hears from Battle.net, just after this event
  C_Timer.After(1, function()
    if reload then ns.History.Reloaded() end
    ns.Background.First()
    ns.Background.FollowTexture()
    ns.Tabs.First()
    ns.TabRow.Refresh()
    ns.Tabs.Follow(reload)
    ns.Channel.Refresh()
  end)
end

function events.UPDATE_CHAT_COLOR()
  ns.TabRow.PaintAll()
  ns.Channel.Refresh()
end

function events.GROUP_ROSTER_UPDATE() ns.Channel.Refresh() end
function events.CHANNEL_UI_UPDATE() ns.Channel.Refresh() end
function events.PLAYER_GUILD_UPDATE() ns.Channel.Refresh() end

local function whisper(event)
  events[event] = function(...) ns.History.Whisper(event, ...) end
end
whisper("CHAT_MSG_WHISPER")
whisper("CHAT_MSG_WHISPER_INFORM")
whisper("CHAT_MSG_BN_WHISPER")
whisper("CHAT_MSG_BN_WHISPER_INFORM")

local frame = CreateFrame("Frame")
frame:SetScript("OnEvent", function(_, event, ...) events[event](...) end)
for event in pairs(events) do frame:RegisterEvent(event) end

-- A click on the addon's entry in the game's add-on menu by the minimap (## AddonCompartmentFunc
-- in the .toc, which can only name a global).
function GFS_Chat_OnAddonCompartmentClick()
  ns.Options.Open()
end

local function Status()
  local found = {}
  for _, kind in ipairs(ns.Tabs.KINDS) do
    found[#found + 1] = kind.name .. ": " .. tostring(ns.Tabs.Find(kind.key) or "-")
  end
  local hiding = ns.Read(C_ChatInfo and C_ChatInfo.InChatMessagingLockdown)
  ns.Print(("version %s, tabs %s"):format(ns.Options.Version(), table.concat(found, ", ")))
  print(("  messages read %d, hidden by the game %d, hiding now: %s"):format(
    ns.Lines.seen, ns.Lines.hidden, hiding == nil and "unknown" or tostring(hiding)))
end

SLASH_GFSCHAT1 = "/gfschat"
SlashCmdList.GFSCHAT = function(msg)
  local cmd = (msg or ""):lower():match("^%s*(%S*)")
  if cmd == "" then
    ns.Options.Open()
  elseif cmd == "emotes" then
    ns.Emotes.Toggle()
  elseif cmd == "copy" then
    ns.Copy.Toggle()
  elseif cmd == "status" then
    Status()
  else
    ns.Print("\n" .. L.HELP)
  end
end
