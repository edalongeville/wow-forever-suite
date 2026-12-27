-- Pure logic (no WoW API): what each of the player's characters owns, as saved in
-- GFS_BagsDB.characters, keyed by GUID:
--   { name, class, race, sex, ruleset, guild, money, bags, equipped, bank }
-- where each place is a table [itemID] = count, nil when it was never seen. Unit-tested in
-- spec/characters_spec.lua.
local _, ns = ...

local Characters = {}
ns.Characters = Characters

Characters.PLACES = { "bags", "equipped", "bank" } -- display order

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

-- The guilds these characters are in, each once, by name.
function Characters.Guilds(all, guilds, currentGUID)
  local seen, list = {}, {}
  for _, entry in ipairs(Characters.List(all, currentGUID)) do
    local key = entry.char.guild
    if key and guilds[key] and not seen[key] then
      seen[key] = true
      list[#list + 1] = guilds[key]
    end
  end
  table.sort(list, function(a, b) return a.name < b.name end)
  return list
end

-- What a guild's bank holds, all tabs together: [itemID] = count.
function Characters.GuildItems(guild)
  local counts = {}
  for _, tab in pairs(guild.tabs) do
    for itemID, n in pairs(tab) do counts[itemID] = (counts[itemID] or 0) + n end
  end
  return counts
end

-- The banks that have the item among the guilds of these characters, by name: { name, count }.
function Characters.GuildBanks(all, guilds, itemID, currentGUID)
  local banks = {}
  for _, guild in ipairs(Characters.Guilds(all, guilds, currentGUID)) do
    local n = 0
    for _, tab in pairs(guild.tabs) do n = n + (tab[itemID] or 0) end
    if n > 0 then banks[#banks + 1] = { name = guild.name, count = n } end
  end
  return banks
end

-- Forgets the guilds none of the characters is in any more.
function Characters.DropGuilds(all, guilds)
  local used = {}
  for _, char in pairs(all) do if char.guild then used[char.guild] = true end end
  for key in pairs(guilds) do if not used[key] then guilds[key] = nil end end
end

-- What one character of the list has of the item in these places: its entry with
-- count, places = { { place, count }, ... }.
function Characters.Owned(entry, itemID, places)
  local owned = { guid = entry.guid, char = entry.char, current = entry.current, count = 0, places = {} }
  for _, place in ipairs(places) do
    local n = entry.char[place] and entry.char[place][itemID] or 0
    if n > 0 then
      owned.count = owned.count + n
      owned.places[#owned.places + 1] = { place = place, count = n }
    end
  end
  return owned
end

-- The characters that have the item, by name (Characters.Owned), and the total.
function Characters.Owners(all, itemID, currentGUID)
  local owners, total = {}, 0
  for _, entry in ipairs(Characters.List(all, currentGUID)) do
    local owned = Characters.Owned(entry, itemID, Characters.PLACES)
    if owned.count > 0 then
      owners[#owners + 1] = owned
      total = total + owned.count
    end
  end
  return owners, total
end
