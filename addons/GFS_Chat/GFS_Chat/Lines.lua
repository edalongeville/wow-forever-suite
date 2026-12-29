-- Every message, right after the game has shown it in a chat window: short channel names, web links,
-- alerts, and the copy kept for the next reload.
--
-- A hook that runs after the game's AddMessage, never a replacement nor a message filter that changes
-- the text: the game's own handling of the message stays free of the addon, which matters for the
-- messages Forever hides from addons. Those are left exactly as they are.
local _, ns = ...
local Plain, Read, Try, Text = ns.Plain, ns.Read, ns.Try, ns.Text

local Lines = { seen = 0, hidden = 0 }
ns.Lines = Lines

local ALERT = { 1, 0.55, 0.1 }
-- where being named matters; a private message already has the game's sound
local WATCHED = {}
for _, kind in ipairs({
  "SAY", "YELL", "EMOTE", "GUILD", "OFFICER", "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER", "RAID_WARNING",
  "INSTANCE_CHAT", "INSTANCE_CHAT_LEADER", "CHANNEL", "COMMUNITIES_CHANNEL",
}) do WATCHED["CHAT_MSG_" .. kind] = true end

local function Mentioned(event, args)
  if not ns.db.alerts or not WATCHED[event] then return false end
  local said, guid = Plain(args[1]), Plain(args[12])
  if type(said) ~= "string" or (guid and guid == Read(UnitGUID, "player")) then return false end
  said = Text.Plain(said)
  local me = Read(UnitName, "player")
  if me and Text.HasWord(said, me) then return true end
  for _, word in ipairs(Text.Words(ns.db.words)) do
    if Text.HasWord(said, word) then return true end
  end
  return false
end

local rung -- the message that last made the sound: it may be shown in several tabs
local function Ring(lineID)
  if lineID and lineID == rung then return end
  rung = lineID
  Try(PlaySound, SOUNDKIT and SOUNDKIT.MAP_PING or 3175)
end

local function OnMessage(frame, text, r, g, b, _, _, _, event, args)
  if type(Plain(event)) ~= "string" or type(args) ~= "table" then return end -- not something someone said
  if Plain(text) == nil then
    Lines.hidden = Lines.hidden + 1
    return
  end
  Lines.seen = Lines.seen + 1
  local entry = frame.historyBuffer and frame.historyBuffer:GetEntryAtIndex(1)
  if not entry or Plain(entry.message) ~= text then return end

  if event:find("^CHAT_MSG_BN_WHISPER") then Text.LearnFriend(Plain(args[2]), Plain(args[13])) end
  local new = ns.db.shortNames and Text.Short(text, event) or text
  if Mentioned(event, args) then
    r, g, b = unpack(ALERT)
    entry.r, entry.g, entry.b = r, g, b
    Ring(Plain(args[11]))
  end
  ns.History.Keep(frame, new, r, g, b)
  new = Text.Links(new)
  if new ~= text then entry.message = new end -- the game draws it at its next frame
end

local hooked = {}
function Lines.Hook(frame)
  if not frame or hooked[frame] or type(frame.AddMessage) ~= "function" then return end
  hooked[frame] = true
  hooksecurefunc(frame, "AddMessage", function(...) Try(OnMessage, ...) end)
  -- up and down recall what was typed, without Alt
  if frame.editBox then Try(frame.editBox.SetAltArrowKeyMode, frame.editBox, false) end
end

function Lines.Start()
  for id = 1, 10 do
    if id ~= 2 then Lines.Hook(ns.Tabs.Frame(id)) end
  end
  -- the window of one conversation, made when it starts
  if type(FCF_SetTemporaryWindowType) == "function" then
    hooksecurefunc("FCF_SetTemporaryWindowType", function(frame) Lines.Hook(frame) end)
  end
  -- a click on a web link
  hooksecurefunc("SetItemRef", function(link)
    local url = Text.LinkTarget(Plain(link))
    if url then ns.Copy.Show(url) end
  end)
end
