-- The tabs: Group and Guild, windows of the game's own chat, and the switch to the group tab in
-- instances.
--
-- Creating only writes the game's saved chat settings: the game builds the windows itself, at the
-- next loading of the interface. Built from here, their tables would carry the addon's taint into the
-- game's handling of chat, which then fails on the messages Forever hides from addons.
local _, ns = ...
local L, Read, Try = ns.L, ns.Read, ns.Try

local Tabs = {}
ns.Tabs = Tabs

local WHISPERS = { "WHISPER", "BN_WHISPER" }
local GENERAL_ID, FIRST_FREE, LAST = 1, 4, 10 -- 2 is the combat log, 3 the voice transcription

Tabs.GENERAL = GENERAL_ID

-- groups[1] is also what a window must show to be taken for that tab
Tabs.KINDS = {
  { key = "group", name = L.TAB_GROUP, groups = {
    "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER", "RAID_WARNING", "INSTANCE_CHAT", "INSTANCE_CHAT_LEADER",
    "SAY", "EMOTE", "YELL",
  } },
  { key = "guild", name = L.TAB_GUILD, groups = { "GUILD", "OFFICER", "GUILD_ACHIEVEMENT" } },
}

function Tabs.Frame(id) return id and _G["ChatFrame" .. id] end

-- name, whether the window is in use, its place in the row of tabs
local function Info(id)
  local name, _, _, _, _, _, shown, _, docked = Try(GetChatWindowInfo, id)
  return name or "", (shown or docked) and true or false, docked
end
Tabs.Info = Info

local function Shows(id, group)
  for _, g in ipairs({ Try(GetChatWindowMessages, id) }) do
    if g == group then return true end
  end
  return false
end

-- The window of a kind of tab: the one the addon created, or one of that name made by the player.
function Tabs.Find(key)
  for _, kind in ipairs(Tabs.KINDS) do
    if kind.key == key then
      local ours = ns.char.tabs[key]
      if ours and select(2, Info(ours)) and Shows(ours, kind.groups[1]) then return ours end
      for id = FIRST_FREE, LAST do
        local name, used = Info(id)
        if used and name:lower() == kind.name:lower() and Shows(id, kind.groups[1]) then return id end
      end
    end
  end
end

-- The first tab besides General that shows whispers.
function Tabs.Whispers()
  for id = FIRST_FREE, LAST do
    if select(2, Info(id)) and Shows(id, "WHISPER") then return id end
  end
end

