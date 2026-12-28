-- The dispel button on the frame's corner: the icon of the spell it casts, grey, and in colour when
-- the unit has a debuff that spell removes and is in range. The clicks and their spells are in Classes.lua.
local _, ns = ...
local L = ns.L
local Buttons, Spells = ns.Buttons, ns.Spells

local Dispel = {}
ns.Dispel = Dispel

local CLICKS = { { key = "left", n = 1 }, { key = "right", n = 2 } }

-- { left = spellID, right = spellID }: the dispels the character knows, nil for none.
function Dispel.Known()
  local found
  for click, dispel in pairs(Spells.Class().dispels or {}) do
    local id = Spells.FirstKnown(dispel.spells, dispel.pet)
    if id then
      found = found or {}
      found[click] = id
    end
  end
  return found
end

-- Whether the class's dispel is its pet's.
function Dispel.IsPet()
  local dispels = Spells.Class().dispels
  return dispels ~= nil and dispels.left.pet == true
end

-- The debuffs that light a click: the game's aura filter, and its candidate filters. RAID keeps the
-- debuffs the player can remove: the game decides, so Forever's new types (banes) are covered.
local function filters(click)
  local dispels = Spells.Class().dispels
  local dispel, other = dispels[click], dispels[click == "left" and "right" or "left"]
  local filter = dispel.pet and "HARMFUL" or "HARMFUL|RAID"
  if dispel.types then return filter, { includeDispelTypes = dispel.types } end
  return filter, other and other.types and { excludeDispelTypes = other.types } or nil
end

local function writeTooltip(tooltip)
  local known = Dispel.Known()
  if not known then return false end
  tooltip:SetText(L.DISPEL)
  if known.left then tooltip:AddLine(L.LEFT_CLICK:format(Spells.Name(known.left) or "?"), 1, 1, 1) end
  if known.right then tooltip:AddLine(L.RIGHT_CLICK:format(Spells.Name(known.right) or "?"), 1, 1, 1) end
end

local INTERVAL = 0.2 -- seconds between two checks: the game has no event for the range

-- Whether one of the dispels reaches the unit, as far as the game tells.
local function inReach(round)
  local unit = ns.UnitOf(round.unitFrame)
  if not unit or unit == "player" or not round.spells then return true end
  if ns.Offline(unit) then return false end
  for _, id in pairs(round.spells) do
    if not ns.Guard.TooFar(Spells.Name(id), unit) then return true end
  end
  return false
end

-- Out of range the button stays grey: only the light goes, never the click (Guard.lua). The game may show
-- and hide the light itself, so it is made transparent. Allowed in combat.
local function checkReach(round)
  if round.container then ns.Try(round.container.SetAlpha, round.container, inReach(round) and 1 or 0) end
end

function Dispel.Create(unitFrame, at)
  local round = Buttons.Round(unitFrame, at)
  round.idle:SetVertexColor(0.6, 0.6, 0.6)
  Buttons.SetTooltip(round.button, writeTooltip)
  ns.Trace.Watch(round.button, "dispel")
  ns.Every(CreateFrame("Frame", nil, round.button), INTERVAL, function() checkReach(round) end)
  return round
end

-- What the clicks cast; no button for a character that cannot dispel. Out of combat only.
function Dispel.Apply(round)
  local known = Dispel.Known()
  Buttons.SetShown(round, known ~= nil, true)
  round.spells = known
  if not known then return end
  checkReach(round)
  for _, click in ipairs(CLICKS) do
    local id = known[click.key]
    Buttons.CastOrGame(round.button, click.n, id and Spells.Name(id))
    if id then
      local filter, candidates = filters(click.key)
      -- with debuffs for both clicks, the left one's spell is on top
      Buttons.Light(round, click.key, {
        filter = filter, candidates = candidates, texture = Spells.Texture(id), level = click.key == "left" and 2 or 1,
        ring = true, draw = round.draw,
      })
    end
  end
  round.idle:SetTexture(Spells.Texture(known.left or known.right))
end
