-- The buttons put over the game's unit frames: secure, since they cast spells, and the round ones,
-- whose icon the game lights by itself.
--
-- In combat an addon may neither know which auras a unit has nor change what a click does. So a
-- round button never changes: its idle icon is always there, and the game's own aura container
-- draws another icon over it while the unit has a given aura, without telling the addon. For the
-- same reason a missing buff blinks all the time, under the icon that hides it when it is there.
local _, ns = ...
local Try = ns.Try

local Buttons = {}
ns.Buttons = Buttons

local HOLE = 0.72 -- the inside of the minimap buttons' ring, for a button of size 1
local RED = { 1, 0.15, 0.15 }
local DARK_RED = { 0.5, 0, 0 } -- behind the "?", which stays readable on it
local TIME_SIZE = 8 -- "36 m" no wider than a buff, so that two neighbours do not touch
local BLINK = 0.6 -- seconds from red to faded, and back

-- A secure button whose unit is the one of the game's frame, whoever that frame shows.
function Buttons.Secure(unitFrame, level)
  local button = CreateFrame("Button", nil, unitFrame, "SecureActionButtonTemplate")
  button:SetFrameLevel(unitFrame:GetFrameLevel() + level)
  button:RegisterForClicks("AnyUp")
  button:SetAttribute("useOnKeyDown", false) -- cast on release, as the frames of the game react
  button:SetAttribute("useparent-unit", true)
  return button
end

-- What a click casts: a spell's name or ID, or nil for nothing. Out of combat only, like every
-- change to a secure button. onSelf: on the player, not on the frame's unit. guarded: nothing is cast
-- while the unit is too far away (Guard.lua); nothing ever is while it is offline.
function Buttons.Cast(button, n, spell, onSelf, guarded)
  button:SetAttribute("*type" .. n, spell and "spell" or nil)
  button:SetAttribute("*spell" .. n, spell)
  button:SetAttribute("*unit" .. n, spell and onSelf and "player" or nil)
  ns.Guard.Set(button, n, not onSelf and spell or nil, not guarded)
end

-- The same, a click without a spell doing what the game's frames do: target on the left button, the
-- unit's menu on the right one.
local GAME = { "target", "togglemenu" }
function Buttons.CastOrGame(button, n, spell)
  Buttons.Cast(button, n, spell)
  if not spell then button:SetAttribute("*type" .. n, GAME[n]) end
end

-- An icon cut to a circle, filling the ring of a button of that size.
local function roundIcon(frame, size)
  local icon = frame:CreateTexture(nil, "ARTWORK")
  icon:SetSize(size * HOLE, size * HOLE)
  icon:SetPoint("CENTER", frame, "CENTER")
  local mask = frame:CreateMaskTexture()
  mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
  mask:SetAllPoints(icon)
  icon:AddMaskTexture(mask)
  return icon
end

