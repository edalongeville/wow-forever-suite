-- The overlays: what the addon puts on each unit frame. It keeps them, tells them their unit and arms their
-- buttons. The player's is over the game's frame; the party's and the focus's come from Party.lua and Focus.lua.
-- All hang from the game's frames: they show, hide and move with them, in combat too.
local _, ns = ...
local Try = ns.Try
local Buttons, Spells, Member = ns.Buttons, ns.Spells, ns.Member

local Frames = {}
ns.Frames = Frames

-- unit frame -> { bars = secure button, buffs = { round buttons }, dispel, focus = round button or nil,
-- own = true on the player's frames,
-- setUnit = function(unit) or nil }, and what is said in Member.lua and Focus.lua. The key has the unit.
local overlays = {}
Frames.overlays = overlays
local pending = false

-- overlay: nil to leave a frame alone, which does not show any more.
function Frames.Set(unitFrame, overlay) overlays[unitFrame] = overlay end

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

local player -- its overlay, once made

local function createPlayer()
  local health, mana = Try(PlayerFrame_GetHealthBarContainer), Try(PlayerFrame_GetManaBar)
  if not health or not mana then return nil end
  local slots = Spells.Class().underBars and PLAYER.slotsAround or PLAYER.slots
  local overlay = {
    bars = Member.Bars(PlayerFrame), dispel = ns.Dispel.Create(PlayerFrame, PLAYER.dispel),
    gear = ns.Menus.CreateGear(PlayerFrame, PLAYER.gear), buffs = {}, own = true,
  }
  Member.PlaceBars(overlay.bars, health, mana, PLAYER.nameClick)
  for i = 1, ns.Buffs.Places(true) do overlay.buffs[i] = ns.Buffs.Create(PlayerFrame, slots[i]) end
  return overlay
end

-- Nothing of the addon on it when the player wants it left alone.
local function attachPlayer()
  if not PlayerFrame then return end
  local wanted = not ns.Party.Choice().noOwn
  if wanted and not player then player = createPlayer() end
  if not player then return end
  player.bars:SetShown(wanted)
  player.gear:SetShown(wanted)
  if not wanted then -- else each one's Apply decides
    Buttons.SetShown(player.dispel, false, false)
    for _, round in ipairs(player.buffs) do Buttons.SetShown(round, false, false) end
  end
  Frames.Set(PlayerFrame, wanted and player or nil)
  Try(ns.PlayerNameText.Place)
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
      if overlay.setUnit then overlay.setUnit(unit) end
      if overlay.dispel then Buttons.SetUnit(overlay.dispel, unit) end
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

-- What the clicks of an overlay cast.
local function arm(overlay)
  local slots = ns.Buffs.Slots(overlay.own)
  for _, click in ipairs(Spells.CLICKS) do
    Buttons.CastOrGame(overlay.bars, click.n, Spells.Cast(ns.db.spells[click.key]))
  end
  if overlay.dispel then ns.Dispel.Apply(overlay.dispel) end
  if overlay.focus then ns.Focus.Apply(overlay.focus) end
  for i, round in ipairs(overlay.buffs) do ns.Buffs.Apply(round, slots[i]) end
  if overlay.auras then
    ns.PartyAuras.Without(overlay.auras, ns.Buffs.Shown(overlay.buffs), ns.Focus.Shown(overlay.focus))
  end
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
  ns.Focus.Attach()
  ns.Party.Attach()
  for _, extra in ipairs({ ns.Preview.Update, ns.Mini.Update }) do -- the main frames do without them
    local ok, err = pcall(extra)
    if not ok then ns.Print(err) end
  end
  Frames.UpdateUnits()
  for _, overlay in pairs(overlays) do arm(overlay) end
  return true
end

function Frames.CombatEnded()
  if pending then Frames.Update() end
end
