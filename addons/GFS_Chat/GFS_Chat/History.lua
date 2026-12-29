-- The messages of each chat window, kept across a /reload, and the private messages that came just
-- before one without an answer. Forgotten at the next login.
local _, ns = ...
local L, Plain, Try, Text = ns.L, ns.Plain, ns.Try, ns.Text

local History = {}
ns.History = History

local MAX = 128     -- as many as the game keeps in a window
local RECENT = 120  -- seconds: older messages were seen before the reload

-- Where a window's messages come back. The window of one conversation does not survive a reload.
local function Home(frame)
  if not frame.isTemporary then return frame:GetID() end
  if frame.chatType ~= "WHISPER" and frame.chatType ~= "BN_WHISPER" then return nil end
  -- in the other modes the message is in a normal window too
  if ns.Read(GetCVar, "whisperMode") ~= "popout" then return nil end
  return ns.Tabs.Find("private") or 1
end

function History.Keep(frame, text, r, g, b)
  local id = ns.db.history and Home(frame)
  if not id then return end
  local lines = ns.char.history[id] or {}
  ns.char.history[id] = lines
  lines[#lines + 1] = { text = Text.Save(text), r = r, g = g, b = b, at = time() }
  if #lines > MAX then table.remove(lines, 1) end
end

local function Restore(frame, lines)
  -- the game's own timestamps, when on, are already in the text
  local stamps = ns.Read(GetCVar, "showTimestamps")
  local stamped = stamps and stamps ~= "none"
  -- behind what is already there, from the newest to the oldest
  frame:BackFillMessage(L.HISTORY_LINE, 0.6, 0.6, 0.6)
  for i = #lines, 1, -1 do
    local line = lines[i]
    local text = Text.Links(Text.Load(line.text))
    if not stamped then text = "|cff808080" .. date("%H:%M", line.at) .. "|r " .. text end
    frame:BackFillMessage(text, line.r, line.g, line.b)
  end
end

---------------------------------------------------------------------------
-- Private messages without an answer: char.waiting[who] = { at = time, tag = battle tag or nil, name = }
---------------------------------------------------------------------------
function History.Whisper(event, _, sender, ...)
  sender = Plain(sender)
  if type(sender) ~= "string" then return end
  local tag
  if event:find("BN_WHISPER", 1, true) then
    tag = Text.LearnFriend(sender, Plain((select(11, ...)))) -- the 13th value of the event
    if not tag then return end
  end
  local who = (tag or sender):lower()
  if event:find("_INFORM$") then
    ns.char.waiting[who] = nil
  else
    ns.char.waiting[who] = { at = time(), tag = tag, name = sender }
  end
end

local function Remind()
  local now, any = time(), false
  for who, w in pairs(ns.char.waiting) do
    if now - w.at <= RECENT then
      any = true
      local name = w.tag and Text.Friend(w.tag) or ("|Hplayer:%s|h[%s]|h"):format(w.name, w.name)
      ns.Print(L.WAITING:format(name))
    end
    ns.char.waiting[who] = nil -- told once
  end
  if not any then return end
  Try(PlaySound, SOUNDKIT and SOUNDKIT.TELL_MESSAGE or 3081)
  local id = ns.Tabs.Find("private")
  if id then ns.Glow.Start(id) end
end

function History.Forget()
  ns.char.history, ns.char.waiting = {}, {}
end

function History.Reloaded()
  if not ns.db.history then return History.Forget() end
  for id, lines in pairs(ns.char.history) do
    local frame = ns.Tabs.Frame(id)
    if frame and select(2, ns.Tabs.Info(id)) and #lines > 0 then
      Try(Restore, frame, lines)
    else
      ns.char.history[id] = nil
    end
  end
  Remind()
end
