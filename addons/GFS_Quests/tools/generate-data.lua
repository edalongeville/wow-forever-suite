-- Writes GFS_Quests/Data.lua from a clone of QuestieDB (https://github.com/Questie/QuestieDB, GPL-3.0).
-- Run from the root of that clone, which brings its own offline loader:
--   cd <questiedb> && lua5.1 <suite>/addons/GFS_Quests/tools/generate-data.lua <commit> <output file>
-- Only what the addon needs is kept: no name nor text (the game gives them, in the player's language).
local commit, output = assert(arg[1], "QuestieDB commit"), assert(arg[2], "output file")

local client = dofile("emulator/client.lua")
local emulator = dofile("emulator/metadata.lua")
dofile("src/config.lua")
client.reset()
client.install({ expansion = "Forever" })
emulator.loadAddon("QuestieDB.toc", "QuestieDB", nil, "forever")
local lib = assert(GetLibQuestieDB(6, "GFS_Quests"))
local Quest, Npc, Object, Item = lib.Quest, lib.Npc, lib.Object, lib.Item

local ZoneDB = lib.Support.Get("ZoneDB")
local source = ZoneDB.private.areaIdToUiMapId
local areaToMap = type(source) == "string" and assert(loadstring(source))() or source

-- Dungeons and raids have no map on Forever: they go by their instance ID, negative among the maps.
-- QuestieDB gives several areas to some (the wings of the Scarlet Monastery), under one name.
local LAST_CLASSIC, FIRST_NEW = 533, 2784 -- between them: the instances of the other expansions
local areaToInstances, instances = {}, {}
do
  local areaOf, named, ids = ZoneDB.instanceIdToAreaId, {}, {}
  for area, dungeon in pairs(ZoneDB.private.dungeons) do
    named[dungeon[1]] = named[dungeon[1]] or {}
    table.insert(named[dungeon[1]], area)
  end
  for id in pairs(areaOf) do
    if id <= LAST_CLASSIC or id >= FIRST_NEW then ids[#ids + 1] = id end
  end
  table.sort(ids)
  local function add(area, id)
    areaToInstances[area] = areaToInstances[area] or {}
    areaToInstances[area][id] = true
  end
  for _, id in ipairs(ids) do
    local area = areaOf[id]
    instances[#instances + 1] = ("[%d]=%d"):format(id, area)
    local dungeon = ZoneDB.private.dungeons[area]
    for _, a in ipairs(dungeon and named[dungeon[1]] or { area }) do
      add(a, id)
      for _, other in ipairs(ZoneDB.private.dungeons[a] and ZoneDB.private.dungeons[a][2] or {}) do add(other, id) end
    end
  end
end

local function each(list, fn) for _, v in pairs(type(list) == "table" and list or {}) do fn(v) end end

local function joined(set)
  local ids = {}
  for id in pairs(set) do ids[#ids + 1] = id end
  table.sort(ids)
  return table.concat(ids, ",")
end

local function mapsOf(fill)
  local maps = {}
  local function areas(spawns)
    for area in pairs(spawns or {}) do
      if areaToMap[area] then maps[areaToMap[area]] = true end -- a dungeon's: the zone of its entrance
      for id in pairs(areaToInstances[area] or {}) do maps[-id] = true end
    end
  end
  local function add(entity)
    return function(id) areas(entity.spawns(type(id) == "table" and id[1] or id)) end
  end
  fill(add(Npc), add(Object), areas)
  return joined(maps)
end

local itemQuests = {} -- [item ID] = set of quest IDs
local function use(questID)
  return function(item)
    if type(item) == "table" then item = item[1] end
    if not item or item == 0 then return end
    itemQuests[item] = itemQuests[item] or {}
    itemQuests[item][questID] = true
  end
end

local quests = {}
for _, id in ipairs(Quest.GetAllIds()) do
  local goals, by = Quest.objectives(id) or {}, Quest.finishedBy(id) or {}
  local goalMaps = mapsOf(function(npc, object, areas)
    each(goals[1], npc)
    each(goals[2], object)
    each(goals[3], function(item)
      each(Item.npcDrops(item[1]), npc)
      each(Item.objectDrops(item[1]), object)
    end)
    each(goals[5], function(credit) each(credit[1], npc) end)
    local trigger = Quest.triggerEnd(id)
    areas(trigger and trigger[2])
  end)
  local turnInMaps = mapsOf(function(npc, object)
    each(by[1], npc)
    each(by[2], object)
  end)
  local exclusive = {}
  each(Quest.exclusiveTo(id), function(other) exclusive[other] = true end)
  quests[#quests + 1] = ("[%d]=%q"):format(id, table.concat({
    math.max(0, Quest.questLevel(id)), goalMaps, turnInMaps, ("%.0f"):format(Quest.requiredRaces(id)),
    ("%.0f"):format(Quest.requiredClasses(id)), Quest.specialFlags(id) % 2, joined(exclusive),
  }, ";"))
  each(goals[3], use(id))                 -- asked for
  each(Quest.requiredSourceItems(id), use(id)) -- needed on the way (a chest's key)
  use(id)(Quest.sourceItemId(id))         -- given with the quest
end

-- Where a quest is taken, and what it takes. Left out: quests that only an item starts (the item's
-- tooltip tells), repeatable ones, those of the seasonal events and of world events that came once
-- (nothing says when they are on), those the game never got ("<NYI>") and those for one
-- specialisation or rank of a profession.
local EVENTS = { [-22] = true, [-364] = true, [-365] = true, [-366] = true, [-368] = true, [-369] = true }
local MAX_PLACES = 3 -- a giver found in more places (any chicken) is nowhere in particular

local function placesOf(by)
  local places, seen, sides = {}, {}, {}
  local function add(entity, npc)
    return function(id)
      local here = {}
      for area, spots in pairs(entity.spawns(id) or {}) do
        for _, spot in ipairs(areaToMap[area] and spots or {}) do
          if spot[1] >= 0 and spot[2] >= 0 then -- negative: inside a dungeon without a map
            here[#here + 1] = ("%d:%.0f:%.0f"):format(areaToMap[area], spot[1] * 100, spot[2] * 100)
          end
        end
      end
      if #here == 0 or #here > MAX_PLACES then return end
      table.sort(here)
      for _, place in ipairs(here) do
        if not seen[place] then places[#places + 1] = place end
        seen[place] = true
      end
      sides[npc and Npc.friendlyToFaction(id) or "AH"] = true
    end
  end
  each(by[1], add(Npc, true))
  each(by[2], add(Object, false))
  local side = not sides.AH and not (sides.A and sides.H) and (sides.A and "A" or sides.H and "H") or nil
  return table.concat(places, ","), side
end

local offers = {}
for _, id in ipairs(Quest.GetAllIds()) do
  local places, side = placesOf(Quest.startedBy(id) or {})
  if places ~= "" and not EVENTS[Quest.zoneOrSort(id) or 0] and Quest.specialFlags(id) % 2 == 0
    and not (Quest.name(id) or ""):find("^<") and (Quest.requiredSpecialization(id) or 0) == 0
    and not next(Quest.requiredRanks(id) or {}) then
    local parts = { places, "l" .. (Quest.requiredLevel(id) or 0) }
    local function part(letter, value)
      if type(value) == "table" then value = table.concat(value, ",") end
      if value and value ~= 0 and value ~= "" then parts[#parts + 1] = letter .. value end
    end
    part("m", Quest.requiredMaxLevel(id))
    part("f", side)
    part("s", Quest.preQuestSingle(id))
    local group = {} -- a negative one (two warlock quests) has no documented meaning: ignored
    each(Quest.preQuestGroup(id), function(q) if q > 0 then group[#group + 1] = q end end)
    part("g", group)
    part("p", Quest.parentQuest(id))
    part("n", Quest.nextQuestInChain(id))
    part("b", Quest.breadcrumbForQuestId(id))
    part("u", Quest.availableUntilCompleted(id))
    part("w", Quest.availableStartingWith(id))
    part("d", Quest.disabledByQuest(id))
    part("k", Quest.requiredSkill(id))
    part("r", Quest.requiredMinRep(id))
    part("x", Quest.requiredMaxRep(id))
    part("t", Quest.requiredSpell(id))
    offers[#offers + 1] = ("[%d]=%q"):format(id, table.concat(parts, " "))
  end
end

local items, starts = {}, {}
for _, id in ipairs(Item.GetAllIds()) do
  local start = Item.startQuest(id)
  if start and start ~= 0 then starts[#starts + 1] = ("[%d]=%d"):format(id, start) end
  each(Item.relatedQuests(id), function(quest) use(quest)(id) end)
end
local ids = {}
for id in pairs(itemQuests) do ids[#ids + 1] = id end
table.sort(ids)
for _, id in ipairs(ids) do items[#items + 1] = ("[%d]=%q"):format(id, joined(itemQuests[id])) end

local races, raceIDs = {}, {}
for id in pairs(lib.Enum.raceMaskById) do raceIDs[#raceIDs + 1] = id end
table.sort(raceIDs)
for _, id in ipairs(raceIDs) do races[#races + 1] = ("[%d]=%.0f"):format(id, lib.Enum.raceMaskById[id]) end

-- several entries a line, to keep the file short without making it one unreadable line
local function lines(entries)
  local out, line = {}, ""
  for _, e in ipairs(entries) do
    if #line + #e > 110 then
      out[#out + 1] = "  " .. line
      line = ""
    end
    line = line .. e .. ","
  end
  out[#out + 1] = "  " .. line
  return table.concat(out, "\n")
end

local file = assert(io.open(output, "w"))
file:write(([[
-- GENERATED by tools/generate-data.lua: do not edit by hand.
-- Derived from QuestieDB (https://github.com/Questie/QuestieDB), commit %s, by the Questie contributors.
-- Licence: GNU General Public License version 3, see LICENSE and NOTICE.md.
local _, ns = ...

local Data = {}
ns.Data = Data

-- [quest ID] = "level;maps of its objectives;maps of who takes it back;races;classes;repeatable;exclusive with"
-- maps are uiMapIDs, or a dungeon's instance ID made negative; races and classes are bit masks (0: all)
Data.quests = {
%s
}

-- [item ID] = "the quests it is used for"
Data.items = {
%s
}

-- [item ID] = the quest it starts
Data.starts = {
%s
}

-- [quest ID] = "where it is taken, then what it takes", the parts separated by spaces.
-- Places: map:x:y (x and y in hundredths of a percent), separated by commas. Then a letter and its value:
--   l level, m level at most, f faction of who gives it (A or H), k skill line,rank,
--   r reputation at least (faction,value), x reputation below (faction,value), t spell known (negative: not known),
--   s one of these quests done, g all of these done, p this quest in progress,
--   w this quest in progress or done, n and b neither in progress nor done, u not done, d not in progress
Data.offers = {
%s
}

-- [instance ID] = its area ID, whose name the quest log uses as a heading
Data.instances = {
%s
}

-- [race ID] = its bit in the masks of races
Data.races = { %s }
]]):format(commit, lines(quests), lines(items), lines(starts), lines(offers), lines(instances),
  table.concat(races, ", ")))
file:close()
print(#quests .. " quests, " .. #items .. " items, " .. #starts .. " quest starters, " .. #offers .. " quests to take")
