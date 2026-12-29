-- The alphas that follow a unit's health.

local _, ns = ...
local Core = ns.Core
local P = ns.Plate

local Field, Method, unitAPI = P.Field, P.Method, P.unitAPI

-- healthCurve: the colour curve of Core.HealthCurve, built once (curveBuilt), nil if it cannot be.
local healthCurve, curveBuilt = nil, false

-- HealthAlpha returns true and the alpha unit's health bar should have (1 while hurt, 0 at full
-- health; a secret value on clients where health is secret: never read it, only pass it to
-- SetAlpha), or false when the client cannot give it (no curve API, an error).
local function HealthAlpha(unit)
  if not curveBuilt then
    curveBuilt = true
    healthCurve = Core.HealthCurve(unitAPI)
  end
  if healthCurve == nil then
    return false
  end
  return Core.HealthAlpha(unitAPI, unit, healthCurve)
end

-- DriveAlpha hands alpha (possibly secret) straight to part:SetAlpha under pcall; if that
-- fails, the part is faded (name-only). True when alpha was applied.
local function DriveAlpha(part, alpha)
  local fn = Field(part, "SetAlpha")
  if type(fn) == "function" and pcall(fn, part, alpha) then
    return true
  end
  Method(part, "SetAlpha", 0)
  return false
end

-- fullCurve: the opposite curve (Core.FULL_HEALTH_CURVE_POINTS), built once (fullBuilt) and only
-- when a compact plate first shows a level with the health curve; nil if it cannot be.
local fullCurve, fullBuilt = nil, false

-- FullHealthAlpha returns true and the alpha the name with the level should have (0 while hurt,
-- 1 at full health; secret where health is secret), or false when the client cannot give it.
local function FullHealthAlpha(unit)
  if not fullBuilt then
    fullBuilt = true
    fullCurve = Core.HealthCurve(unitAPI, Core.FULL_HEALTH_CURVE_POINTS)
  end
  if fullCurve == nil then
    return false
  end
  return Core.HealthAlpha(unitAPI, unit, fullCurve)
end

P.DriveAlpha = DriveAlpha
P.FullHealthAlpha = FullHealthAlpha
P.HealthAlpha = HealthAlpha
function P.HealthCurve()
  return healthCurve
end
