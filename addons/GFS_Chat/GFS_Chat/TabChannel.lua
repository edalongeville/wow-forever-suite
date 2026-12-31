-- The channel each tab writes in: party chat in Group, guild chat in Guild, or the last one the player
-- used there, whispers aside. General: always /say, whatever was just used there. The other tabs keep
-- what the game remembers.
--
-- With one chat style each window has its own input box, with the other they share General's: what
-- counts is the box that Enter opens, and the tab on the screen.
--
-- Only attributes are written, only while the box is closed. The game reads them back free of the
-- addon's taint; a field of the box, or its UpdateHeader called from here, would carry it to the send.
local _, ns = ...
local Read, Try = ns.Read, ns.Try

local TabChannel = {}
ns.TabChannel = TabChannel

local HOME, INSTANCE = 1, 2 -- LE_PARTY_CATEGORY_*
local GROUP = "GROUP" -- remembered instead of the one that fits: party, raid or instance
local GROUP_KINDS = { PARTY = true, RAID = true, INSTANCE_CHAT = true }
local ATTRIBUTES = { "stickyType", "chatType", "tellTarget", "channelTarget" }

local applied = {} -- [box] = { key = tab, kind =, target = }: what was written in it
local own = {}     -- [box] = its attributes before that

local function Grouped() return Try(IsInGroup, HOME) or Try(IsInGroup, INSTANCE) end

-- What people in the player's group read now.
local function GroupKind()
  if Try(IsInGroup, INSTANCE) then return "INSTANCE_CHAT" end
  return Try(IsInRaid, HOME) and "RAID" or "PARTY"
end

local function Default(key)
  if key == "group" then return GroupKind() end
  return Try(IsInGuild) and "GUILD" or nil
end

-- The kind of message, and the number of the channel if it is one.
local function Wanted(key)
  if key == "general" then return "SAY" end
  local last = ns.char.channels[key]
  if not last then return Default(key) end
  local channel = last:match("^CHANNEL:(.+)")
  if channel then
    local id = Read(GetChannelName, channel)
    if id and id > 0 then return "CHANNEL", id end
    return Default(key)
  end
  if last == GROUP then return Grouped() and GroupKind() or Default(key) end
  if last == "RAID" and not Try(IsInRaid, HOME) or last == "INSTANCE_CHAT" and not Try(IsInGroup, INSTANCE)
    or last == "PARTY" and not Try(IsInGroup, HOME) then
    return Default(key)
  end
  return last
end

-- After a message, the game keeps its kind in the box.
local function Learn(box)
  local was = applied[box]
  if was.key == "general" then return end
  local kind = Read(box.GetAttribute, box, "stickyType")
  local target = kind == "CHANNEL" and Read(box.GetAttribute, box, "channelTarget") or nil
  if not kind or kind == was.kind and target == was.target or kind:find("WHISPER", 1, true) then return end
  if kind == "SAY" and not Grouped() and (was.key == "group" or GROUP_KINDS[was.kind]) then
    return -- alone, the game falls back to it
  end
  if kind == "CHANNEL" then
    local _, name = Read(GetChannelName, target)
    if not name then return end
    kind = "CHANNEL:" .. name
  elseif kind == GroupKind() then
    kind = GROUP
  end
  ns.char.channels[was.key] = kind
end

local function Write(box, kind, target)
  for _, name in ipairs({ "stickyType", "chatType" }) do
    if Read(box.GetAttribute, box, name) ~= kind then box:SetAttribute(name, kind) end
  end
  if target then box:SetAttribute("channelTarget", target) end
end

local function SelectedKey()
  local id = ns.Tabs.Selected()
  if id == ns.Tabs.GENERAL then return "general" end
  for _, kind in ipairs(ns.Tabs.KINDS) do
    if id and ns.Tabs.Find(kind.key) == id then return kind.key end
  end
end

-- box: the one Enter opens, closed for now.
function TabChannel.Sync(box)
  if applied[box] then Learn(box) end
  local key = box.chatFrame and box.chatFrame.isDocked and SelectedKey()
  local kind, target
  if key then kind, target = Wanted(key) end
  if kind then
    if not applied[box] then
      own[box] = {}
      for _, name in ipairs(ATTRIBUTES) do own[box][name] = box:GetAttribute(name) end
    end
    Write(box, kind, target)
    applied[box] = { key = key, kind = kind, target = target }
  elseif applied[box] then
    for _, name in ipairs(ATTRIBUTES) do box:SetAttribute(name, own[box][name]) end
    applied[box], own[box] = nil, nil
  end
end
