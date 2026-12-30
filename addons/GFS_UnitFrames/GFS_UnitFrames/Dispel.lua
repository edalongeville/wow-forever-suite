-- The dispel button on the frame's corner: the icon of the spell it casts, grey, and in colour when
-- the unit has a debuff that spell removes, blinking in the colour of the debuff's type; faint out of range.
-- The clicks and their spells are in Classes.lua.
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

local FAINT = 0.35 -- opacity of the light out of range
local INTERVAL = 0.2 -- seconds between two checks: the game has no event for the range

-- How strongly the light shows: faint when none of the dispels reaches the unit, as far as the game tells, and
-- not at all offline.
local function strength(round)
  local unit = ns.UnitOf(round.unitFrame)
  if not unit or unit == "player" or not round.spells then return 1 end
  if ns.Offline(unit) then return 0 end
  for _, id in pairs(round.spells) do
    if not ns.Guard.TooFar(Spells.Name(id), unit) then return 1 end
  end
  return FAINT
end

-- Out of range the light is faint: the alert's sound rings all the same, and this tells for whom. The click is
-- stopped (Guard.lua). What the game lights is unknown in combat, so it is all of it that fades. Allowed in combat.
local function checkReach(round)
  local container = round.container
  if not container then return end
  local alpha = strength(round)
  ns.Try(container.SetAlpha, container, alpha)
  -- the unit's frame fades too when far away: not twice
  ns.Try(container.SetIgnoreParentAlpha, container, alpha == FAINT)
end

function Dispel.Create(unitFrame, at)
  local round = Buttons.Round(unitFrame, at)
  round.idle:SetVertexColor(0.6, 0.6, 0.6)
  Buttons.SetTooltip(round.button, writeTooltip)
  ns.Trace.Watch(round.button, "dispel")
  ns.Every(CreateFrame("Frame", nil, round.button), INTERVAL, function() checkReach(round) end)
  return round
end

-- Has the game colour a texture of the light by the debuff's type, in its own colours: blue for magic,
-- purple for a curse, brown for a disease, green for a poison, red for the others. In combat too.
function Dispel.ColourByType(light, texture)
  light:AddDispelTypeTexture(texture, {
    style = Enum.CustomAuraButtonDispelTypeTextureStyle.PreserveAsset, showWithoutDispelType = true,
  })
end

-- A disc over the spell's icon, to colour, on a frame of its own that comes and goes. Returns that frame, the
-- disc and the animation, to play.
function Dispel.Cover(round, light)
  local holder = CreateFrame("Frame", nil, light)
  holder:SetAllPoints(light)
  holder:SetFrameLevel(light:GetFrameLevel() + 1)
  holder:SetAlpha(0.4) -- a mere tint, should it not blink
  local disc = Buttons.RoundIcon(holder, round.size)
  disc:SetColorTexture(1, 1, 1, 1)
  return holder, disc, Buttons.Pulse(holder, 0.9, 0)
end

local function blink(round, light)
  local holder, disc, pulse = Dispel.Cover(round, light)
  local ok = pcall(function()
    Dispel.ColourByType(light, disc)
    light:AddAuraShownAnimation(pulse) -- the game plays it when the light shows
  end)
  if not ok then holder:Hide() end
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
    -- a pet's spell is cast from the pet, not from the player: its range is the game's business
    Buttons.CastOrGame(round.button, click.n, id and Spells.Name(id), { anyRange = Dispel.IsPet() })
    if id then
      local filter, candidates = filters(click.key)
      -- with debuffs for both clicks, the left one's spell is on top
      Buttons.Light(round, click.key, {
        filter = filter, candidates = candidates, texture = Spells.Texture(id), level = click.key == "left" and 3 or 1,
        draw = function(light)
          blink(round, light)
          if round.draw then round.draw(light) end
        end,
      })
    end
  end
  round.idle:SetTexture(Spells.Texture(known.left or known.right))
end
