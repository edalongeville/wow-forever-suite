-- The quests this character can take now, from Data.lua, and where.
local _, ns = ...
local Read, Try = ns.Read, ns.Try
local QuestData, QuestLog = ns.QuestData, ns.QuestLog

local Offers = {}
ns.Offers = Offers

local function Done(id) return QuestLog.Status(id) == "done" end
local function Current(id)
  local status = QuestLog.Status(id)
  return status == "active" or status == "ready"
end

-- Done, or another one of the same either-or is.
local function Settled(id)
  if Done(id) then return true end
  for _, other in ipairs(QuestData.Exclusive(id)) do if Done(other) then return true end end
  return false
end

local function Any(ids, test)
  for id in ids:gmatch("%d+") do if test(tonumber(id)) then return true end end
  return false
end

local function Rank(skill)
  for _, index in pairs({ Try(GetProfessions) }) do
    local _, _, rank, _, _, _, line = Try(GetProfessionInfo, index)
    if ns.Plain(line) == skill then return ns.Plain(rank) or 0 end
  end
  return 0
end

local function Standing(faction)
  local data = Try(C_Reputation and C_Reputation.GetFactionDataByID, faction)
  return data and ns.Plain(data.currentStanding) or 0
end

local function Known(spell)
  return Read(C_SpellBook and C_SpellBook.IsSpellKnown, spell) or Read(IsPlayerSpell, spell) or false
end

local function Pair(value)
  local a, b = value:match("^(%d+),(%-?%d+)$")
  return tonumber(a), tonumber(b)
end

-- What each letter of a line of Data.offers asks for.
local RULES = {
  l = function(v, me) return me.level >= tonumber(v) end,
  m = function(v, me) return me.level <= tonumber(v) end,
  f = function(v, me) return not me.side or me.side == v end,
  s = function(v) return Any(v, Done) end,
  g = function(v) return not Any(v, function(id) return not Settled(id) end) end,
  p = function(v) return Current(tonumber(v)) end,
  w = function(v) return Current(tonumber(v)) or Done(tonumber(v)) end,
  n = function(v) return not (Current(tonumber(v)) or Done(tonumber(v))) end,
  u = function(v) return not Done(tonumber(v)) end,
  d = function(v) return not Current(tonumber(v)) end,
  k = function(v)
    local skill, rank = Pair(v)
    return Rank(skill) >= rank
  end,
  r = function(v)
    local faction, value = Pair(v)
    return Standing(faction) >= value
  end,
  x = function(v)
    local faction, value = Pair(v)
    return Standing(faction) < value
  end,
  t = function(v)
    local spell = tonumber(v)
    if spell < 0 then return not Known(-spell) end
    return Known(spell)
  end,
}
RULES.b = RULES.n

local SIDE = { Alliance = "A", Horde = "H" }
local function Me()
  return { level = Read(UnitLevel, "player") or 0, side = SIDE[Read(UnitFactionGroup, "player") or ""],
    grey = Read(UnitQuestTrivialLevelRange, "player") }
end

local function CanTake(id, line, me)
  if QuestLog.Status(id) ~= "none" or not QuestData.ForMe(id) then return false end
  for _, other in ipairs(QuestData.Exclusive(id)) do if Current(other) then return false end end
  for letter, value in line:gmatch(" (%a)(%S+)") do
    if not RULES[letter](value, me) then return false end
  end
  return true
end

-- Too low to give experience worth the walk: grey in the quest log.
local function Grey(id, me)
  local level = QuestData.Level(id)
  return level and me.grey and me.level - level > me.grey or false
end

local byMap -- [map] = { quest ID, ... }: where each quest is taken does not change
local function OnMap(map)
  if not byMap then
    byMap = {}
    for id, line in pairs(ns.Data.offers) do
      local seen = {}
      for m in line:match("^%S+"):gmatch("(%d+):%d+:%d+") do
        m = tonumber(m)
        if not seen[m] then
          byMap[m] = byMap[m] or {}
          table.insert(byMap[m], id)
          seen[m] = true
        end
      end
    end
  end
  return byMap[map] or {}
end

-- The quests the game itself shows on that map as to be taken.
local function Shown(map)
  local set = {}
  for _, info in ipairs(Try(C_QuestLine and C_QuestLine.GetAvailableQuestLines, map) or {}) do
    if not info.isHidden and ns.Plain(info.questID) then set[info.questID] = true end
  end
  return set
end

-- The places of a map where quests can be taken: { x, y (percent), quests = { { id, level, grey }, ... },
-- grey = all of them }. grey: with the grey quests.
function Offers.Look(map, grey)
  local me, shown = Me(), Shown(map)
  local places, at = {}, {}
  for _, id in ipairs(OnMap(map)) do
    local line = ns.Data.offers[id]
    local low = Grey(id, me)
    if (grey or not low) and not shown[id] and CanTake(id, line, me) then
      for x, y in line:match("^%S+"):gmatch("%f[%d]" .. map .. ":(%d+):(%d+)") do
        local key = x .. ":" .. y
        if not at[key] then
          at[key] = { x = x / 100, y = y / 100, quests = {}, grey = true }
          places[#places + 1] = at[key]
        end
        table.insert(at[key].quests, { id = id, level = QuestData.Level(id), grey = low })
        at[key].grey = at[key].grey and low
      end
    end
  end
  for _, place in ipairs(places) do
    table.sort(place.quests, function(a, b)
      if a.level ~= b.level then return (a.level or 0) < (b.level or 0) end
      return a.id < b.id
    end)
  end
  return places
end
