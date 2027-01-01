-- The buffs the class puts on its allies: who misses which.
local _, ns = ...
local Read, Book, Auras = ns.Read, ns.Book, ns.Auras

local Others = {}
ns.Others = Others

function Others.Slots() return ns.Class().others or {} end

-- "group" (the player and the group), "self" or "none"; for the blessings "auto", a blessing's key or
-- "none".
function Others.Choice(slot)
  return ns.char.others[slot.key] or (slot.off and "none") or (slot.blessing and "auto") or "group"
end

-- The aura of a buff, the version for several people included.
local function auraOf(auras, buff)
  return Auras.Find(auras, buff[2]) or Auras.Find(auras, buff[3])
end

-- The blessings to try on a unit, the best first: the one chosen for everyone, else the last one the
-- player gave them, then those of their class.
local function blessings(slot, name, class)
  local choice, order = Others.Choice(slot), {}
  if choice ~= "auto" and choice ~= "none" then
    order[1] = choice
  else
    order[1] = ns.char.blessed[name or ""]
    for _, key in ipairs(ns.BLESSINGS[class or ""] or ns.BLESSINGS_ELSE) do order[#order + 1] = key end
  end
  local byKey, list = {}, {}
  for _, buff in ipairs(slot.buffs) do byKey[buff[1]] = buff end
  for _, key in ipairs(order) do list[#list + 1] = byKey[key] end
  return list
end

-- The blessing a unit misses: nil when it has one from the player.
local function missingBlessing(slot, unit, auras, class)
  local name = ns.FullName(unit)
  for _, buff in ipairs(slot.buffs) do
    local aura = auraOf(auras, buff)
    if aura and aura.mine then
      -- strangers are too many to remember
      local ours = unit == "player" or unit:find("^party") or unit:find("^raid")
      if name and aura.source and ours then ns.char.blessed[name] = buff[1] end
      return Auras.EndsSoon(aura) and buff or nil, true
    end
  end
  for _, buff in ipairs(blessings(slot, name, class)) do
    if Book.Knows(buff[2]) and not auraOf(auras, buff) then return buff, false end
  end
end

-- The buff of a slot that a unit misses, and whether it only runs out soon.
local function missing(slot, unit, auras)
  local _, class = Read(UnitClass, unit)
  if slot.blessing then return missingBlessing(slot, unit, auras, class) end
  if slot.manaOnly and ns.NO_MANA[class or ""] then return nil end
  local buff = slot.buffs[1]
  if not Book.Knows(buff[2]) then return nil end
  local aura = auraOf(auras, buff)
  if not aura then return buff, false end
  if Auras.EndsSoon(aura) then return buff, true end
end

-- The player's own flag: a buff on someone flagged for PvP would flag them too.
local function wouldFlag(unit)
  return Read(UnitIsPVP, unit) == true and Read(UnitIsPVP, "player") == false
end

-- Whether a unit other than the player can be buffed at all, else why not (WHY_<word> in Locales.lua).
function Others.Reachable(unit)
  if Read(UnitExists, unit) ~= true or Read(UnitIsConnected, unit) == false
    or Read(UnitIsVisible, unit) == false then
    return false, "AWAY"
  end
  if Read(UnitCanAssist, "player", unit) == false then return false, "ENEMY" end
  if wouldFlag(unit) then return false, "PVP" end
  if Read(UnitIsDeadOrGhost, unit) == true then return false, "DEAD" end -- last: Raise.lua relies on it
  return true
end

-- Whether a spell reaches a unit. The game often has no answer: then whether they could be followed
-- (about 28 yards, the buffs reaching 30).
local FOLLOW = 4
function Others.InRange(id, unit)
  local answer = Read(C_Spell.IsSpellInRange, id, unit)
  if answer == nil then answer = Read(CheckInteractDistance, unit, FOLLOW) end
  return answer ~= false
end

local function wanted(slot, scope)
  local choice = Others.Choice(slot)
  return choice ~= "none" and (scope == "self" or choice ~= "self")
end

-- What to cast on a unit: the spell ID and whether it is a renewal; nil for nothing, then why not.
-- scope: "self", "group" or "stranger". covered: [slot] = true for what one cast for several will give.
function Others.For(unit, scope, covered)
  local auras = Auras.Of(unit)
  if not auras then return nil, nil, "HIDDEN" end
  local renewal
  local why = "HAS"
  for _, slot in ipairs(Others.Slots()) do
    if wanted(slot, scope) and not (covered and covered[slot]) then
      local buff, soon = missing(slot, unit, auras)
      local id = buff and Book.Rank(buff[2], unit ~= "player" and Read(UnitLevel, unit) or nil)
      if buff and not id then
        why = "LEVEL"
      elseif id and Book.Unusable(id) then
        why = "UNUSABLE"
      elseif id and unit ~= "player" and not Others.InRange(id, unit) then
        why = "RANGE"
      elseif id then
        if not soon then return id, false end
        renewal = renewal or id
      end
    end
  end
  if renewal then return renewal, true end
  return nil, nil, why
end

-- The group's units, without the player.
function Others.Units()
  local units = {}
  if IsInRaid() then
    for i = 1, GetNumGroupMembers() do
      if Read(UnitIsUnit, "raid" .. i, "player") ~= true then units[#units + 1] = "raid" .. i end
    end
  else
    for i = 1, GetNumSubgroupMembers() do units[#units + 1] = "party" .. i end
  end
  return units
end

-- One cast for several people, which costs a reagent: worth it from that many who miss the buff.
local MANY = 3

-- It reaches the whole group; a paladin's, everyone of one class. Returns { [unit] = { [slot] = true } }
-- for what these casts will give.
local function collectTogether(add, units)
  local covered = {}
  for _, slot in ipairs(Others.Slots()) do
    local casts, order, blessed = {}, {}, {}
    for _, unit in ipairs(units) do
      local auras = (unit == "player" or Others.Reachable(unit)) and Auras.Of(unit)
      if auras and wanted(slot, unit == "player" and "self" or "group") then
        local _, class = Read(UnitClass, unit)
        class = slot.blessing and class or ""
        local buff, there = missing(slot, unit, auras)
        -- a blessing for the whole class would take the place of the one the player gave them
        if slot.blessing and there then blessed[class] = true end
        local many = buff and not there and buff[3]
        if many and Book.Knows(many) and Others.InRange(Book.Rank(many), unit) then
          local key = buff[1] .. ":" .. class
          if not casts[key] then
            casts[key] = { spell = many, class = class, units = {}, level = math.huge }
            order[#order + 1] = key
          end
          local one = casts[key]
          one.units[#one.units + 1] = unit
          local level = Read(UnitLevel, unit) or 0
          if level > 0 then one.level = math.min(one.level, level) end
        end
      end
    end
    for _, key in ipairs(order) do
      local one = casts[key]
      local id = #one.units >= MANY and not blessed[one.class] and Book.Rank(one.spell, one.level)
      if id and Book.Usable(id) then
        add({ key = "together:" .. key, unit = one.units[1], spell = id, rank = "group", reason = "TOGETHER",
          name = ns.L.TOGETHER:format(#one.units), class = one.class })
        for _, unit in ipairs(one.units) do
          covered[unit] = covered[unit] or {}
          covered[unit][slot] = true
        end
      end
    end
  end
  return covered
end

-- own, group: whom to look at; together: whether one cast may be for several.
function Others.Collect(add, own, group, together)
  if #Others.Slots() == 0 then return end
  local units, covered = group and Others.Units() or {}, {}
  if together and #units > 0 then
    local everyone = { unpack(units) }
    if own then everyone[#everyone + 1] = "player" end
    covered = collectTogether(add, everyone)
  end
  if own then
    local id, soon = Others.For("player", "self", covered.player)
    if id then
      add({ key = "self:" .. Book.Name(id), unit = "player", spell = id, rank = "own", soon = soon })
    end
  end
  for _, unit in ipairs(units) do
    if Others.Reachable(unit) then
      local id, soon = Others.For(unit, "group", covered[unit])
      if id then
        add({ key = "group:" .. (ns.FullName(unit) or unit), unit = unit, spell = id, rank = "group", soon = soon })
      end
    end
  end
end

-- The names of every buff a class gives to others, to know a present when the player gets one.
function Others.IsClassBuff(name)
  for _, class in pairs(ns.Classes) do
    for _, slot in ipairs(class.others or {}) do
      for _, buff in ipairs(slot.buffs) do
        if name == Book.Name(buff[2]) or name == Book.Name(buff[3]) then return true end
      end
    end
  end
  return false
end
