-- The dispel button on the frame's corner: the icon of the spell it casts, grey, and in colour when
-- the unit has a debuff that spell removes. The clicks and their spells are in Classes.lua.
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

local function tooltip(button)
  local known = Dispel.Known()
  if not known then return end
  GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
  GameTooltip:SetText(L.DISPEL)
  if known.left then GameTooltip:AddLine(L.LEFT_CLICK:format(Spells.Name(known.left) or "?"), 1, 1, 1) end
  if known.right then GameTooltip:AddLine(L.RIGHT_CLICK:format(Spells.Name(known.right) or "?"), 1, 1, 1) end
  GameTooltip:Show()
end

function Dispel.Create(unitFrame, at)
  local round = Buttons.Round(unitFrame, at)
  round.idle:SetVertexColor(0.6, 0.6, 0.6)
  round.button:SetScript("OnEnter", tooltip)
  round.button:SetScript("OnLeave", function() GameTooltip:Hide() end)
  ns.Trace.Watch(round.button, "dispel")
  return round
end

-- What the clicks cast; no button for a character that cannot dispel. Out of combat only.
function Dispel.Apply(round)
  local known = Dispel.Known()
  Buttons.SetShown(round, known ~= nil, true)
  if not known then return end
  for _, click in ipairs(CLICKS) do
    local id = known[click.key]
    Buttons.CastOrGame(round.button, click.n, id and Spells.Name(id))
    if id then
      local filter, candidates = filters(click.key)
      -- with debuffs for both clicks, the left one's spell is on top
      Buttons.Light(round, click.key, filter, candidates, Spells.Texture(id), click.key == "left" and 2 or 1)
    end
  end
  round.idle:SetTexture(Spells.Texture(known.left or known.right))
end
