-- Bringing back the dead, out of combat: the group, then the strangers in sight (Strangers.lua).
local _, ns = ...
local Read, Book, Others = ns.Read, ns.Book, ns.Others

local Raise = {}
ns.Raise = Raise

-- Whether the player's class has such a spell, and the best rank they know.
function Raise.Class() return ns.RAISE[select(2, Read(UnitClass, "player")) or ""] end
function Raise.Spell()
  local id = Raise.Class()
  return id and Book.Rank(id)
end

-- The spell for a unit, nil unless it lies dead in reach with nobody raising it yet. Nothing for a
-- released spirit: the game tells where it is, not where the body lies.
function Raise.For(unit)
  local id = Raise.Spell()
  if not id or Book.Unusable(id) then return nil end
  local _, why = Others.Reachable(unit)
  if why ~= "DEAD" or Read(UnitIsGhost, unit) == true or Read(UnitIsFeignDeath, unit) == true
    or Read(UnitHasIncomingResurrection, unit) == true or not Others.InRange(id, unit) then
    return nil
  end
  return id
end

function Raise.Collect(add)
  if not Raise.Spell() then return end
  for _, unit in ipairs(Others.Units()) do
    local id = Raise.For(unit)
    if id then
      add({ key = "raise:" .. (ns.FullName(unit) or unit), unit = unit, spell = id, rank = "raise" })
    end
  end
end
