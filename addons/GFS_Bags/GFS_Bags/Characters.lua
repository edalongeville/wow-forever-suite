-- Pure logic (no WoW API): what each of the player's characters owns, as saved in
-- GFS_BagsDB.characters, keyed by GUID:
--   { name, class, race, sex, ruleset, money, bags, equipped, bank }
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

-- The characters that have the item, by name, and the total:
-- { guid, char, current, count, places = { { place, count }, ... } }.
function Characters.Owners(all, itemID, currentGUID)
  local owners, total = {}, 0
  for _, entry in ipairs(Characters.List(all, currentGUID)) do
    entry.count, entry.places = 0, {}
    for _, place in ipairs(Characters.PLACES) do
      local n = entry.char[place] and entry.char[place][itemID] or 0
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
