-- Pure logic (no WoW API): what each of the player's characters owns, as saved in
-- GFS_BagsDB.characters, keyed by GUID:
--   { name, class, race, sex, ruleset, guild, money, bags, equipped, bank, mail, auctions }
-- where a place is a table [itemID] = count, or for the mail and the auctions, which do not last, a
-- list of parcels { expires, items = { [itemID] = count } }; nil when it was never seen.
-- Unit-tested in spec/characters_spec.lua.
local _, ns = ...

local Characters = {}
ns.Characters = Characters

Characters.PLACES = { "bags", "equipped", "bank", "mail", "auctions" } -- display order
local PARCELS = { mail = true, auctions = true }

local function byName(a, b)
  local x, y = (a.char.name or ""):lower(), (b.char.name or ""):lower()
  if x ~= y then return x < y end
  return a.guid < b.guid
end

-- Characters of another ruleset (PvE, PvP...) cannot trade with this one: they are never added up.
-- A ruleset the game did not give (nil) matches every other one.
local function sameWorld(a, b)
  return a == nil or b == nil or a.ruleset == nil or b.ruleset == nil or a.ruleset == b.ruleset
end

-- Every character of the current one's ruleset, by name: { guid, char, current }.
function Characters.List(all, currentGUID)
  local list = {}
  for guid, char in pairs(all) do
    if sameWorld(char, all[currentGUID]) then
      list[#list + 1] = { guid = guid, char = char, current = guid == currentGUID }
    end
  end
  table.sort(list, byName)
  return list
end

-- How many of the item are in one of the character's places. A parcel past its end is not counted: a
-- letter went back to its sender, an auction was sold or is in the mailbox again.
local function countIn(char, place, itemID, now)
  local saved = char[place]
  if not saved then return 0 end
  if not PARCELS[place] then return saved[itemID] or 0 end
  local n = 0
  for _, parcel in ipairs(saved) do
    if parcel.expires > now then n = n + (parcel.items[itemID] or 0) end
  end
  return n
end

-- Forgets the parcels past their end, for every character.
function Characters.DropExpired(all, now)
  for _, char in pairs(all) do
    for place in pairs(PARCELS) do
      local kept = {}
      for _, parcel in ipairs(char[place] or {}) do
        if parcel.expires > now then kept[#kept + 1] = parcel end
      end
      if char[place] then char[place] = kept end
    end
  end
end

-- The GUID of the character a letter is addressed to: its full name, without case, the surname
-- after a space or a dash. Never the sender, nor a character of another ruleset.
function Characters.Find(all, name, currentGUID)
  if type(name) ~= "string" then return nil end
  local function plain(s) return (s:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%-", " "):lower()) end
  for _, entry in ipairs(Characters.List(all, currentGUID)) do
    if not entry.current and entry.char.name and plain(entry.char.name) == plain(name) then return entry.guid end
  end
end

-- The banks that have the item among the guilds of these characters, by name: { name, count }.
function Characters.GuildBanks(all, guilds, itemID, currentGUID)
  local seen, banks = {}, {}
  for _, entry in ipairs(Characters.List(all, currentGUID)) do
    local key = entry.char.guild
    local guild = key and not seen[key] and guilds[key]
    if guild then
      seen[key] = true
      local n = 0
      for _, tab in pairs(guild.tabs) do n = n + (tab[itemID] or 0) end
      if n > 0 then banks[#banks + 1] = { name = guild.name, count = n } end
    end
  end
  table.sort(banks, function(a, b) return a.name < b.name end)
  return banks
end

-- Forgets the guilds none of the characters is in any more.
function Characters.DropGuilds(all, guilds)
  local used = {}
  for _, char in pairs(all) do if char.guild then used[char.guild] = true end end
  for key in pairs(guilds) do if not used[key] then guilds[key] = nil end end
end

-- The characters that have the item, by name, and the total:
-- { guid, char, current, count, places = { { place, count }, ... } }.
function Characters.Owners(all, itemID, currentGUID, now)
  local owners, total = {}, 0
  for _, entry in ipairs(Characters.List(all, currentGUID)) do
    entry.count, entry.places = 0, {}
    for _, place in ipairs(Characters.PLACES) do
      local n = countIn(entry.char, place, itemID, now)
      if n > 0 then
        entry.count = entry.count + n
        entry.places[#entry.places + 1] = { place = place, count = n }
      end
    end
    if entry.count > 0 then
      owners[#owners + 1] = entry
      total = total + entry.count
    end
  end
  return owners, total
end
