-- What the addon does to the text of a message. No game API but the friend list: tested alone.
local _, ns = ...
local L, Try = ns.L, ns.Try

local Text = {}
ns.Text = Text

-- "[2. Trade - City]" -> "[2. Trade]", "[Party Leader]" -> "[PL]". The link stays, so a click still opens
-- the channel.
function Text.Short(text, event)
  local kind = event:match("^CHAT_MSG_(.+)$")
  local label = L.SHORT[kind]
  if label then
    return (text:gsub("(|Hchannel:[^|]+|h)%[[^%]]*%]|h", function(link) return link .. "[" .. label .. "]|h" end, 1))
  end
  return (text:gsub("(|Hchannel:channel:%d+|h%[%d+%. [^%]]-) %- [^%]]*%]|h", "%1]|h", 1))
end

---------------------------------------------------------------------------
-- Web links: a click opens a window to copy them. The game's own links are left alone.
---------------------------------------------------------------------------
local LINK = "addon:GFS_Chat:"
local urls = {} -- the link only holds a number: an address may contain any character

local function Address(word)
  -- the punctuation after an address is not part of it
  local url, rest = word:match("^(.-)([%.,;:!%?%)%]'\"]*)$")
  if not (url:find("^https?://%S+%.%S+") or url:find("^www%.[%w%-]+%.%S+")) then return nil end
  urls[#urls + 1] = url
  return ("|cff66bbff|H%s%d|h[%s]|h|r%s"):format(LINK, #urls, url, rest)
end

function Text.Links(text)
  if not text:find("://", 1, true) and not text:find("www.", 1, true) then return text end
  local out, at = {}, 1
  -- word by word, outside the game's links and colour codes (they hold a "|")
  while true do
    local from, to = text:find("%S+", at)
    if not from then break end
    local word = text:sub(from, to)
    out[#out + 1] = text:sub(at, from - 1)
    out[#out + 1] = not word:find("|", 1, true) and Address(word) or word
    at = to + 1
  end
  return table.concat(out) .. text:sub(at)
end

function Text.LinkTarget(link)
  local n = type(link) == "string" and link:match("^" .. LINK .. "(%d+)")
  return n and urls[tonumber(n)]
end

---------------------------------------------------------------------------
-- Battle.net friends. The game gives a code instead of their name ("|Kq12|k"), good for this session
-- only: the battle tag is kept in its place.
---------------------------------------------------------------------------
local tags = {} -- [code] = battle tag

function Text.LearnFriend(code, accountID)
  if type(code) ~= "string" or not accountID then return nil end
  local info = Try(C_BattleNet and C_BattleNet.GetAccountInfoByID, accountID)
  local tag = info and ns.Plain(info.battleTag)
  if type(tag) == "string" and tag ~= "" then tags[code] = tag end
  return tags[code]
end

local function Short(tag) return (tag:gsub("#%d+$", "")) end

-- A friend's name as a link that opens an answer, or plain text when they are not in the list any more.
function Text.Friend(tag)
  for i = 1, Try(BNGetNumFriends) or 0 do
    local info = Try(C_BattleNet and C_BattleNet.GetFriendAccountInfo, i)
    if info and ns.Plain(info.battleTag) == tag then
      local name = info.accountName
      return ("|HBNplayer:%s:%d:0:BN_WHISPER:%s|h[%s]|h"):format(name, info.bnetAccountID, name, name)
    end
  end
  return "[" .. Short(tag) .. "]"
end

-- To the saved file and back. The number of the message in a player's link is dropped: the game gives
-- the same numbers to other messages later, and uses them to report a player.
function Text.Save(text)
  text = text:gsub("|HBNplayer:([^:|]*|K[^|]*|k)[^|]*.-|h(.-)|h", function(code, shown)
    local tag = tags[code] or tags[shown:match("|K[^|]*|k") or ""]
    return tag and "\1" .. tag .. "\1" or nil
  end)
  return (text:gsub("(|Hplayer:[^:|]+:)%d+", "%10"))
end

function Text.Load(text) return (text:gsub("\1([^\1]*)\1", Text.Friend)) end

-- Without links, colours nor pictures, to be copied.
function Text.Plain(text)
  text = text:gsub("|K[^|]*|k", function(code) return tags[code] and Short(tags[code]) end)
  return (text:gsub("|H.-|h(.-)|h", "%1"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn.-:", ""):gsub("|r", "")
    :gsub("|T.-|t", ""):gsub("|A.-|a", ""))
end

---------------------------------------------------------------------------
-- Words to watch for
---------------------------------------------------------------------------
-- Part of a word? Accented letters are bytes above 127.
local function Letter(byte) return byte and (byte > 127 or string.char(byte):find("%w") ~= nil) end

function Text.HasWord(text, word)
  text, word = text:lower(), word:lower()
  local from, to = text:find(word, 1, true)
  while from do
    if not Letter(from > 1 and text:byte(from - 1)) and not Letter(text:byte(to + 1)) then return true end
    from, to = text:find(word, to + 1, true)
  end
  return false
end

-- "tank, clé donjon" -> { "tank", "clé donjon" }
function Text.Words(list)
  local out = {}
  for word in (list or ""):gmatch("[^,;]+") do
    word = word:match("^%s*(.-)%s*$")
    if word ~= "" then out[#out + 1] = word end
  end
  return out
end
