-- The health of compact plates: whether it is missing, and the curves that turn it into an alpha.

local _, ns = ...
local Core = ns.Core
local call, isSecret = ns.Ask.call, ns.Ask.isSecret

-- HealthMissing is true when unit's health is known to be below its maximum
-- (UnitHealth < UnitHealthMax, both readable numbers, max > 0). Full health, a dead unit
-- (health 0 still counts as missing), a missing function, an error or a secret value give
-- false: an unknown health keeps compact mode's name-only plate.
function Core.HealthMissing(api, unit)
  if type(api) ~= "table" or type(unit) ~= "string" or unit == "" or isSecret(api, unit) then
    return false
  end
  local hp, max = call(api, "UnitHealth", unit), call(api, "UnitHealthMax", unit)
  if type(hp) ~= "number" or type(max) ~= "number" or hp ~= hp or max ~= max or max <= 0 then
    return false
  end
  return hp < max
end

-- HEALTH_CURVE_POINTS are the points (health fraction, alpha) of the colour curve that turns a
-- unit's health into the alpha of its health bar: 1 (shown) below full health, 0 at full health.
Core.HEALTH_CURVE_POINTS = { { 0, 1 }, { 0.999, 1 }, { 1, 0 } }

-- FULL_HEALTH_CURVE_POINTS are the opposite curve: alpha 0 below full health, 1 at full health.
-- It drives the name with the "(level)" suffix on a compact plate, which is shown only while the
-- health bar (and Blizzard's level beside it) is hidden.
Core.FULL_HEALTH_CURVE_POINTS = { { 0, 0 }, { 0.999, 0 }, { 1, 1 } }

-- HealthCurve builds the colour curve of points (default HEALTH_CURVE_POINTS; white, the alpha
-- of each point) with api.CreateColorCurve() (C_CurveUtil.CreateColorCurve) and
-- api.CreateColor(r, g, b, a), and returns it, or nil when either function is missing, raises an
-- error or returns nothing usable.
function Core.HealthCurve(api, points)
  points = points or Core.HEALTH_CURVE_POINTS
  if type(api) ~= "table" or type(api.CreateColorCurve) ~= "function" or type(api.CreateColor) ~= "function" then
    return nil
  end
  local ok, curve = pcall(api.CreateColorCurve)
  if not ok or isSecret(api, curve) then
    return nil
  end
  local kind = type(curve)
  if kind ~= "table" and kind ~= "userdata" then
    return nil
  end
  for _, p in ipairs(points) do
    local okColor, color = pcall(api.CreateColor, 1, 1, 1, p[2])
    if not okColor or color == nil or isSecret(api, color) then
      return nil
    end
    if not pcall(function() curve:AddPoint(p[1], color) end) then
      return nil
    end
  end
  return curve
end

-- HealthAlpha evaluates curve (see HealthCurve) at unit's health with
-- api.UnitHealthPercent(unit, false, curve) and returns true and the colour's alpha (GetRGBA's
-- 4th value), or false when the function is missing, raises an error or returns no colour. The
-- alpha may be a secret value: it is never read, compared, used in arithmetic or as a key here,
-- only returned, for the caller to hand straight to SetAlpha (under pcall).
function Core.HealthAlpha(api, unit, curve)
  if type(api) ~= "table" or type(unit) ~= "string" or unit == "" or isSecret(api, unit) or curve == nil
    or type(api.UnitHealthPercent) ~= "function" then
    return false
  end
  local ok, color = pcall(api.UnitHealthPercent, unit, false, curve)
  if not ok or isSecret(api, color) then
    return false
  end
  local kind = type(color)
  if kind ~= "table" and kind ~= "userdata" then
    return false
  end
  local okRGBA, _, _, _, alpha = pcall(function() return color:GetRGBA() end)
  if not okRGBA then
    return false
  end
  return true, alpha
end

-- LevelSuffix says how the "(level)" after the name of a compact plate follows its health bar
-- (Blizzard's bar shows the level beside it, so the suffix is dropped while the bar is shown):
--   "curve" : the bar's alpha comes from the health curve (curve true) and was applied to every
--             health bar part (barDriven true): the alpha may be secret, so the name with the
--             level and the name alone are both drawn and driven by the client's curves;
--   "hide"  : no curve, and the bar is known shown (hurt true, Core.HealthMissing): name alone;
--   "show"  : anything else (the bar is hidden, or its state is unknown): in doubt the suffix
--             stays.
-- Full plates never get the suffix: their bar is always shown (not asked here).
function Core.LevelSuffix(curve, barDriven, hurt)
  if curve == true then
    return barDriven == true and "curve" or "show"
  end
  if hurt == true then
    return "hide"
  end
  return "show"
end
