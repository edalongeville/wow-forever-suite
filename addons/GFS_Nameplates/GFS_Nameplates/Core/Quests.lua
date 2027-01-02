-- Which quest a unit is tied to and what is left to do to it, for the player and the party.

local _, ns = ...
local Core = ns.Core
local call, isSecret, read = ns.Ask.call, ns.Ask.isSecret, ns.Ask.read

-- OneTooltip returns api as it is for everything but unit's tooltip data (GetTooltipUnit), which the
-- client builds anew at each call: it is asked at most once, on the first use, for all the questions
-- below about unit (Core.UnitInfo). An error or a secret value reads as no data, as with call.
function Core.OneTooltip(api, unit)
  if type(api.GetTooltipUnit) ~= "function" then
    return api
  end
  local asked, data = false, nil
  return setmetatable({
    GetTooltipUnit = function()
      if not asked then
        asked, data = true, call(api, "GetTooltipUnit", unit)
      end
      return data
    end,
  }, { __index = api })
end

-- QuestLookup tells whether unit is tied to one of the player's active quests (an enemy to kill,
-- one that drops a quest item, an object to use, ...): api.IsRelatedToActiveQuest(unit), i.e.
-- C_QuestLog.UnitIsRelatedToActiveQuest. It returns the answer and its source:
--   "unit"    : the API answered true;
--   "none"    : not tied to a quest (also when the API raises an error or returns a secret value);
--   "missing" : the API does not exist on this client.
-- Anything unknown counts as "not tied to a quest".
function Core.QuestLookup(api, unit)
  if type(api) ~= "table" or type(api.IsRelatedToActiveQuest) ~= "function" then
    return false, "missing"
  end
  if type(unit) ~= "string" or unit == "" or isSecret(api, unit) then
    return false, "none"
  end
  if call(api, "IsRelatedToActiveQuest", unit) == true then
    return true, "unit"
  end
  return false, "none"
end

-- ObjectiveOpen tells whether a QuestObjective line of a unit's tooltip data (see
-- PartyQuestLookup) is an objective still to do: its completed field when it is a boolean, else
-- a "n/m" count in its leftText with n < m. Anything else (no completed field, no count, a secret
-- or unreadable value) counts as "not open".
function Core.ObjectiveOpen(api, line)
  local completed = read(api, line, "completed")
  if type(completed) == "boolean" then
    return not completed
  end
  local text = read(api, line, "leftText")
  if type(text) ~= "string" then
    return false
  end
  local done, total = text:match("(%d+)%s*/%s*(%d+)")
  done, total = tonumber(done), tonumber(total)
  return done ~= nil and total ~= nil and done < total
end

