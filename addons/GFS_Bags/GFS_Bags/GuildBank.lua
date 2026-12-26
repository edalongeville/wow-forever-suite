-- The bank of the logged-in character's guild, read while it is open, in GFS_BagsDB.guilds:
--   [key] = { name, tabs = { [tab] = { [itemID] = count } } }
-- The game sends a tab's items only when asked: every tab the character may see is asked for once
-- at the opening.
local _, ns = ...
local Try, Plain = ns.Try, ns.Plain

local GuildBank = {}
ns.GuildBank = GuildBank

local SLOTS = 98 -- per tab (MAX_GUILDBANK_SLOTS_PER_TAB, local to the game's own window)
local isOpen, timer = false, false
local loaded = {} -- tabs whose items were seen since the opening

-- Which guild the character is in; kept as it was when the game does not know yet.
function GuildBank.Guild()
  local char = ns.Scan.Current()
  if not char then return end
  local name = Plain((Try(GetGuildInfo, "player")))
  if name then
    char.guild = (char.ruleset or "?") .. ":" .. name -- names are unique in a ruleset only
    ns.db.guilds[char.guild] = ns.db.guilds[char.guild] or { name = name, tabs = {} }
  elseif Plain(Try(IsInGuild)) == false then
    char.guild = nil
  end
  return char.guild and ns.db.guilds[char.guild]
end

local function eachTab(fn)
  for tab = 1, Plain(Try(GetNumGuildBankTabs)) or 0 do
    local _, _, viewable = Try(GetGuildBankTabInfo, tab)
    if Plain(viewable) then fn(tab) end
  end
end

-- An empty tab looks like one whose items have not arrived. It is believed empty when it is the one
-- on the screen or when it had items since the opening; otherwise what was saved stays.
local function read()
  timer = false
  local guild = isOpen and GuildBank.Guild()
  if not guild then return end
  local shown = Plain(Try(GetCurrentGuildBankTab))
  eachTab(function(tab)
    local counts = {}
    for slot = 1, SLOTS do
      local id = ns.ItemIDFromLink(Plain(Try(GetGuildBankItemLink, tab, slot)))
      if id then
        local _, count = Try(GetGuildBankItemInfo, tab, slot)
        counts[id] = (counts[id] or 0) + (Plain(count) or 1)
      end
    end
    if next(counts) then loaded[tab] = true end
    if loaded[tab] or tab == shown then guild.tabs[tab] = counts end
  end)
end

-- The game says so once per tab and per moved item: read once after a series.
function GuildBank.Changed()
  if timer or not isOpen then return end
  timer = true
  C_Timer.After(0.2, read)
end

function GuildBank.Opened(open)
  isOpen = open
  loaded = {}
  if open then eachTab(function(tab) Try(QueryGuildBankTab, tab) end) end
end
