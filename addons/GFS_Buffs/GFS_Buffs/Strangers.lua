-- Players out of the group: those who just gave the player a class buff, offered one in return, and those
-- who only are around.
local _, ns = ...
local Plain, Read, Others = ns.Plain, ns.Read, ns.Others

local Strangers = {}
ns.Strangers = Strangers

local KEPT = 120 -- seconds during which a present may be returned
local PLATES = 40
local owed = {} -- [GUID] = until when

local LINGER = 3 -- seconds during which someone stays offered once out of sight: plates come and go
local recent = {} -- [GUID] = { at = when they were last in sight, offer }

local function stranger(unit)
  return unit and Read(UnitIsPlayer, unit) == true and Read(UnitIsUnit, unit, "player") ~= true
    and Read(UnitInParty, unit) ~= true and Read(UnitInRaid, unit) == nil
end

-- The auras the game says were just added to the player. After a loading screen it sends them all at
-- once: those are not new.
function Strangers.Received(update)
  if type(update) ~= "table" or Plain(update.isFullUpdate) == true then return end
  local added = Plain(update.addedAuras)
  if type(added) ~= "table" or #Others.Slots() == 0 then return end
  for _, aura in ipairs(added) do
    local name, source = Plain(aura.name), Plain(aura.sourceUnit)
    if name and source and stranger(source) and Others.IsClassBuff(name) then
      local guid = Read(UnitGUID, source)
      if guid then owed[guid] = GetTime() + KEPT end
    end
  end
end

-- { guid, unit } for the strangers in sight, those who gave a present first, the oldest one first. The
-- game only shows addons the players whose nameplate is on, the target and who is under the mouse.
local function inSight()
  local list, seen = {}, {}
  local function look(unit)
    local guid = stranger(unit) and Read(UnitGUID, unit)
    if not guid or seen[guid] then return end
    seen[guid] = true
    list[#list + 1] = { guid, unit, #list }
  end
  look("target")
  for i = 1, PLATES do look("nameplate" .. i) end
  look("mouseover")
  table.sort(list, function(a, b)
    local x, y = owed[a[1]] or math.huge, owed[b[1]] or math.huge
    if x ~= y then return x < y end
    return a[3] < b[3]
  end)
  return list
end

-- Whether someone who did nothing for the player is worth a suggestion: near, and in front of the camera.
-- Plates stay, and so do their units, for players behind it or far off. Walls are not told.
local TRADE, DUEL = 2, 3 -- as the game counts for these, about ten yards; either will do
local function near(unit)
  return Read(CheckInteractDistance, unit, TRADE) ~= false or Read(CheckInteractDistance, unit, DUEL) ~= false
end
local function passes(unit)
  if unit == "target" then return true end
  if not near(unit) then return false, "FAR" end
  if Read(C_NamePlateManager and C_NamePlateManager.IsNamePlateUnitBehindCamera, unit) == true then
    return false, "BEHIND"
  end
  return true
end

-- What to cast on a stranger, as a spell ID; nil for nothing, then why not.
local function verdict(unit, gift)
  local ok, why = true, nil
  if not gift then ok, why = passes(unit) end
  if ok then ok, why = Others.Reachable(unit) end
  if not ok then return nil, why end
  local id, soon, missing = Others.For(unit, "stranger")
  if soon then return nil, "HAS" end
  return id, missing
end

-- gifts: whether presents are returned; passers: whether anyone else around is offered a buff, or
-- raised.
function Strangers.Collect(add, gifts, passers)
  local now = GetTime()
  for guid, untilWhen in pairs(owed) do
    if now >= untilWhen then owed[guid] = nil end
  end
  local raise = passers and ns.account.raise and ns.Raise.Spell()
  if not raise and (#Others.Slots() == 0 or not (passers or gifts and next(owed))) then return end
  local function propose(offer)
    add({ key = offer.key, unit = offer.unit, spell = offer.spell, rank = offer.rank, stranger = true,
      name = offer.name, class = offer.class })
  end
  for _, one in ipairs(inSight()) do
    local guid, unit = one[1], one[2]
    local gift = gifts and owed[guid] ~= nil
    local raised = raise and ns.Raise.For(unit, raise)
    local id = raised or (gift or passers) and verdict(unit, gift)
    local name = ns.FullName(unit)
    if id and name then
      local _, class = Read(UnitClass, unit)
      recent[guid] = { at = now, offer = { key = "stranger:" .. guid, unit = unit, spell = id,
        rank = raised and "raise" or gift and "gift" or "passer", name = name, class = class } }
      propose(recent[guid].offer)
    else
      recent[guid] = nil
    end
  end
  for guid, one in pairs(recent) do
    if now - one.at > LINGER then
      recent[guid] = nil
    elseif one.at < now then
      one.offer.unit = nil -- the plate may be someone else's by now: by name only
      propose(one.offer)
    end
  end
end

-- For /gfsbuffs status: { name, why } for the strangers in sight who are not offered anything.
function Strangers.LeftOut()
  local list = {}
  for _, one in ipairs(inSight()) do
    local id, why = verdict(one[2], owed[one[1]] ~= nil)
    if not id then list[#list + 1] = { ns.FullName(one[2]) or one[2], why } end
  end
  return list
end
