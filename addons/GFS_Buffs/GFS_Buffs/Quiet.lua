-- When the button stays away.
local _, ns = ...
local Read, Auras = ns.Read, ns.Auras

local Quiet = {}
ns.Quiet = Quiet

local settled = 0 -- when the world is as it seems again

-- After a loading screen, a fight or a ride, auras and the pet come back a moment later.
function Quiet.Settle(seconds) settled = math.max(settled, GetTime() + seconds) end

local function eating()
  local auras = Auras.Of("player")
  return auras ~= nil and (Auras.Find(auras, ns.FOOD) or Auras.Find(auras, ns.DRINK)) ~= nil
end

-- Whether nothing may be offered at all: a click would do nothing, or cut short what the player does.
function Quiet.Now()
  return InCombatLockdown()
    or GetTime() < settled
    or Read(UnitAffectingCombat, "player") == true
    or Read(UnitIsDeadOrGhost, "player") == true
    or Read(UnitIsFeignDeath, "player") == true
    or Read(UnitOnTaxi, "player") == true
    or Read(UnitInVehicle, "player") == true
    or Read(IsMounted) == true
    or Read(IsStealthed) == true
    or Read(UnitCastingInfo, "player") ~= nil
    or Read(UnitChannelInfo, "player") ~= nil
    or eating()
end

-- In a city or an inn, only presents are returned, unless the player asks for more.
function Quiet.Resting() return not ns.account.cities and Read(IsResting) == true end
