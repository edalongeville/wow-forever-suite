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
-- nameClick: how far above the health bar the click on the name reaches.
local PLAYER = {
  nameClick = 18,
  dispel = { 215, -75.5, 22.4 }, -- on the bottom right corner, clear of the mana numbers
  gear = { 211.5, -27.5, 14 }, -- on the top right corner, by the name
  slots = { { 102, -87, 29 }, { 132, -87, 29 }, { 162, -87, 29 } }, -- under the bars
  -- for the classes whose pet, totems or second bar the game shows under the bars
  slotsAround = {
    { 58, -79.5, 28 }, -- on the portrait's ring, right of the level
    { 24, -43, 24 }, -- left, above the PvP crest
    { 37.5, -24, 24 }, -- top left
  },
}
local FOCUS = { nameClick = 18 }
local PARTY = { nameClick = ns.PartyLayout.nameClick, dispel = ns.PartyLayout.dispel }
-- A party frame that the addon could not enlarge.
local PARTY_SMALL = {
  nameClick = 13,
  dispel = { 122, -42, 16 }, -- on the bottom right corner
  slots = {
    { 35, -43, 20 }, -- on the portrait's bottom right
    { 3.5, -27, 16 }, -- on its left, above the PvP crest
    { 3.5, -10, 16 },
  },
}

-- One button for the name's box and the health and mana bars.
local function barsButton(unitFrame, health, mana, nameClick)
  local button = Buttons.Secure(unitFrame, 20)
  button:SetPoint("TOPLEFT", health, "TOPLEFT", 0, nameClick)
  button:SetPoint("BOTTOMRIGHT", mana, "BOTTOMRIGHT")
  -- the game's frame keeps showing the unit's tooltip
  Try(button.SetPropagateMouseMotion, button, true)
  ns.Trace.Watch(button, "bars")
  return button
end

-- slotAt(i): the place of the i-th buff slot.
local function attach(unitFrame, health, mana, at, slotAt)
  if overlays[unitFrame] or not health or not mana then return end
  local overlay = {
    bars = barsButton(unitFrame, health, mana, at.nameClick),
    dispel = ns.Dispel.Create(unitFrame, at.dispel),
    gear = at.gear and ns.Menus.CreateGear(unitFrame, at.gear),
    buffs = {},
  }
  -- only the places the class can fill
  for i = 1, #(Spells.Class().buffs or {}) do
    overlay.buffs[i] = ns.Buffs.Create(unitFrame, slotAt(i))
  end
  overlays[unitFrame] = overlay
end

local function attachPlayer()
  if not PlayerFrame then return end
  local slots = Spells.Class().underBars and PLAYER.slotsAround or PLAYER.slots
  attach(PlayerFrame, Try(PlayerFrame_GetHealthBarContainer), Try(PlayerFrame_GetManaBar), PLAYER,
    function(i) return slots[i] end)
end

local function attachPartyMember(frame)
  ns.PartyBars.Widen(frame)
  if not ns.PartyBars.Has(frame) then
    return attach(frame, frame.HealthBarContainer, frame.ManaBar, PARTY_SMALL,
      function(i) return PARTY_SMALL.slots[i] end)
  end
  local slotAt = ns.PartyAuras.SlotAt
  attach(frame, frame.HealthBarContainer, frame.ManaBar, PARTY, slotAt)
  local overlay = overlays[frame]
  overlay.auras = ns.PartyAuras.Attach(frame, overlay.bars, #ns.Buffs.Slots())
  -- lower when the members' pets show, which can change
  for i, round in ipairs(overlay.buffs) do Buttons.Move(round, slotAt(i)) end
end

local focusHolder
local function attachFocus()
  if focusHolder or not FocusFrame then return end
  local health, mana = ns.Focus.Bars(FocusFrame)
  if not health or not mana then return end
  focusHolder = ns.Focus.CreateHolder(FocusFrame)
  overlays[focusHolder] = {
    bars = barsButton(focusHolder, health, mana, FOCUS.nameClick),
    focus = Spells.Class().focus and ns.Focus.Create(focusHolder),
    buffs = {},
  }
  Frames.focus = overlays[focusHolder]
end

-- Calls fn for each round button that blinks when its buff is missing.
local function eachBlinking(overlay, fn)
  if overlay.focus then fn(overlay.focus) end
  for _, round in ipairs(overlay.buffs) do fn(round) end
end

-- Whose auras each button watches. Allowed in combat.
function Frames.UpdateUnits()
  for unitFrame, overlay in pairs(overlays) do
    local unit = ns.UnitOf(unitFrame)
    if unit then
      if overlay.dispel then Buttons.SetUnit(overlay.dispel, unit) end
      if overlay.auras then ns.PartyAuras.SetUnit(overlay.auras, unit) end
      eachBlinking(overlay, function(round)
        Buttons.SetUnit(round, unit)
        ns.Blink.Update(round)
      end)
    end
  end
end

-- Someone went offline or came back. Allowed in combat.
function Frames.ConnectionChanged()
  for _, overlay in pairs(overlays) do eachBlinking(overlay, ns.Blink.Update) end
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
  attachPlayer()
  attachFocus()
  ns.EachPartyFrame(attachPartyMember)
  ns.PartySpacing.Update()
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
