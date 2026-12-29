-- The buttons put over the game's unit frames: secure, since they cast spells, and the round ones,
-- whose icon the game lights by itself.
--
-- In combat an addon may neither know which auras a unit has nor change what a click does. So a
-- round button never changes: its idle icon is always there, and the game's own aura container
-- draws another icon over it while the unit has a given aura, without telling the addon.
local _, ns = ...
local Try = ns.Try

local Buttons = {}
ns.Buttons = Buttons

local HOLE = 0.72 -- the inside of the minimap buttons' ring, for a button of size 1
-- The parts of a round button, from the bottom up, above the unit frame's own level. A light is one to
-- four above its container.
local LEVELS = { back = 20, blink = 21, container = 22, button = 27, time = 28 }
Buttons.LEVELS = LEVELS
local PULSE = 0.6 -- seconds from one opacity to the other
local TIME_SIZE = 9

-- A secure button whose unit is the one of the game's frame, whoever that frame shows.
function Buttons.Secure(unitFrame, level)
  local button = CreateFrame("Button", nil, unitFrame, "SecureActionButtonTemplate")
  button:SetFrameLevel(unitFrame:GetFrameLevel() + level)
  button:RegisterForClicks("AnyUp")
  button:SetAttribute("useOnKeyDown", false) -- cast on release, as the frames of the game react
  button:SetAttribute("useparent-unit", true)
  button.gameFrame = unitFrame.gameFrame or unitFrame -- the game's, for a frame of the addon
  return button
end

-- What a click casts: a spell's name or ID, or nil for nothing. Out of combat only, like every
-- change to a secure button. options: onSelf, on the player and not on the frame's unit; anyRange, not
-- stopped by the range. Else nothing is cast while the unit is out of the spell's range, and never while it is
-- offline (Guard.lua).
function Buttons.Cast(button, n, spell, options)
  local onSelf = options and options.onSelf
  button:SetAttribute("*type" .. n, spell and "spell" or nil)
  button:SetAttribute("*spell" .. n, spell)
  button:SetAttribute("*unit" .. n, spell and onSelf and "player" or nil)
  ns.Guard.Set(button, n, not onSelf and spell or nil, options and options.anyRange)
end

-- The same, a click without a spell doing what the game's frames do: target on the left button, the
-- unit's menu on the right one. The right click is handed to the game's own frame: a menu that belongs to
-- a button of an addon runs as the addon's, and its submenus fail on what the game hides in a dungeon.
local GAME = { "target", "click" }
function Buttons.CastOrGame(button, n, spell, options)
  Buttons.Cast(button, n, spell, options)
  if spell then return end
  button:SetAttribute("*type" .. n, GAME[n])
  if GAME[n] == "click" then button:SetAttribute("*clickbutton" .. n, button.gameFrame) end
end

-- An icon cut to a circle, filling the ring of a button of that size.
function Buttons.RoundIcon(frame, size)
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
  local round = { unitFrame = unitFrame, size = size, scale = 1, lights = {} }
  local function place(frame, level)
    frame:SetSize(size, size)
    frame:SetPoint("CENTER", unitFrame, "TOPLEFT", x, y)
    if level then frame:SetFrameLevel(unitFrame:GetFrameLevel() + level) end
  end

  round.back = CreateFrame("Frame", nil, unitFrame)
  place(round.back, LEVELS.back)
  local disc = round.back:CreateTexture(nil, "BACKGROUND")
  disc:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
  disc:SetAllPoints(round.back)
  round.idle = Buttons.RoundIcon(round.back, size)
  round.idle:SetDesaturated(true)

  -- without the container the button still casts, it only keeps its idle icon
  round.container = Try(CreateFrame, "AuraContainer", nil, unitFrame, "CustomAuraContainerTemplate")
  if round.container then place(round.container, LEVELS.container) end

  -- above the icons, so that it gets the clicks; it only draws the ring
  round.button = Buttons.Secure(unitFrame, LEVELS.button)
  place(round.button)
  local ring = round.button:CreateTexture(nil, "OVERLAY")
  ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  ring:SetSize(size * 53 / 31, size * 53 / 31)
  ring:SetPoint("TOPLEFT", round.button, "TOPLEFT", -size * 0.06, size * 0.03)
  return round
end

-- Puts the button elsewhere, at the size asked there, whatever the one it was made with. scale: of all that is
-- there, 1 by default. Out of combat only.
function Buttons.Move(round, at, scale)
  scale = (scale or 1) * at[3] / round.size
  round.scale = scale
  for _, frame in ipairs({ round.back, round.button, round.container }) do
    frame:SetScale(scale)
    frame:SetPoint("CENTER", round.unitFrame, "TOPLEFT", at[1] / scale, at[2] / scale) -- in units of its scale
  end
end

-- Makes the frame come and go, between two opacities, for as long as it is played. Returns the animation.
function Buttons.Pulse(frame, from, to)
  local group = frame:CreateAnimationGroup()
  group:SetLooping("BOUNCE")
  local fade = group:CreateAnimation("Alpha")
  fade:SetFromAlpha(from)
  fade:SetToAlpha(to)
  fade:SetDuration(PULSE)
  fade:SetSmoothing("IN_OUT")
  return group
end

-- What the mouse over a button shows: write(tooltip) fills it, and returns false for none.
function Buttons.SetTooltip(button, write)
  button:SetScript("OnEnter", function()
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    if write(GameTooltip) == false then return GameTooltip:Hide() end
    GameTooltip:Show()
  end)
  button:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- The time left of the aura that one of the game's buttons shows, in figures on its bottom edge. The
-- game writes it. size: of the figures, 9 by default.
function Buttons.TimeLeft(auraButton, level, size)
  Try(function()
    local holder = CreateFrame("Frame", nil, auraButton) -- above the shade, and the ring of a round one
    holder:SetAllPoints(auraButton)
    holder:SetFrameLevel(level)
    local text = holder:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    text:SetFont(STANDARD_TEXT_FONT, size or TIME_SIZE, "OUTLINE")
    text:SetPoint("CENTER", auraButton, "BOTTOM", 0, 1)
    auraButton:SetDurationText(text)
  end)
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

-- Lights the button while its unit has an aura. key names the light, to change it later. light:
--   filter, candidates: the game's aura filter, and its candidate filters;
--   texture: the icon shown, nil for the aura's own;
--   level: 1 to 3, the highest is on top of the others;
--   timed: also writes the time left;
--   draw: function(frame), to draw more on it.
function Buttons.Light(round, key, light)
  local container = round.container
  if not container then return end
  local known = round.lights[key]
  if known == nil then
    known = {}
    local ok, err = pcall(container.AddAuraSlot, container, key, light.filter, {
      candidateFilters = light.candidates,
      initializeFrame = function(frame)
        frame:SetSize(round.size, round.size)
        frame:SetPoint("CENTER", container, "CENTER")
        frame:SetFrameLevel(container:GetFrameLevel() + light.level)
        known.icon = Buttons.RoundIcon(frame, round.size)
        if not light.texture then frame:SetIcon(known.icon) end
        if light.draw then light.draw(frame) end
        if light.timed then Buttons.TimeLeft(frame, round.unitFrame:GetFrameLevel() + LEVELS.time) end
      end,
    })
    if not ok then round.error, known = err, false end
    round.lights[key] = known
  elseif known then
    Try(container.SetAuraSlotCandidateFilters, container, key, light.candidates or {})
  end
  if known and light.texture then Try(known.icon.SetTexture, known.icon, light.texture) end
end
