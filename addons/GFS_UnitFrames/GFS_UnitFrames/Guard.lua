-- Stops a click whose unit cannot be reached. The game would cast the spell on someone else: on the
-- player when the unit is offline, on their target when it is too far away.
--
-- In combat an addon cannot change what a secure button does, but it may show a plain frame of its
-- own. So each click that casts has a guard: an invisible frame over the button, shown while the unit
-- is out of reach, which takes that mouse button only and lets the others through.
--
-- This holds back heals too: only when the game says that this very spell does not reach that unit. Whatever
-- it does not say lets the click through.
local _, ns = ...
local Read, Try = ns.Read, ns.Try

local Guard = {}
ns.Guard = Guard

local MOUSE = { "LeftButton", "RightButton", "MiddleButton", "Button4", "Button5" }
local INTERVAL = 0.2 -- seconds between two checks
local watched = {} -- every button with a guard, in the order they were made

-- Whether the unit is known to be too far away for the spell. Unknown is no, and so is the player.
function Guard.TooFar(spell, unit)
  if unit == "player" or Read(UnitIsUnit, unit, "player") == true then return false end
  if Read(UnitIsVisible, unit) == false then return true end -- too far for the game to know them
  return Read(C_Spell.IsSpellInRange, spell, unit) == false
end

local function outOfReach(button, guard)
  local unit = ns.UnitOf(button:GetParent())
  if not unit then return false end
  if ns.Offline(unit) then return true end
  return not guard.anyRange and Guard.TooFar(guard.spell, unit)
end

local function check(button)
  for _, guard in pairs(button.guards) do
    guard:SetShown(guard.spell ~= nil and outOfReach(button, guard))
  end
end

local function refused(guard)
  local offline = ns.Offline(ns.UnitOf(guard:GetParent():GetParent()))
  Try(function() UIErrorsFrame:AddExternalErrorMessage(offline and PLAYER_OFFLINE or SPELL_FAILED_OUT_OF_RANGE) end)
end

-- Checks regularly while the button is on screen: the game has no event for a unit that comes into
-- view, nor for the range of a spell. This must not wait for the mouse to come over the button: a
-- guard already shown may be what the mouse is over, and would then stay there for good.
local function watch(button)
  button.guards = {}
  watched[#watched + 1] = button
  ns.Every(CreateFrame("Frame", nil, button), INTERVAL, function() check(button) end)
  button:HookScript("OnEnter", function() check(button) end)
end

local function create(button, n)
  local guard = CreateFrame("Frame", nil, button)
  guard:Hide()
  guard:SetAllPoints(button)
  guard:SetFrameLevel(button:GetFrameLevel() + n)
  guard:SetMouseClickEnabled(true)
  guard:SetMouseMotionEnabled(false) -- the button keeps its tooltip
  local others = {}
  for i, name in ipairs(MOUSE) do
    if i ~= n then others[#others + 1] = name end
  end
  guard:SetPassThroughButtons(unpack(others))
  guard:SetScript("OnMouseUp", refused)
  return guard
end

-- After someone went offline or came back. Allowed in combat.
function Guard.Check()
  for _, button in ipairs(watched) do check(button) end
end

-- spell: what click n casts on the button's unit, nil when there is nothing to guard. anyRange: only
-- when the unit is offline, not when it is too far away. Out of combat only. Called after the button's own
-- scripts are set: they would replace the hooks.
function Guard.Set(button, n, spell, anyRange)
  if not spell and not (button.guards and button.guards[n]) then return end
  if not button.guards then watch(button) end
  local guard = button.guards[n] or create(button, n)
  button.guards[n] = guard
  guard.spell, guard.anyRange = spell, anyRange
  check(button)
end

-- Prints what the game answers for each click on screen, to find out why one is stopped.
function Guard.Report()
  local none = true
  for _, button in ipairs(watched) do
    local unit = ns.UnitOf(button:GetParent())
    for n, guard in pairs(button.guards) do
      if unit and guard.spell and button:IsVisible() then
        none = false
        ns.Print(ns.L.RANGE_LINE:format(unit, n, tostring(guard.spell), tostring(guard:IsShown()),
          tostring(Read(UnitIsVisible, unit)), tostring(Read(C_Spell.IsSpellInRange, guard.spell, unit))))
      end
    end
  end
  if none then ns.Print(ns.L.RANGE_NONE) end
end