-- IsSelfName tells whether a QuestPlayer line's name (leftText) is the player's: the tooltip
-- writes the full name ("Brom Boutefeu", with the last name WoW: Forever characters have) while
-- UnitName("player") gives the first name only ("Brom"), so the name counts when it is selfName or
-- starts with selfName and a space. Forever names are unique, so another player's full name never
-- starts with the player's first name and a space.
function Core.IsSelfName(name, selfName)
  if type(name) ~= "string" or type(selfName) ~= "string" or selfName == "" then
    return false
  end
  return name == selfName or name:sub(1, #selfName + 1) == selfName .. " "
end

-- PartyQuestLookup tells whether unit is tied to an objective a party member still has to do,
-- read from the unit's tooltip data (api.GetTooltipUnit(unit), i.e. C_TooltipInfo.GetUnit: the
-- same lines the game shows on the mouseover tooltip). Its lines are walked in order with the
-- line types of api.TooltipLineTypes (Enum.TooltipDataLineType): a QuestTitle line starts a
-- quest with the player's own objectives, a QuestPlayer line (leftText: a name) starts the
-- objectives of that player, and a QuestObjective line under a QuestPlayer line naming someone
-- other than the player (api.UnitName("player")) counts when ObjectiveOpen says so. Only asked
-- in a group: api.IsInGroup() exactly false skips it. It returns the answer and its source:
--   "tooltip" : an open objective of a party member was found;
--   "none"    : no such objective (also when an API raises an error or returns a secret value);
--   "nogroup" : the player is not in a group (the tooltip is not read);
--   "missing" : the tooltip data API or one of the line types does not exist on this client.
-- Anything unknown counts as "not tied to a party member's quest".
function Core.PartyQuestLookup(api, unit)
  if type(api) ~= "table" or type(api.GetTooltipUnit) ~= "function" then
    return false, "missing"
  end
  local types = api.TooltipLineTypes
  local tTitle = read(api, types, "QuestTitle")
  local tPlayer = read(api, types, "QuestPlayer")
  local tObjective = read(api, types, "QuestObjective")
  if tPlayer == nil or tObjective == nil then
    return false, "missing"
  end
  if type(unit) ~= "string" or unit == "" or isSecret(api, unit) then
    return false, "none"
  end
  if type(api.IsInGroup) == "function" and call(api, "IsInGroup") == false then
    return false, "nogroup"
  end
  local data = call(api, "GetTooltipUnit", unit)
  local lines = read(api, data, "lines")
  if type(lines) ~= "table" then
    return false, "none"
  end
  local selfName = call(api, "UnitName", "player")
  if type(selfName) ~= "string" then
    selfName = nil
  end
  -- owner: nil for the player's own objectives, a name for another player's, false when the
  -- name could not be read (that player's objectives are skipped).
  local owner = nil
  for i = 1, 200 do
    local line = read(api, lines, i)
    if line == nil then
      break
    end
    local kind = read(api, line, "type")
    if kind ~= nil then
      if kind == tTitle then
        owner = nil
      elseif kind == tPlayer then
        local name = read(api, line, "leftText")
        if type(name) ~= "string" or name == "" then
          owner = false
        elseif Core.IsSelfName(name, selfName) then
          owner = nil
        else
          owner = name
        end
      elseif kind == tObjective and type(owner) == "string" and Core.ObjectiveOpen(api, line) then
        return true, "tooltip"
      end
    end
  end
  return false, "none"
end

-- StripCount returns an objective text without its "n/m" counts, spaces squeezed and trimmed, so
-- that a tooltip line and a quest log entry whose counts are a step apart still match.
function Core.StripCount(text)
  if type(text) ~= "string" then
    return nil
  end
  local s = text:gsub("%d+%s*/%s*%d+", ""):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
  return s
end

-- ObjectiveType returns the type ("monster", "item", "object", ...) of the objective of a quest
-- that a tooltip objective line's text stands for. objectives is
-- C_QuestLog.GetQuestObjectives(questID): a list of { text, type, finished }. The texts are
-- compared as they are (the tooltip and the quest log are written by the same client, in its own
-- language: no word of any language is looked for), then without their "n/m" counts; failing
-- both, the type shared by every unfinished objective of the quest, if they all share one. nil:
-- unknown (no objectives, a secret value, or no match).
function Core.ObjectiveType(api, objectives, text)
  if type(objectives) ~= "table" or type(text) ~= "string" then
    return nil
  end
  local list = {}
  for i = 1, 50 do
    local o = read(api, objectives, i)
    if o == nil then
      break
    end
    local kind, otext = read(api, o, "type"), read(api, o, "text")
    if type(kind) == "string" then
      list[#list + 1] = { kind = kind, text = type(otext) == "string" and otext or nil,
        finished = read(api, o, "finished") == true }
    end
  end
  for _, o in ipairs(list) do
    if o.text == text then
      return o.kind
    end
  end
  local bare = Core.StripCount(text)
  if bare and bare ~= "" then
    for _, o in ipairs(list) do
      if o.text and Core.StripCount(o.text) == bare then
        return o.kind
      end
    end
  end
  local only
  for _, o in ipairs(list) do
    if not o.finished then
      if only == nil then
        only = o.kind
      elseif only ~= o.kind then
        return nil
      end
    end
  end
  return only
end

-- GuessKind guesses the type of an objective that the player's quest log cannot type (a party
-- member's quest the player does not have: C_QuestLog.GetQuestObjectives needs the quest in the
-- log): a kill objective names the creature (the client writes "<unit name>: n/m" or "<unit name>
-- slain: n/m" in its own language), so an objective text holding the unit's name, as the tooltip
-- shows it, is a kill ("monster"), and any other one names an item to loot ("item"). No word of any
-- language is looked for. nil when the text or the name cannot be read.
function Core.GuessKind(text, unitName)
  local bare = Core.StripCount(text)
  if not bare or bare == "" or type(unitName) ~= "string" or unitName == "" then
    return nil
  end
  if bare:lower():find(unitName:lower(), 1, true) then
    return "monster"
  end
  return "item"
end

-- QuestKindLookup tells what is left to do to unit, for the player's own quests and for their
-- party members': kill it (an open "monster" objective) and / or loot a quest item from it (an
-- open "item" objective). From the unit's tooltip data (api.GetTooltipUnit, the mouseover
-- tooltip's lines, as PartyQuestLookup): a QuestTitle line carries the quest's ID (its id field)
-- and starts the player's own objectives, a QuestPlayer line naming someone else starts that
-- party member's, the player's own name (which the client lists in a group) the player's again,
-- an unreadable name nobody's (skipped). Each open QuestObjective line (ObjectiveOpen) gets its type
-- from ObjectiveType with api.GetQuestObjectives(questID): the player's quest log, which also
-- knows a party member's quest the player has too (their counts differ: ObjectiveType then
-- matches the text without them); other types (object, event, log...) count as neither. An
-- objective the log cannot type (a party member's quest the player does not have) is guessed from
-- its text and the unit's name (GuessKind; the name from the tooltip's UnitName line, else
-- api.UnitName(unit)). It returns kill, loot (the player's own), the source ("tooltip": at least
-- one kind typed by the quest log; "guessed": kinds found, none of them typed by the log; "none":
-- nothing, also when an API raises an error or returns a secret value; "missing": an API or a line
-- type does not exist on this client), partyKill, partyLoot and mineOpen (true when the tooltip
-- lists at least one open objective of the player's own, typed or not: the unit is then tied to
-- one of the player's quests, even when UnitIsRelatedToActiveQuest says no).
function Core.QuestKindLookup(api, unit)
  if type(api) ~= "table" or type(api.GetTooltipUnit) ~= "function"
    or type(api.GetQuestObjectives) ~= "function" then
    return false, false, "missing", false, false, false
  end
  local types = api.TooltipLineTypes
  local tTitle = read(api, types, "QuestTitle")
  local tPlayer = read(api, types, "QuestPlayer")
  local tObjective = read(api, types, "QuestObjective")
  if tTitle == nil or tObjective == nil then
    return false, false, "missing", false, false, false
  end
  if type(unit) ~= "string" or unit == "" or isSecret(api, unit) then
    return false, false, "none", false, false, false
  end
  local lines = read(api, call(api, "GetTooltipUnit", unit), "lines")
  if type(lines) ~= "table" then
    return false, false, "none", false, false, false
  end
  local selfName = call(api, "UnitName", "player")
  if type(selfName) ~= "string" then
    selfName = nil
  end
  -- The unit's name, for GuessKind: the tooltip's UnitName line, else UnitName(unit).
  local tName = read(api, types, "UnitName")
  local unitName
  -- found.self / found.party: the kinds found for the player and for party members; logged: at
  -- least one of them typed by the quest log.
  local found = { self = {}, party = {} }
  local logged, mineOpen = false, false
  -- quest: the current quest's ID (nil: none or unreadable); owner: whose objectives the lines
  -- are ("self", "party", or nil: nobody's).
  local quest, owner = nil, nil
  local objectives = {}
  for i = 1, 200 do
    local line = read(api, lines, i)
    if line == nil then
      break
    end
    local kind = read(api, line, "type")
    if kind ~= nil then
      if tName ~= nil and kind == tName and unitName == nil then
        local name = read(api, line, "leftText")
        unitName = type(name) == "string" and name or nil
      elseif kind == tTitle then
        local id = read(api, line, "id")
        quest, owner = type(id) == "number" and id or nil, "self"
      elseif tPlayer ~= nil and kind == tPlayer then
        local name = read(api, line, "leftText")
        if type(name) ~= "string" or name == "" then
          owner = nil
        elseif Core.IsSelfName(name, selfName) then
          owner = "self"
        else
          owner = "party"
        end
      elseif kind == tObjective and owner and quest and Core.ObjectiveOpen(api, line) then
        if owner == "self" then
          mineOpen = true
        end
        if objectives[quest] == nil then
          objectives[quest] = call(api, "GetQuestObjectives", quest) or false
        end
        local text = read(api, line, "leftText")
        local t = Core.ObjectiveType(api, objectives[quest], text)
        if t ~= nil then
          logged = true
        else
          if unitName == nil then
            local name = call(api, "UnitName", unit)
            unitName = type(name) == "string" and name or false
          end
          t = Core.GuessKind(text, unitName or nil)
        end
        if t == "monster" then
          found[owner].kill = true
        elseif t == "item" then
          found[owner].loot = true
        end
      end
    end
  end
  local mine, party = found.self, found.party
  local any = mine.kill or mine.loot or party.kill or party.loot
  local source = (any and logged and "tooltip") or (any and "guessed") or "none"
  return mine.kill == true, mine.loot == true, source, party.kill == true, party.loot == true, mineOpen
end

-- QuestKindTrace explains an answer of QuestKindLookup for /gfsnameplates debug: it returns a list of
-- strings saying what the client gave for unit's tooltip data and what could not be read (a
-- secret value, an error, a missing field), line by line (at most 14 lines). Diagnostic only: it
-- never changes what QuestKindLookup answers. Text fields are shown when readable, "secret" when
-- the client marks them so, "none" when absent.
function Core.QuestKindTrace(api, unit)
  local out = {}
  local function show(v)
    if type(api) == "table" and isSecret(api, v) then
      return "secret"
    elseif v == nil then
      return "none"
    elseif type(v) == "string" then
      return string.format("%q", v)
    end
    return tostring(v)
  end
  if type(api) ~= "table" or type(api.GetTooltipUnit) ~= "function" then
    return { "tooltip: C_TooltipInfo.GetUnit is missing" }
  end
  if type(unit) ~= "string" or unit == "" or isSecret(api, unit) then
    return { "tooltip: unit token unreadable" }
  end
  local ok, data = pcall(api.GetTooltipUnit, unit)
  if not ok then
    return { "tooltip: GetUnit raised an error: " .. tostring(data) }
  end
  if isSecret(api, data) then
    return { "tooltip: GetUnit returned a secret value" }
  end
  if type(data) ~= "table" then
    return { "tooltip: GetUnit returned " .. type(data) }
  end
  -- raw reads t[key] under pcall and keeps a secret value, to say that it is one.
  local function raw(t, key)
    local rok, v = pcall(function() return t[key] end)
    if rok then
      return v
    end
    return nil
  end
  local lines = raw(data, "lines")
  if isSecret(api, lines) or type(lines) ~= "table" then
    out[#out + 1] = "tooltip: data.lines is " .. (isSecret(api, lines) and "secret" or lines == nil and "missing"
      or type(lines))
    return out
  end
  local types = api.TooltipLineTypes
  local tTitle, tPlayer, tObjective = read(api, types, "QuestTitle"), read(api, types, "QuestPlayer"),
    read(api, types, "QuestObjective")
  local selfName = call(api, "UnitName", "player")
  out[#out + 1] = string.format("tooltip: data readable; QuestTitle/QuestPlayer/QuestObjective types %s/%s/%s; "
    .. "player name %s", show(tTitle), show(tPlayer), show(tObjective), show(selfName))
  for i = 1, 14 do
    local line = raw(lines, i)
    if line == nil or isSecret(api, line) then
      if i == 1 then
        out[#out + 1] = "tooltip: " .. (line == nil and "no line" or "the first line is secret")
      end
      break
    end
    local kind, text, id = raw(line, "type"), raw(line, "leftText"), raw(line, "id")
    local completed = raw(line, "completed")
    local note = ""
    if not isSecret(api, kind) and kind ~= nil and kind == tPlayer then
      if read(api, line, "leftText") == nil then
        note = " (name unreadable)"
      else
        note = Core.IsSelfName(read(api, line, "leftText"), type(selfName) == "string" and selfName or nil)
          and " (the player)" or " (other)"
      end
    elseif not isSecret(api, kind) and kind ~= nil and kind == tObjective then
      if type(read(api, line, "completed")) ~= "boolean" and type(read(api, line, "leftText")) ~= "string" then
        note = " (cannot tell)"
      else
        note = Core.ObjectiveOpen(api, line) and " (open)" or " (not open)"
      end
    end
    out[#out + 1] = string.format("  line %d: type %s, id %s, completed %s, text %s%s", i, show(kind), show(id),
      show(completed), show(text), note)
  end
  return out
end

-- questLogCounts counts the unfinished objectives of the player's quest log by type (item,
-- monster, other) and the ones it could not read (a secret value, an error, an objective without
-- a type). onMapOnly keeps the quests the client flags isOnMap (a boolean) and counts as
-- unreadable a quest whose flag is missing or secret. It returns the counts and the number of
-- quests counted, or nil when the quest log cannot be walked (missing APIs, unreadable count).
local function questLogCounts(api, onMapOnly)
  if type(api) ~= "table" or type(api.GetNumQuestLogEntries) ~= "function"
    or type(api.GetQuestLogInfo) ~= "function" or type(api.GetQuestObjectives) ~= "function" then
    return nil
  end
  local n = call(api, "GetNumQuestLogEntries")
  if type(n) ~= "number" then
    return nil
  end
  local counts = { item = 0, monster = 0, other = 0, unreadable = 0 }
  local quests = 0
  for i = 1, n do
    local info = call(api, "GetQuestLogInfo", i)
    local header = read(api, info, "isHeader")
    local id = read(api, info, "questID")
    local counted = true
    if onMapOnly and header == false then
      local onMap = read(api, info, "isOnMap")
      if type(onMap) ~= "boolean" then
        counts.unreadable = counts.unreadable + 1
        counted = false
      else
        counted = onMap
      end
    end
    if type(info) == "table" and header == false and type(id) == "number" and counted then
      quests = quests + 1
      local list = call(api, "GetQuestObjectives", id)
      if type(list) ~= "table" then
        counts.unreadable = counts.unreadable + 1
      else
        for j = 1, #list do
          local o = list[j]
          local finished, kind = read(api, o, "finished"), read(api, o, "type")
          if finished == false then
            if kind == "item" or kind == "monster" then
              counts[kind] = counts[kind] + 1
            elseif kind == nil then
              counts.unreadable = counts.unreadable + 1
            else
              counts.other = counts.other + 1
            end
          end
        end
      end
    end
  end
  return counts, quests
end

-- QuestLogSummary describes the player's quest log for /gfsnameplates debug: how many quests it holds and
-- how many unfinished objectives of each type, for the whole log and for the quests flagged
-- isOnMap, and how many could not be read. Diagnostic only, to see whether the quest log stays
-- readable where the unit's tooltip does not.
function Core.QuestLogSummary(api)
  local all, quests = questLogCounts(api, false)
  if not all then
    return "quest log: API missing or entry count unreadable"
  end
  local map, mapQuests = questLogCounts(api, true)
  return string.format("quest log: %d quest(s); unfinished objectives: %d item, %d monster, %d other, %d unreadable;"
    .. " on the map: %d quest(s), %d item, %d monster, %d other, %d unreadable", quests, all.item, all.monster,
    all.other, all.unreadable, mapQuests, map.item, map.monster, map.other, map.unreadable)
end

-- TooltipTextsSecret is true when unit's tooltip data lists a QuestObjective line whose text and
-- completed fields are both unreadable (a secret value), as in dungeons on the Forever client:
-- QuestKindLookup then cannot tell what the objective is.
function Core.TooltipTextsSecret(api, unit)
  if type(api) ~= "table" or type(api.GetTooltipUnit) ~= "function" or type(unit) ~= "string" or unit == ""
    or isSecret(api, unit) then
    return false
  end
  local tObjective = read(api, api.TooltipLineTypes, "QuestObjective")
  local lines = read(api, call(api, "GetTooltipUnit", unit), "lines")
  if tObjective == nil or type(lines) ~= "table" then
    return false
  end
  for i = 1, 200 do
    local line = read(api, lines, i)
    if line == nil then
      break
    end
    if read(api, line, "type") == tObjective and type(read(api, line, "completed")) ~= "boolean"
      and type(read(api, line, "leftText")) ~= "string" then
      return true
    end
  end
  return false
end

-- QuestLogGuess guesses what is left to do to a quest hostile whose tooltip cannot be read
-- (TooltipTextsSecret): the unfinished objectives of the quests the client flags isOnMap decide,
-- "monster" when they are all kills, "item" when they are all items to loot. Anything else (a
-- mix, another type, an unreadable objective or flag, no such objective, an unreadable quest log)
-- gives nil: the single chevron stays. It is a guess: the objective is not tied to the unit.
function Core.QuestLogGuess(api, unit)
  if not Core.TooltipTextsSecret(api, unit) then
    return nil
  end
  local c = questLogCounts(api, true)
  if not c or c.unreadable > 0 or c.other > 0 then
    return nil
  end
  if c.item > 0 and c.monster == 0 then
    return "item"
  elseif c.monster > 0 and c.item == 0 then
    return "monster"
  end
  return nil
end
