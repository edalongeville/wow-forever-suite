-- The dispel button on the frame's corner: the icon of the spell it casts, grey, and in colour when
-- the unit has a debuff that spell removes.
--
-- In combat an addon may neither know that a debuff is there nor change what a click does. So the
-- button never changes and the grey icon is always there; the game's own aura container draws the
-- coloured one over it while there is such a debuff, without telling the addon.
local _, ns = ...
local L = ns.L
local Try = ns.Try

local Badge = {}
ns.Badge = Badge

-- Harmful auras the player can dispel: the game decides, so its new debuff types are covered.
Badge.FILTER = "HARMFUL|RAID"

-- A class with two dispels: which debuffs belong to each click. The right click's types are named,
-- the left click has all the others the player can dispel.
local function filters(click, class)
  local types = ns.Spells.RIGHT_TYPES[class]
  if not types then return nil end
  if click == "right" then return { includeDispelTypes = types } end
  return { excludeDispelTypes = types }
end

local function tooltip(button)
  local dispels = ns.Spells.Dispels()
  if not dispels then return end
  GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
  GameTooltip:SetText(L.BADGE)
  if dispels.left then
    GameTooltip:AddLine(L.LEFT_CLICK:format(ns.Spells.Name(dispels.left) or "?"), 1, 1, 1)
  end
  if dispels.right then
    GameTooltip:AddLine(L.RIGHT_CLICK:format(ns.Spells.Name(dispels.right) or "?"), 1, 1, 1)
  end
  GameTooltip:Show()
end

-- Adds the button to a unit frame, its centre at x, y from the frame's top left corner.
function Badge.Create(unitFrame, x, y, size)
  local level = unitFrame:GetFrameLevel()
  local badge = { size = size, lit = {} }
  local function place(frame, up)
    frame:SetSize(size, size)
    frame:SetPoint("CENTER", unitFrame, "TOPLEFT", x, y)
    frame:SetFrameLevel(level + up)
  end

  badge.back = CreateFrame("Frame", nil, unitFrame)
  place(badge.back, 20)
  ns.Round.Disc(badge.back)
  badge.idle = ns.Round.Icon(badge.back, size, "ARTWORK")
  badge.idle:SetDesaturated(true)
  badge.idle:SetVertexColor(0.6, 0.6, 0.6)

  -- without the container the button still dispels, it only stays grey
  badge.container = Try(CreateFrame, "AuraContainer", nil, unitFrame, "CustomAuraContainerTemplate")
  if badge.container then place(badge.container, 21) end

  -- above the icons, so that it gets the clicks; it only draws the ring
  local button = CreateFrame("Button", nil, unitFrame, "SecureActionButtonTemplate")
  place(button, 25)
  button:RegisterForClicks("AnyUp")
  button:SetAttribute("useOnKeyDown", false)
  button:SetAttribute("useparent-unit", true)
  ns.Round.Ring(button, size)
  button:SetScript("OnEnter", tooltip)
  button:SetScript("OnLeave", function() GameTooltip:Hide() end)
  badge.button = button
  return badge
end

-- Whose debuffs light the button. Allowed in combat: the container is not a protected frame.
function Badge.SetUnit(badge, unit)
  if badge.container then Try(badge.container.SetUnit, badge.container, unit) end
end

-- The coloured icon of a click's spell, shown by the game while the unit has a debuff for it. With
-- debuffs for both clicks, the left one's is on top.
local function light(badge, click, spell)
  local container = badge.container
  if not container then return end
  if badge.lit[click] == nil then
    local _, class = Try(UnitClass, "player")
    local icon
    local ok, err = pcall(container.AddAuraSlot, container, click, Badge.FILTER, {
      candidateFilters = filters(click, class),
      initializeFrame = function(frame)
        frame:SetSize(badge.size, badge.size)
        frame:SetPoint("CENTER", container, "CENTER")
        frame:SetFrameLevel(container:GetFrameLevel() + (click == "left" and 2 or 1))
        icon = ns.Round.Icon(frame, badge.size, "ARTWORK")
      end,
    })
    if not ok then badge.error = err end
    badge.lit[click] = ok and icon or false
  end
  local icon = badge.lit[click]
  if icon then Try(icon.SetTexture, icon, Try(C_Spell.GetSpellTexture, spell)) end
end

-- What the clicks cast; no button for a character that cannot dispel. Out of combat only.
function Badge.Apply(badge)
  local dispels = ns.Spells.Dispels()
  for _, click in ipairs(ns.Spells.CLICKS) do
    local spell = dispels and dispels[click.key]
    ns.Frames.SetClick(badge.button, click.n, spell)
    if spell then light(badge, click.key, spell) end
  end
  if dispels then badge.idle:SetTexture(Try(C_Spell.GetSpellTexture, dispels.left or dispels.right)) end
  for _, part in ipairs({ badge.back, badge.button, badge.container }) do
    part:SetShown(dispels ~= nil)
  end
end