-- A round button on a unit frame. at = { x, y, size }: its centre, from the frame's top left corner.
-- Fields: button (secure, on top), idle (the icon that is always there), container (the game's).
function Buttons.Round(unitFrame, at)
  local x, y, size = unpack(at)
  local round = { unitFrame = unitFrame, size = size, lights = {} }
  local function place(frame, level)
    frame:SetSize(size, size)
    frame:SetPoint("CENTER", unitFrame, "TOPLEFT", x, y)
    if level then frame:SetFrameLevel(unitFrame:GetFrameLevel() + level) end
  end

  round.back = CreateFrame("Frame", nil, unitFrame)
  place(round.back, 20)
  local disc = round.back:CreateTexture(nil, "BACKGROUND")
  disc:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
  disc:SetAllPoints(round.back)
  round.idle = roundIcon(round.back, size)
  round.idle:SetDesaturated(true)

  -- without the container the button still casts, it only keeps its idle icon
  round.container = Try(CreateFrame, "AuraContainer", nil, unitFrame, "CustomAuraContainerTemplate")
  if round.container then place(round.container, 22) end -- 21 is what blinks

  -- above the icons, so that it gets the clicks; it only draws the ring
  round.button = Buttons.Secure(unitFrame, 26)
  place(round.button)
  local ring = round.button:CreateTexture(nil, "OVERLAY")
  ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  ring:SetSize(size * 53 / 31, size * 53 / 31)
  ring:SetPoint("TOPLEFT", round.button, "TOPLEFT", -size * 0.06, size * 0.03)
  return round
end

-- Puts the button elsewhere, at its size. Out of combat only.
function Buttons.Move(round, at)
  for _, frame in ipairs({ round.back, round.button, round.container }) do
    frame:SetPoint("CENTER", round.unitFrame, "TOPLEFT", at[1], at[2])
  end
end

-- The time left of the aura that one of the game's buttons shows, in figures on its bottom edge. The
-- game writes it.
function Buttons.TimeLeft(auraButton, level)
  Try(function()
    local holder = CreateFrame("Frame", nil, auraButton) -- above the shade, and the ring of a round one
    holder:SetAllPoints(auraButton)
    holder:SetFrameLevel(level)
    local text = holder:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    text:SetFont(STANDARD_TEXT_FONT, TIME_SIZE, "OUTLINE")
    text:SetPoint("CENTER", auraButton, "BOTTOM", 0, 1)
    auraButton:SetDurationText(text)
  end)
end

-- What blinks in red on the button, over its idle icon: the texture of a missing buff, "?" on a red
-- disc that fills the button when nothing is chosen, nil for nothing. Still while the unit is offline.
function Buttons.Blink(round, what)
  round.missing = what
  Buttons.UpdateBlink(round)
end

-- The same, after the unit changed, went offline or came back. Allowed in combat.
function Buttons.UpdateBlink(round)
  local blink, what = round.blink, round.missing
  if ns.Offline(round.unitFrame:GetAttribute("unit")) then what = nil end
  if not blink then
    if not what then return end
    blink = CreateFrame("Frame", nil, round.back)
    blink:SetAllPoints(round.back)
    blink:SetFrameLevel(round.unitFrame:GetFrameLevel() + 21)
    blink.icon = roundIcon(blink, round.size)
    blink.icon:SetDesaturated(true)
    blink.icon:SetVertexColor(unpack(RED))
    blink.fill = roundIcon(blink, round.size)
    blink.fill:SetColorTexture(unpack(DARK_RED))
    blink.mark = blink:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    blink.mark:SetFont(STANDARD_TEXT_FONT, round.size * 0.6, "OUTLINE")
    blink.mark:SetPoint("CENTER", blink, "CENTER")
    blink.mark:SetTextColor(unpack(RED))
    blink.mark:SetText("?")
    local group = blink:CreateAnimationGroup()
    group:SetLooping("BOUNCE")
    local fade = group:CreateAnimation("Alpha")
    fade:SetFromAlpha(1)
    fade:SetToAlpha(0.1)
    fade:SetDuration(BLINK)
    fade:SetSmoothing("IN_OUT")
    -- the game stops the animations of a hidden frame
    blink:SetScript("OnShow", function() group:Play() end)
    blink:SetScript("OnHide", function() group:Stop() end)
    group:Play()
    round.blink = blink
  end
  blink:SetShown(what ~= nil)
  blink.mark:SetShown(what == "?")
  blink.fill:SetShown(what == "?")
  blink.icon:SetShown(what ~= nil and what ~= "?")
  if what and what ~= "?" then blink.icon:SetTexture(what) end
end

-- Whose auras light the button. Allowed in combat: the container is not a protected frame. It reads
-- them again even for the same unit, which can be someone else: a new focus, a party that changed.
function Buttons.SetUnit(round, unit)
  local container = round.container
  if not container then return end
  Try(container.SetUnit, container, unit)
  Try(container.UpdateAllAuras, container)
end

-- lit: whether the game may light it; false for a button that has nothing to watch.
function Buttons.SetShown(round, shown, lit)
  round.back:SetShown(shown)
  round.button:SetShown(shown)
  if round.container then round.container:SetShown(shown and lit) end
end

-- Lights the button while its unit has an aura that passes filter (the game's aura filter) and
-- candidates (its candidate filters). key names the light, to change it later. texture: the icon
-- shown; nil for the aura's own. level: 1 or 2, the highest is on top of the others. timed: also writes
-- the time left.
function Buttons.Light(round, key, filter, candidates, texture, level, timed)
  local container = round.container
  if not container then return end
  local light = round.lights[key]
  if light == nil then
    light = {}
    local ok, err = pcall(container.AddAuraSlot, container, key, filter, {
      candidateFilters = candidates,
      initializeFrame = function(frame)
        frame:SetSize(round.size, round.size)
        frame:SetPoint("CENTER", container, "CENTER")
        frame:SetFrameLevel(container:GetFrameLevel() + level)
        light.icon = roundIcon(frame, round.size)
        if not texture then frame:SetIcon(light.icon) end
        if timed then Buttons.TimeLeft(frame, round.unitFrame:GetFrameLevel() + 27) end
      end,
    })
    if not ok then round.error, light = err, false end
    round.lights[key] = light
  elseif light then
    Try(container.SetAuraSlotCandidateFilters, container, key, candidates or {})
  end
  if light and texture then Try(light.icon.SetTexture, light.icon, texture) end
end
