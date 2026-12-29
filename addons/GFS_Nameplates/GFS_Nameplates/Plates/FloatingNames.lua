-- The game's floating names in capitals. With capitalhidden, players without a plate (a crowd) still
-- had them: the game setting for friendly players' names is turned off there and given back outside.
-- The previous value is saved (floatingnames) so that it survives a reload, and given back on logout.

local _, ns = ...
local Core = ns.Core
local P = ns.Plate

local Enabled, Field, Flag, Try, unitAPI = P.Enabled, P.Field, P.Flag, P.Try, P.unitAPI

local db -- GFS_NameplatesDB once ADDON_LOADED ran
P.onReady[#P.onReady + 1] = function(saved)
  db = saved
end

local FloatingNames = { cvar = "UnitNameFriendlyPlayerName" }

-- FloatingNames.Wanted is true in a capital with the addon and capitalhidden on.
function FloatingNames.Wanted()
  return Enabled() and Flag("capitalhidden") and Core.InCapital(unitAPI)
end

-- Switch turns the names off (want true) or gives the saved value back. A change the client refuses
-- (combat) is tried again on the next refresh. A value the player changed while the names were off is
-- left as it is.
local function Switch(want)
  if type(db) ~= "table" or (not want and db.floatingnames == nil) or (want and db.floatingnames ~= nil)
    or Try(InCombatLockdown) == true then
    return
  end
  local get, set = Field(C_CVar, "GetCVar"), Field(C_CVar, "SetCVar")
  local value = Try(get, FloatingNames.cvar)
  if value == nil then
    return
  end
  if want then
    if value ~= "0" then
      Try(set, FloatingNames.cvar, "0")
      if Try(get, FloatingNames.cvar) == "0" then
        db.floatingnames = value
      end
    end
    return
  end
  if value == "0" then
    Try(set, FloatingNames.cvar, db.floatingnames)
    if Try(get, FloatingNames.cvar) == "0" then
      return
    end
  end
  db.floatingnames = nil
end

function FloatingNames.Sync()
  Switch(FloatingNames.Wanted())
end

function FloatingNames.Restore()
  Switch(false)
end

P.FloatingNames = FloatingNames
