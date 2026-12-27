-- Puts the buttons over the game's own unit frames: the player's, and the party's with portraits.
-- The game's frames are never changed. The buttons are their children: they show, hide and move
-- with them, in combat too.
local _, ns = ...
local Try = ns.Try

local Frames = {}
ns.Frames = Frames

local overlays = {} -- unit frame -> { bars = button, badge = badge, blessing = slot, gear = button }
local pending = false

-- What a click does on a secure button: cast the spell, or with none what the game's frames do
-- (target on the left button, the unit's menu on the right one).
local BASE = { "target", "togglemenu" }
function Frames.SetClick(button, n, spell)
  button:SetAttribute("*type" .. n, spell and "spell" or BASE[n])
  button:SetAttribute("*spell" .. n, spell)
end

local function barsButton(unitFrame, health, mana)
  local button = CreateFrame("Button", nil, unitFrame, "SecureActionButtonTemplate")
  button:SetPoint("TOPLEFT", health, "TOPLEFT")
  button:SetPoint("BOTTOMRIGHT", mana, "BOTTOMRIGHT")
  button:SetFrameLevel(unitFrame:GetFrameLevel() + 20)
  button:RegisterForClicks("AnyUp")
  button:SetAttribute("useOnKeyDown", false) -- cast on release, as the frames of the game react
  button:SetAttribute("useparent-unit", true) -- the unit of the game's frame, whoever it shows
  -- the game's frame keeps showing the unit's tooltip
  Try(button.SetPropagateMouseMotion, button, true)
  return button
end

-- Where things go, from the top left corner of the game's frame: { x, y, size } of their centre.
local PLAYER = {
  badge = { 24, -45, 22 }, -- on the portrait's ring, above the level and the PvP crest
  gear = { 210, -43, 13 }, -- on the health bar's top right corner, clear of its numbers
  blessing = { 232, -49, 24 }, -- right of the frame
}
local PARTY = {
  badge = { 12, -11, 16 }, -- on the portrait's top left
  blessing = { 131, -25, 20 }, -- right of the frame
}

local function attach(unitFrame, health, mana, at)
  if overlays[unitFrame] or not health or not mana then return end
  overlays[unitFrame] = {
    bars = barsButton(unitFrame, health, mana),
    badge = ns.Badge.Create(unitFrame, unpack(at.badge)),
    blessing = ns.Blessings.Create(unitFrame, unpack(at.blessing)),
    gear = at.gear and ns.Menus.CreateGear(unitFrame, unpack(at.gear)),
  }
end

local function partyFrames(fn)
  local pool = PartyFrame and PartyFrame.PartyMemberFramePool
  if not pool then return end
  for frame in pool:EnumerateActive() do fn(frame) end
end

local function updateUnits()
  for unitFrame, overlay in pairs(overlays) do
    local unit = unitFrame:GetAttribute("unit")
    if unit then
      ns.Badge.SetUnit(overlay.badge, unit)
      ns.Blessings.SetUnit(overlay.blessing, unit)
    end
  end
end

-- Creates the missing buttons and applies the chosen spells. The game forbids it in combat: it is
-- then done when combat ends. Returns whether it was done.
function Frames.Update()
  updateUnits()
  if InCombatLockdown() then
    pending = true
    return false
  end
  pending = false
  if PlayerFrame then
    attach(PlayerFrame, Try(PlayerFrame_GetHealthBarContainer), Try(PlayerFrame_GetManaBar), PLAYER)
  end
  partyFrames(function(frame)
    attach(frame, frame.HealthBarContainer, frame.ManaBar, PARTY)
  end)
  updateUnits()
  for _, overlay in pairs(overlays) do
    for _, click in ipairs(ns.Spells.CLICKS) do
      Frames.SetClick(overlay.bars, click.n, ns.Spells.Cast(ns.db.spells[click.key]))
    end
    ns.Badge.Apply(overlay.badge)
    ns.Blessings.Apply(overlay.blessing)
  end
  return true
end

function Frames.CombatEnded()
  if pending then Frames.Update() end
end

Frames.overlays = overlays
