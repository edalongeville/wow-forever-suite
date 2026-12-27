-- The badge on the portrait's corner: a fixed secure button that dispels, under which the game
-- itself draws the symbol of a debuff the player can remove.
--
-- In combat an addon may neither know that a debuff is there nor change what a click does. So the
-- button never changes, and the symbol comes from the game's aura container, which shows it
-- without telling the addon.
local _, ns = ...
local L = ns.L
local Try = ns.Try

local Badge = {}
ns.Badge = Badge

-- Harmful auras the player can dispel: the game decides, so its new debuff types are covered.
Badge.FILTER = "HARMFUL|RAID"

local function symbol(frame, size)
  frame:SetSize(size, size)
  frame:SetPoint("CENTER", frame:GetParent(), "CENTER")
  local style = Enum.CustomAuraButtonDispelTypeTextureStyle
  -- a halo in the debuff's colour, also there for a type that has no symbol of its own
  local halo = frame:CreateTexture(nil, "BACKGROUND")
  halo:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
  halo:SetBlendMode("ADD")
  halo:SetSize(size * 2.6, size * 2.6)
  halo:SetPoint("CENTER")
  frame:AddDispelTypeTexture(halo, { style = style.PreserveAsset, showWithoutDispelType = true })
  local icon = frame:CreateTexture(nil, "ARTWORK")
  icon:SetAllPoints(frame)
  frame:AddDispelTypeTexture(icon, { style = style.Icon })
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

-- The ring of the minimap's buttons around a round button.
function Badge.Ring(button, size)
  local ring = button:CreateTexture(nil, "OVERLAY")
  ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  ring:SetSize(size * 53 / 31, size * 53 / 31)
  ring:SetPoint("TOPLEFT", button, "TOPLEFT", -size * 0.06, size * 0.06)
end

-- Adds the badge to a unit frame, its centre at x, y from the frame's top left corner.
function Badge.Create(unitFrame, x, y, size)
  local level = unitFrame:GetFrameLevel()
  local badge = {}

  local back = CreateFrame("Frame", nil, unitFrame)
  back:SetSize(size, size)
  back:SetPoint("CENTER", unitFrame, "TOPLEFT", x, y)
  back:SetFrameLevel(level + 20)
  local disc = back:CreateTexture(nil, "BACKGROUND")
  disc:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
  disc:SetAllPoints(back)
  badge.back = back

  -- without the container the badge still dispels, it only lacks the symbol
  badge.container = Try(CreateFrame, "AuraContainer", nil, unitFrame, "CustomAuraContainerTemplate")
  if badge.container then
    badge.container:SetSize(size, size)
    badge.container:SetPoint("CENTER", unitFrame, "TOPLEFT", x, y)
    badge.container:SetFrameLevel(level + 21)
    local ok, err = pcall(badge.container.AddAuraSlot, badge.container, "dispel", Badge.FILTER, {
      initializeFrame = function(frame) symbol(frame, size * 0.75) end,
    })
    if not ok then badge.error = err end
  end

  -- above the symbol, so that it gets the clicks; it only draws the ring
  local button = CreateFrame("Button", nil, unitFrame, "SecureActionButtonTemplate")
  button:SetSize(size, size)
  button:SetPoint("CENTER", unitFrame, "TOPLEFT", x, y)
  button:SetFrameLevel(level + 25)
  button:RegisterForClicks("AnyUp")
  button:SetAttribute("useOnKeyDown", false)
  button:SetAttribute("useparent-unit", true)
  Badge.Ring(button, size)
  button:SetScript("OnEnter", tooltip)
  button:SetScript("OnLeave", function() GameTooltip:Hide() end)
  badge.button = button
  return badge
end

-- Whose debuffs the symbol shows. Allowed in combat: the container is not a protected frame.
function Badge.SetUnit(badge, unit)
  if badge.container then Try(badge.container.SetUnit, badge.container, unit) end
end

-- What the clicks cast; no badge for a character that cannot dispel. Out of combat only.
function Badge.Apply(badge)
  local dispels = ns.Spells.Dispels()
  for _, click in ipairs(ns.Spells.CLICKS) do
    ns.Frames.SetClick(badge.button, click.n, dispels and dispels[click.key])
  end
  for _, part in ipairs({ badge.back, badge.button, badge.container }) do
    part:SetShown(dispels ~= nil)
  end
end