function Tabs.Missing()
  local out = {}
  for _, kind in ipairs(Tabs.KINDS) do
    if not Tabs.Find(kind.key) then out[#out + 1] = kind end
  end
  return out
end

local function Write(id, kind, place)
  local _, size, r, g, b, alpha = Try(GetChatWindowInfo, GENERAL_ID)
  for _, group in ipairs({ Try(GetChatWindowMessages, id) }) do Try(RemoveChatWindowMessages, id, group) end
  local channels = { Try(GetChatWindowChannels, id) } -- name, zone, name, zone...
  for i = 1, #channels, 2 do Try(RemoveChatWindowChannel, id, channels[i]) end
  Try(SetChatWindowName, id, kind.name)
  if size and size > 0 then Try(SetChatWindowSize, id, size) end
  if r then Try(SetChatWindowColor, id, r, g, b) end
  if alpha then Try(SetChatWindowAlpha, id, alpha) end
  for _, group in ipairs(kind.groups) do Try(AddChatWindowMessages, id, group) end
  Try(SetChatWindowLocked, id, true)
  Try(SetChatWindowDocked, id, place)
  Try(SetChatWindowShown, id, true)
end

-- Writes the missing tabs. Returns false when nothing was done.
local function WriteMissing()
  local missing = Tabs.Missing()
  local free, place = {}, 0
  for id = GENERAL_ID, LAST do
    local _, used, docked = Info(id)
    if docked then place = math.max(place, tonumber(docked) or 0) end
    if id >= FIRST_FREE and not used then free[#free + 1] = id end
  end
  if #free < #missing then
    ns.Print(L.TABS_NO_ROOM:format(#missing))
    return false
  end
  for i, kind in ipairs(missing) do
    Write(free[i], kind, place + i)
    ns.char.tabs[kind.key] = free[i]
  end
  return true
end

-- The button of the settings.
function Tabs.Create()
  if #Tabs.Missing() == 0 then
    ns.Print(L.TABS_ALREADY)
    return false
  end
  if not WriteMissing() then return false end
  ReloadUI()
  return true
end

-- Adds to a window the kinds of messages it lacks; true when there were some.
local function Complete(id, groups)
  local added = false
  for _, group in ipairs(groups) do
    if not Shows(id, group) then
      Try(AddChatWindowMessages, id, group)
      added = true
    end
  end
  return added
end

-- What versions before 0.1.8 made otherwise: a Group tab without raid nor instance chat, and General
-- without the guild chat and whispers taken out of it.
local function Repair()
  local group, changed = Tabs.Find("group"), false
  if group then changed = Complete(group, Tabs.KINDS[1].groups) end
  if ns.char.tabs.guild then changed = Complete(GENERAL_ID, Tabs.KINDS[2].groups) or changed end
  if ns.char.tabs.private then changed = Complete(GENERAL_ID, WHISPERS) or changed end
  return changed
end

-- Versions before 0.2.4 put the whispers in Group: they have their own tabs, or General.
local function MoveWhispers()
  local group, changed = Tabs.Find("group"), false
  for _, kind in ipairs(WHISPERS) do
    if group and Shows(group, kind) then
      Try(RemoveChatWindowMessages, group, kind)
      changed = true
    end
  end
  return changed and (Complete(GENERAL_ID, WHISPERS) or true) -- shown somewhere, whatever the game's setting
end

-- Once per character: the tabs are there by default, and a tab closed later stays closed. The game only
-- lets a click reload the interface: without it, the tabs come at the next login.
local MADE = 3
function Tabs.First()
  local made = ns.char.made
  if made == MADE then return end
  ns.char.made = MADE
  local changed = made ~= 2 and Repair()
  if made then changed = MoveWhispers() or changed end
  if not made and #Tabs.Missing() > 0 then changed = WriteMissing() or changed end
  if not changed then return end
  local f = ns.Window("GFS_ChatReload", ns.TITLE, nil, 340, 130)
  local text = f:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  text:SetPoint("TOP", 0, -40)
  text:SetWidth(300)
  text:SetText(L.TABS_READY)
  local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  b:SetSize(200, 24)
  b:SetPoint("BOTTOM", 0, 16)
  b:SetText(L.TABS_RELOAD)
  b:SetScript("OnClick", function() ReloadUI() end)
  f.reload = b
  f:Show()
end

---------------------------------------------------------------------------
-- The group tab in instances
---------------------------------------------------------------------------
local function Selected()
  local frame = Try(FCFDock_GetSelectedWindow, _G.GENERAL_CHAT_DOCK)
  return frame and frame:GetID()
end
Tabs.Selected = Selected

local function Select(id)
  local frame = Tabs.Frame(id)
  if not frame or not frame.isDocked or Selected() == id then return end
  Try(FCF_SelectDockFrame, frame)
end
Tabs.Select = Select

-- Once on the way in, once on the way out: the player's own clicks in between stand. A reload shows
-- General again, so it counts as a way in.
function Tabs.Follow(reloaded)
  local char, inside = ns.char, select(1, Read(IsInInstance)) and true or false
  if not ns.db.autoGroup then
    char.before = nil
    return
  end
  local group = Tabs.Find("group")
  if inside and group and (not char.before or reloaded) then
    char.before = char.before or Selected() or GENERAL_ID
    Select(group)
  elseif not inside and char.before then
    if group and Selected() == group then Select(char.before) end
    char.before = nil
  end
end
