-- Always tells, at the left of the input box, where the next message goes: the words and the colour
-- the game shows there once the box is open ("Say:", "Party:", "[2. Trade]:"...). While the player
-- types, the game's own words are there instead.
--
-- Follows the box through the game's own events for addons and hooksecurefunc, one frame later. Never by
-- a script hook on it (HookScript): that one runs in the middle of the game's own handling of the box,
-- which then writes with the addon's taint, and Forever refuses to send in a boss fight or a battleground.
local _, ns = ...
local Try = ns.Try

local Channel = {}
ns.Channel = Channel

local HOME, INSTANCE = 1, 2 -- LE_PARTY_CATEGORY_*

local frame, label

-- The channel the box will open on: the game falls back like this when the group is gone.
local function Kind(box)
  local kind = ns.Read(box.GetAttribute, box, "chatType") or "SAY"
  if kind == "PARTY" and not Try(IsInGroup, HOME) or kind == "RAID" and not Try(IsInRaid, HOME)
    or kind == "INSTANCE_CHAT" and not Try(IsInGroup, INSTANCE) then
    return "SAY"
  end
  return kind
end

-- Writes the label. A name the game hides can be shown, not read: it goes straight to the label.
local function Write(box)
  local kind = Kind(box)
  local color, text = ChatTypeInfo[kind], _G["CHAT_" .. kind .. "_SEND"]
  if kind == "WHISPER" or kind == "BN_WHISPER" then
    label:SetFormattedText(text, box:GetAttribute("tellTarget"))
  elseif kind == "EMOTE" then
    label:SetFormattedText(text, UnitName("player"))
  elseif kind == "CHANNEL" then
    local id, name, _, community = GetChannelName(box:GetAttribute("channelTarget"))
    if community then name = Try(ChatFrameUtil.ResolveChannelName, name) or name end
    color = ChatTypeInfo["CHANNEL" .. id]
    label:SetFormattedText(text, id, name)
  else
    label:SetText(text)
  end
  label:SetTextColor(color.r, color.g, color.b)
end

function Channel.Refresh()
  if not frame then return end
  local box = Try(ChatFrameUtil and ChatFrameUtil.ChooseBoxForSend)
  local open = box and box:IsVisible() and (box:HasFocus() or box.header and box.header:IsShown())
  if box and not open then Try(ns.TabChannel.Sync, box) end
  frame:SetShown(ns.db.channel and box and not open and true or false)
  if not frame:IsShown() then return end
  frame:ClearAllPoints()
  frame:SetPoint("LEFT", box, "LEFT", 15, 0) -- the place of the game's words
  if not pcall(Write, box) then frame:Hide() end
end

local waiting = false
function Channel.Later()
  if waiting then return end
  waiting = true
  C_Timer.After(0, function()
    waiting = false
    Channel.Refresh()
  end)
end

function Channel.Start()
  frame = CreateFrame("Frame", nil, UIParent)
  frame:SetSize(1, 14)
  frame:SetFrameStrata("MEDIUM")
  label = frame:CreateFontString(nil, "ARTWORK", "ChatFontNormal")
  label:SetPoint("LEFT")
  Channel.frame, Channel.label = frame, label

  for _, event in ipairs({ "Show", "Hide", "FocusGained", "FocusLost" }) do
    Try(function() EventRegistry:RegisterCallback("ChatFrame.OnEditBox" .. event, Channel.Later, Channel) end)
  end
  if type(FCFDock_SelectWindow) == "function" then hooksecurefunc("FCFDock_SelectWindow", Channel.Later) end
  Channel.Refresh()
end
