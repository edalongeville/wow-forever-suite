-- Puts the buttons over the game's own unit frames: the player's, the party's with portraits, and
-- the focus's. The buttons are children of the game's frames: they show, hide and move with them, in
-- combat too.
local _, ns = ...
local Try = ns.Try
local Buttons, Spells = ns.Buttons, ns.Spells

local Frames = {}
ns.Frames = Frames

-- unit frame -> { bars = secure button, dispel = round button, buffs = { round buttons },
-- gear = button, focus = round button, auras = row of buffs (party) }.
-- The focus has its bars and focus only, the others no focus.
local overlays = {}
Frames.overlays = overlays
local pending = false

-- Where things go, from the top left corner of the game's frame: { x, y, size } of their centre.
-- name: the height of the name's box, above the health bar.
local PLAYER = {
  name = 18,
  dispel = { 215, -75.5, 22.4 }, -- on the bottom right corner, clear of the mana numbers
  gear = { 211.5, -27.5, 14 }, -- on the top right corner, by the name
  buffs = { { 102, -87, 29 }, { 132, -87, 29 }, { 162, -87, 29 } }, -- under the bars
}
-- For the classes whose pet, totems or second bar the game shows under the player's bars.
local RING = {
  { 58, -79.5, 28 }, -- on the portrait's ring, right of the level
  { 24, -43, 24 }, -- left, above the PvP crest
  { 37.5, -24, 24 }, -- top left
}
-- A party frame that the addon could not lengthen.
local PARTY = {
  name = 13,
  dispel = { 122, -42, 16 }, -- on the bottom right corner
  buffs = {
    { 35, -43, 20 }, -- on the portrait's bottom right
    { 3.5, -27, 16 }, -- on its left, above the PvP crest
    { 3.5, -10, 16 },
  },
}

-- With the longer bars of PartyBars.lua: the dispel button over the bottom right corner, under the
-- debuffs, and the slots first in the row of buffs (PartyAuras.lua).
local PARTY_WIDE = { name = 16, dispel = { 126 + ns.PartyBars.MORE, -42, 20 }, row = true }

-- One button for the name's box and the health and mana bars.
local function barsButton(unitFrame, health, mana, nameHeight)
  local button = Buttons.Secure(unitFrame, 20)
  button:SetPoint("TOPLEFT", health, "TOPLEFT", 0, nameHeight)
  button:SetPoint("BOTTOMRIGHT", mana, "BOTTOMRIGHT")
  -- the game's frame keeps showing the unit's tooltip
  Try(button.SetPropagateMouseMotion, button, true)
  ns.Trace.Watch(button, "bars")
  return button
end

local function attach(unitFrame, health, mana, at)
  if overlays[unitFrame] or not health or not mana then return end
  local overlay = {
    bars = barsButton(unitFrame, health, mana, at.name),
    dispel = ns.Dispel.Create(unitFrame, at.dispel),
    gear = at.gear and ns.Menus.CreateGear(unitFrame, at.gear),
    buffs = {},
  }
  -- only the places the class can fill
  for i = 1, #(Spells.Class().buffs or {}) do
    overlay.buffs[i] = ns.Buffs.Create(unitFrame, at.row and ns.PartyAuras.SlotAt(i) or at.buffs[i])
  end
  overlays[unitFrame] = overlay
end

local FOCUS_NAME = 18 -- the height of the name's box
local focusHolder

local function attachFocus()
  if focusHolder or not FocusFrame then return end
  local health, mana = ns.Focus.Bars(FocusFrame)
  if not health or not mana then return end
  focusHolder = ns.Focus.CreateHolder(FocusFrame)
  overlays[focusHolder] = {
    bars = barsButton(focusHolder, health, mana, FOCUS_NAME),
    focus = Spells.Class().focus and ns.Focus.Create(focusHolder),
    buffs = {},
  }
  Frames.focus = overlays[focusHolder]
end

local function attachAll()
  attachFocus()
  if PlayerFrame then
    if Spells.Class().underBars then PLAYER.buffs = RING end
    attach(PlayerFrame, Try(PlayerFrame_GetHealthBarContainer), Try(PlayerFrame_GetManaBar), PLAYER)
  end
  local pool = PartyFrame and PartyFrame.PartyMemberFramePool
  if not pool then return end
  local slots = #ns.Buffs.Slots()
  for frame in pool:EnumerateActive() do
    ns.PartyBars.Widen(frame)
    local wide = ns.PartyBars.Has(frame)
    attach(frame, frame.HealthBarContainer, frame.ManaBar, wide and PARTY_WIDE or PARTY)
    local overlay = overlays[frame]
    if overlay then
      overlay.auras = ns.PartyAuras.Attach(frame, overlay.bars, slots)
      if wide then -- lower when the members' pets show
        for i, round in ipairs(overlay.buffs) do Buttons.Move(round, ns.PartyAuras.SlotAt(i)) end
      end
    end
  end
  ns.PartySpacing.Update()
end

-- Whose auras each button watches. Allowed in combat.
function Frames.UpdateUnits()
  for unitFrame, overlay in pairs(overlays) do
    local unit = unitFrame:GetAttribute("unit")
    if unit then
      if overlay.dispel then Buttons.SetUnit(overlay.dispel, unit) end
      if overlay.focus then
        Buttons.SetUnit(overlay.focus, unit)
        Buttons.UpdateBlink(overlay.focus)
      end
      if overlay.auras then
        Buttons.SetUnit(overlay.auras, unit)
        Buttons.SetUnit(overlay.auras.others, unit)
      end
      for _, round in ipairs(overlay.buffs) do
        Buttons.SetUnit(round, unit)
        Buttons.UpdateBlink(round)
      end
    end
  end
end

-- Someone went offline or came back. Allowed in combat.
function Frames.ConnectionChanged()
  for _, overlay in pairs(overlays) do
    if overlay.focus then Buttons.UpdateBlink(overlay.focus) end
    for _, round in ipairs(overlay.buffs) do Buttons.UpdateBlink(round) end
  end
  ns.Guard.Check()
end

-- Creates the missing buttons and applies the chosen spells. The game forbids it in combat: it is
-- then done when combat ends. Returns whether it was done.
function Frames.Update()
  if InCombatLockdown() then
    Frames.UpdateUnits()
    pending = true
    return false
  end
  pending = false
  attachAll()
  Frames.UpdateUnits()
  local slots = ns.Buffs.Slots()
  for _, overlay in pairs(overlays) do
    for _, click in ipairs(Spells.CLICKS) do
      Buttons.CastOrGame(overlay.bars, click.n, Spells.Cast(ns.db.spells[click.key]))
    end
    if overlay.dispel then ns.Dispel.Apply(overlay.dispel) end
    if overlay.focus then ns.Focus.Apply(overlay.focus) end
    for i, round in ipairs(overlay.buffs) do ns.Buffs.Apply(round, slots[i]) end
    if overlay.auras then ns.PartyAuras.Without(overlay.auras, ns.Buffs.Shown(overlay.buffs)) end
  end
  return true
end

function Frames.CombatEnded()
  ns.PartyBars.CombatEnded()
  ns.PartySpacing.CombatEnded()
  if pending then Frames.Update() end
end
