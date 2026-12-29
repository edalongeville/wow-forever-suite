-- Puts everything on the unit frames: over the game's own for the player, on the addon's for the party
-- (Party.lua) and the focus (Focus.lua). Those hang from the game's frames: they show, hide and move with
-- them, in combat too.
local _, ns = ...
local Try = ns.Try
local Buttons, Spells, View, Party, Art = ns.Buttons, ns.Spells, ns.View, ns.Party, ns.Art

local Frames = {}
ns.Frames = Frames

-- unit frame -> { bars = secure button, dispel = round button, buffs = { round buttons },
-- gear = button, focus = round button, auras = buffs and debuffs, view = the addon's frame, label = }.
-- The key is the game's frame; for the player's in the party and the focus, the addon's.
local overlays = {}
Frames.overlays = overlays
local pending = false

-- Where things go on the player's frame, from its top left corner: { x, y, size } of their centre.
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
local GREEN = { 0.3, 1, 0.35 } -- that edge, where the game does not colour it by the debuff's type

-- One button from the top of the health bar, or of the name above it, to the bottom of the other bar.
local function barsButton(unitFrame, health, mana, nameClick)
  local button = Buttons.Secure(unitFrame, 20)
  button:SetPoint("TOPLEFT", health, "TOPLEFT", 0, nameClick)
  button:SetPoint("BOTTOMRIGHT", mana, "BOTTOMRIGHT")
  -- the frame under it keeps showing the unit's tooltip
  Try(button.SetPropagateMouseMotion, button, true)
  ns.Trace.Watch(button, "bars")
  return button
end

local function attachPlayer()
  if overlays[PlayerFrame or false] or not PlayerFrame then return end
  local health, mana = Try(PlayerFrame_GetHealthBarContainer), Try(PlayerFrame_GetManaBar)
  if not health or not mana then return end
  local slots = Spells.Class().underBars and PLAYER.slotsAround or PLAYER.slots
  local overlay = {
    bars = barsButton(PlayerFrame, health, mana, PLAYER.nameClick),
    dispel = ns.Dispel.Create(PlayerFrame, PLAYER.dispel),
    gear = ns.Menus.CreateGear(PlayerFrame, PLAYER.gear), buffs = {},
  }
  -- only the places the class can fill
  for i = 1, #(Spells.Class().buffs or {}) do overlay.buffs[i] = ns.Buffs.Create(PlayerFrame, slots[i]) end
  overlays[PlayerFrame] = overlay
end

-- The dispel buttons are away from their frames: a name under each, and the frame's edge lights up with
-- the button.
local function addMarks(overlay, view, dispel)
  overlay.label = dispel.back:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  overlay.label:SetPoint("TOP", dispel.back, "BOTTOM", 0, 1)
  Try(overlay.label.SetTextScale, overlay.label, 0.85)
  Try(overlay.label.SetWordWrap, overlay.label, false)
  view.label = overlay.label
  dispel.draw = function(frame)
    -- on the light, which the game shows, but placed around the bars
    local drawn = Art.Box(frame, "light", overlay.place.box, view.frame)
    if not drawn then return end
    overlay.edges[#overlay.edges + 1] = drawn
    -- placed at once: later the game may refuse it, in a dungeon for one
    Art.PlaceBox(drawn, overlay.place.box, overlay.place.box.left, overlay.place.box.top)
    Art.Colour(drawn, unpack(GREEN))
    for _, piece in ipairs(drawn.pieces) do Try(ns.Dispel.ColourByType, frame, piece) end
  end
end

-- sample: an invented member (Preview.lua), whose buffs are drawn by the addon.
local function createMember(parent, isOwn, place, sample)
  local view = Party.Create(parent, isOwn, place, sample)
  local frame = view.frame
  local overlay = { view = view, place = place, buffs = {}, edges = {} }
  overlay.bars = barsButton(frame, view.life, view.power, 0)
  overlay.dispel = ns.Dispel.Create(frame, place.dispel)
  addMarks(overlay, view, overlay.dispel)
  for i = 1, #(Spells.Class().buffs or {}) do overlay.buffs[i] = ns.Buffs.Create(frame, place.slot(i)) end
  overlay.auras = (sample and ns.PartyAuras.CreateSample or ns.PartyAuras.Create)(frame, overlay.bars)
  return overlay
end
Frames.CreateMember = createMember

local function placeMember(overlay, place, host)
  overlay.place = place
  Party.Place(overlay.view, place, host)
  Buttons.Move(overlay.dispel, place.dispel)
  overlay.label:SetWidth(place.labelWidth)
  for i, round in ipairs(overlay.buffs) do Buttons.Move(round, place.slot(i), place.scale) end
  if overlay.auras then ns.PartyAuras.Place(overlay.auras, overlay.view.frame, place) end
end
Frames.PlaceMember = placeMember

local function placeEdges(overlay)
  local box = overlay.place.box
  for _, edge in ipairs(overlay.edges) do
    Try(Art.PlaceBox, edge, box, box.left, box.top)
  end
end

local own -- the player's overlay in the party
local function attachParty()
  if not PartyFrame then return end
  local first
  ns.EachPartyFrame(function(frame)
    local index = frame.layoutIndex
    if not index then return end
    if index == 1 then first = frame end
    local place = Party.Where(index)
    Party.HideGame(frame)
    overlays[frame] = overlays[frame] or createMember(frame, false, place)
    placeMember(overlays[frame], place)
  end)

  if not first then return end
  local place = Party.Where(0)
  if not own then
    own = createMember(first, true, place)
    overlays[own.view.frame] = own
  end
  -- it shows with the first member's frame
  local frame = own.view.frame
  if frame:GetParent() ~= first then
    frame:SetParent(first)
    frame:SetFrameLevel(first:GetFrameLevel() + 10)
  end
  placeMember(own, place)
end

local function attachFocus()
  if Frames.focus or not FocusFrame then return end
  local view = ns.Focus.Create(FocusFrame)
  Frames.focus = {
    view = view, bars = barsButton(view.frame, view.life, view.power, 0), buffs = {},
    focus = Spells.Class().focus and ns.Focus.CreateOath(view.frame),
  }
  overlays[view.frame] = Frames.focus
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
      if overlay == Frames.focus then ns.Focus.Update(overlay.view)
      elseif overlay.view then View.SetUnit(overlay.view, unit) end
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

-- Creates what is missing and applies the choices. The game forbids it in combat: it is then done when
-- combat ends. Returns whether it was done.
function Frames.Update()
  if InCombatLockdown() then
    Frames.UpdateUnits()
    pending = true
    return false
  end
  pending = false
  attachPlayer()
  attachFocus()
  attachParty()
  local ok, err = pcall(ns.Preview.Update) -- the real frames do without it
  if not ok then ns.Print(err) end
  Frames.UpdateUnits()
  local slots = ns.Buffs.Slots()
  for _, overlay in pairs(overlays) do
    for _, click in ipairs(Spells.CLICKS) do
      Buttons.CastOrGame(overlay.bars, click.n, Spells.Cast(ns.db.spells[click.key]))
    end
    if overlay.dispel then ns.Dispel.Apply(overlay.dispel) end
    if overlay.edges then placeEdges(overlay) end
    if overlay.focus then ns.Focus.Apply(overlay.focus) end
    for i, round in ipairs(overlay.buffs) do ns.Buffs.Apply(round, slots[i]) end
    if overlay.auras then ns.PartyAuras.Without(overlay.auras, ns.Buffs.Shown(overlay.buffs)) end
  end
  return true
end

function Frames.CombatEnded()
  if pending then Frames.Update() end
end
