-- Players out of the group who just gave the player a class buff: they are offered one in return.
local _, ns = ...
local Plain, Read, Others = ns.Plain, ns.Read, ns.Others

local Gifts = {}
ns.Gifts = Gifts

local KEPT = 120 -- seconds during which a present may be returned
local PLATES = 40
local owed = {} -- [GUID] = until when

local function stranger(unit)
  return unit and Read(UnitIsPlayer, unit) == true and Read(UnitIsUnit, unit, "player") ~= true
    and Read(UnitInParty, unit) ~= true and Read(UnitInRaid, unit) == nil
end

-- The auras the game says were just added to the player. After a loading screen it sends them all at
-- once: those are not new.
function Gifts.Received(update)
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

-- { guid, unit } for those owed something who are in sight, the first to wait first.
local function inSight()
  local list, seen = {}, {}
  local function look(unit)
    local guid = Read(UnitGUID, unit)
    if not guid or not owed[guid] or seen[guid] then return end
    seen[guid] = true
    list[#list + 1] = { guid, unit }
  end
  look("target")
  for i = 1, PLATES do look("nameplate" .. i) end
  table.sort(list, function(a, b)
    if owed[a[1]] ~= owed[b[1]] then return owed[a[1]] < owed[b[1]] end
    return a[1] < b[1]
  end)
  return list
end

function Gifts.Collect(add)
  local now = GetTime()
  for guid, untilWhen in pairs(owed) do
    if now >= untilWhen then owed[guid] = nil end
  end
  if next(owed) == nil then return end
  for _, one in ipairs(inSight()) do
    local guid, unit = one[1], one[2]
    if stranger(unit) and Others.Reachable(unit) then
      local id, soon = Others.For(unit, "gift")
      if id and not soon then
        add({ key = "gift:" .. guid, unit = unit, spell = id, reason = "GIFT", rank = "gift", stranger = true })
      end
    end
  end
end
