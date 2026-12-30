-- A unit's frame: health and power bars, name, health in %, role, leader, portrait, and what happens to
-- them (dead, offline, attacked, ready check, elsewhere). Used for the party, the focus and its target.
--
-- The game hides health and some names from addons ("secret" values): they are only handed to the
-- game's widgets, which show them. A view is a secure button: with no other over it, a click targets
-- the unit or opens its menu.
local _, ns = ...
local Try, Read, Plain = ns.Try, ns.Read, ns.Plain
local Layout, Art, Buttons, Shade = ns.Layout, ns.Art, ns.Buttons, ns.Shade

local View = {}
ns.View = View

-- The bars are a plain colour, shaded by Shade.lua. The game's own bar art is small: at the size of these
-- bars, its pixels show. That art is only kept where the game refuses a plain colour.
local BAR = "Interface\\TargetingFrame\\UI-StatusBar"
local TOP, BOTTOM = 0.85, 0.45 -- how bright the colour is there, on a simple view
-- ends: left end, middle and right end, measured on a screenshot of the game's player frame.
local ALLY = { 0.36, 0.83, 0.21, ends = { { 0.15, 0.48, 0.11 }, { 0.29, 0.62, 0.15 }, { 0.41, 0.74, 0.17 } } }
local MANA = { 0.02, 0.34, 0.89, ends = { { 0.09, 0.18, 0.57 }, { 0, 0.29, 0.69 }, { 0.13, 0.39, 0.83 } } }
local LIFE = { ally = ALLY, enemy = { 0.85, 0.1, 0.06 }, offline = { 0.5, 0.5, 0.5 } }
local POWERS = {
  MANA = MANA, RAGE = { 0.85, 0.1, 0.06 }, ENERGY = { 0.9, 0.85, 0.1 }, FOCUS = { 0.95, 0.5, 0.26 },
}
local ROLES = { Tank = "roleicon-tiny-tank", Healer = "roleicon-tiny-healer", Damage = "roleicon-tiny-dps" }
local WORD_SCALE, POWER_SCALE = 0.85, 0.8 -- the size of "Offline" in place of the %, and of the power's %
local SMALLEST = 70 -- % of its size, for a long name
local LABEL = 85 -- the same, for the name under a dispel button
local FADED = 0.45 -- out of range
View.LIFE, View.POWERS, View.ROLES, View.FADED = LIFE, POWERS, ROLES, FADED
local INTERVAL = 0.2 -- seconds: the game has no event for the range of every unit
local READY_STAYS = 10 -- seconds after a ready check, as the game's own

local UNIT_EVENTS = {
  UNIT_HEALTH = "Health", UNIT_MAXHEALTH = "Health", UNIT_FLAGS = "All", UNIT_CONNECTION = "All",
  UNIT_POWER_UPDATE = "Power", UNIT_MAXPOWER = "Power", UNIT_DISPLAYPOWER = "Power",
  UNIT_NAME_UPDATE = "Name", UNIT_PORTRAIT_UPDATE = "Portrait", UNIT_PHASE = "Away",
}
local EVENTS = {
  PLAYER_ROLES_ASSIGNED = "Role", PARTY_LEADER_CHANGED = "Leader", INCOMING_SUMMON_CHANGED = "Away",
  READY_CHECK = "Ready", READY_CHECK_CONFIRM = "Ready", READY_CHECK_FINISHED = "ReadyEnd",
}

local SIMPLE = { All = true, Health = true, Name = true, Role = true } -- what a simple view shows

local update = {}

local function bar(view, level)
  local statusBar = CreateFrame("StatusBar", nil, view.frame)
  statusBar:SetFrameLevel(view.frame:GetFrameLevel() + level)
  statusBar:SetStatusBarTexture(BAR)
  Try(function() statusBar:GetStatusBarTexture():SetColorTexture(1, 1, 1, 1) end)
  return statusBar
end

local function shade(colour, light)
  return CreateColor(colour[1] * light, colour[2] * light, colour[3] * light, 1)
end

-- The flat colour first: it stays if the game refuses the shading. A simple view's bar has no shade of
-- Shade.lua, its colour may be secret.
function View.Paint(statusBar, colour)
  statusBar:SetStatusBarColor(colour[1], colour[2], colour[3])
  if statusBar.shade then return Shade.Paint(statusBar.shade, colour) end
  Try(function()
    statusBar:GetStatusBarTexture():SetGradient("VERTICAL", shade(colour, BOTTOM), shade(colour, TOP))
  end)
end

-- The health bar's colour by the health left, from 0 to 1, for a view that says it so. The game applies it: the
-- health may be secret. Its shade is a layer over the bar, since the game refuses to shade a secret colour.
local STEPS = {
  { 0, 0.75, 0.05, 0.03 }, { 0.25, 0.8, 0.12, 0.05 }, { 0.5, 0.85, 0.5, 0.05 }, { 0.75, 0.6, 0.72, 0.1 },
  { 0.95, 0.27, 0.72, 0.16 }, { 1, 0.27, 0.72, 0.16 },
}
local curve

local function lifeCurve()
  if curve == nil then
    curve = Try(function()
      local made = C_CurveUtil.CreateColorCurve()
      for _, step in ipairs(STEPS) do made:AddPoint(step[1], CreateColor(step[2], step[3], step[4], 1)) end
      return made
    end) or false
  end
  return curve or nil
end

local function shadeOver(statusBar)
  local over = statusBar:CreateTexture(nil, "OVERLAY")
  over:SetAllPoints(statusBar)
  over:SetColorTexture(1, 1, 1, 1)
  if not Try(function()
    over:SetGradient("VERTICAL", CreateColor(0, 0, 0, 0.5), CreateColor(0, 0, 0, 0.05))
    return true
  end) then
    over:Hide()
  end
end

-- color: the game's, that such a curve gave. Returns whether it was done.
function View.PaintByHealth(statusBar, color)
  return Try(function()
    statusBar:SetStatusBarColor(color:GetRGB())
    return true
  end) == true
end

-- The same curve for a health that is known: the sample party's.
function View.ColourAt(health)
  local color = Try(function() return lifeCurve():Evaluate(health) end)
  return color
end

-- "Offline", "Dead" or nil.
local function wordFor(unit)
  return ns.Offline(unit) and PLAYER_OFFLINE or Read(UnitIsDeadOrGhost, unit) == true and DEAD or nil
end

function update.Health(view)
  local unit, offline = view.unit, ns.Offline(view.unit)
  Try(function()
    view.life:SetMinMaxValues(0, UnitHealthMax(unit))
    view.life:SetValue(UnitHealth(unit))
  end)
  local enemy = view.hostile and Read(UnitCanAttack, "player", unit) == true
  if offline or not view.simple
    or not View.PaintByHealth(view.life, Try(UnitHealthPercent, unit, true, lifeCurve())) then
    View.Paint(view.life, offline and LIFE.offline or enemy and LIFE.enemy or LIFE.ally)
  end
  local word = wordFor(unit)
  View.WriteWord(view, word)
  if not word and not Try(function()
    view.percent:SetFormattedText("%.0f%%", UnitHealthPercent(unit, true, CurveConstants.ScaleTo100))
    return true
  end) then
    view.percent:SetText("")
  end
end

function update.Power(view)
  if not view.power then return end
  local unit = view.unit
  local _, token = Read(UnitPowerType, unit)
  Try(function()
    view.power:SetMinMaxValues(0, UnitPowerMax(unit))
    view.power:SetValue(UnitPower(unit))
  end)
  View.Paint(view.power, POWERS[token or "MANA"] or POWERS.MANA)
  if ns.Offline(unit) or not Try(function()
    view.powerText:SetFormattedText("%.0f%%", UnitPowerPercent(unit, nil, false, CurveConstants.ScaleTo100))
    return true
  end) then
    view.powerText:SetText("")
  end
end

-- Smaller until it fits, from one % of its size to another. Cut by the game if that is not enough.
local function shrink(fs, from, to)
  for scale = from, to, -5 do
    Try(fs.SetTextScale, fs, scale / 100)
    if Read(fs.IsTruncated, fs) ~= true then break end
  end
end

-- The first name under the dispel button. write(its font string).
function View.WriteLabel(view, write)
  write(view.label)
  shrink(view.label, LABEL, SMALLEST)
end

-- Writes the name, smaller when it is too long. write(name's font string); word: "Offline" is in place of the %.
function View.WriteName(view, word, write)
  local fs, at = view.name, view.nameAt
  fs:SetWidth(word and at.short or at.width)
  write(fs)
  shrink(fs, at.scale or 100, SMALLEST)
end

-- Writes text in place of the health's %: a word, or nil for a %, which the caller writes.
function View.WriteWord(view, word)
  Try(view.percent.SetTextScale, view.percent, word and (view.wordScale or WORD_SCALE) or 1)
  if word then view.percent:SetText(word) end
end

-- First name and name.
function update.Name(view)
  local unit = view.unit
  View.WriteName(view, wordFor(unit) ~= nil, function(fs)
    if not view.simple and Try(function() fs:SetText(GetUnitName(unit, true)) return true end) then return end
    Try(function()
      local name = UnitName(unit)
      fs:SetText(name)
    end)
  end)
  if view.label then
    View.WriteLabel(view, function(fs)
      Try(function()
        local first = UnitName(unit) -- the first of its results only
        fs:SetText(first)
      end)
    end)
  end
end

function update.Role(view)
  if view.hostile then return end -- the game gives enemies one too
  local role = Try(UnitGroupRolesAssignedEnum, view.unit)
  if role ~= nil and Plain(role) == nil then return end -- hidden now: the last one known stays
  local atlas
  for name, icon in pairs(ROLES) do
    if role ~= nil and Enum.LFGRole and role == Enum.LFGRole[name] then atlas = icon end
  end
  if atlas then view.role:SetAtlas(atlas) end
  view.role:SetShown(atlas ~= nil)
end

function update.Leader(view)
  view.leader:SetShown(not view.hostile and Read(UnitIsGroupLeader, view.unit) == true)
end

function update.Portrait(view)
  if view.portrait and view.portrait.holder:IsShown() then Try(SetPortraitTexture, view.portrait.face, view.unit) end
end

local SUMMONS = { Pending = "Raid-Icon-SummonPending", Accepted = "Raid-Icon-SummonAccepted",
  Declined = "Raid-Icon-SummonDeclined" }

-- In another phase of the world, or being summoned.
function update.Away(view)
  local icon, unit = view.away, view.unit
  local shown = false
  if Read(C_IncomingSummon and C_IncomingSummon.HasIncomingSummon, unit) == true then
    local status = Read(C_IncomingSummon.IncomingSummonStatus, unit)
    for name, atlas in pairs(SUMMONS) do
      if Enum.SummonStatus and status == Enum.SummonStatus[name] then
        icon:SetAtlas(atlas)
        shown = true
      end
    end
  elseif not ns.Offline(unit) and Read(UnitPhaseReason, unit) ~= nil then
    icon:SetTexture("Interface\\TargetingFrame\\UI-PhasingIcon")
    shown = true
  end
  icon:SetShown(shown)
end

local READY = { ready = "Ready", notready = "NotReady", waiting = "Waiting" }
function update.Ready(view)
  local kind = READY[Read(GetReadyCheckStatus, view.unit) or ""]
  if kind then view.ready:SetTexture("Interface\\RaidFrame\\ReadyCheck-" .. kind) end
  view.ready:SetShown(kind ~= nil)
  view.readyCheck = (view.readyCheck or 0) + 1
end

function update.ReadyEnd(view)
  local check = view.readyCheck
  C_Timer.After(READY_STAYS, function()
    if view.readyCheck == check then view.ready:Hide() end
  end)
end

function update.All(view)
  for _, what in ipairs({ "Health", "Power", "Name", "Role", "Leader", "Portrait", "Away" }) do
    if not view.simple or SIMPLE[what] then update[what](view) end
  end
end
View.Update = update.All

local function fade(view)
  if view.unit and view.unit ~= "player" then
    Try(function() view.frame:SetAlphaFromBoolean(UnitInRange(view.unit), 1, FADED) end)
  else
    view.frame:SetAlpha(1)
  end
end

-- One font for all, with a shadow: the game's one for its bars has an outline, which looks jagged here.
local function text(view, justify)
  local fs = view.over:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  fs:SetTextColor(1, 1, 1)
  fs:SetJustifyH(justify)
  return fs
end

-- options: gameFrame, the game's frame that opens the unit's menu; unit, else the parent's; noPower, one bar only;
-- simple, the health, by its colour too, the first name and the role, nothing else (Mini.lua);
-- hostile, the unit may be an enemy; range, fades out of range; polled, the game has no event for the unit
-- (someone's target). It is nowhere before View.Place. Out of combat only.
function View.Create(parent, options)
  local frame = Buttons.Secure(parent, 10)
  if options.unit then
    frame:SetAttribute("useparent-unit", nil)
    frame:SetAttribute("unit", options.unit)
  end
  frame.gameFrame = options.gameFrame
  Buttons.CastOrGame(frame, 1, nil)
  Buttons.CastOrGame(frame, 2, nil)
  Try(frame.SetIgnoreParentAlpha, frame, true) -- the game's frame it hangs from is made transparent

  local view = { frame = frame, hostile = options.hostile, simple = options.simple }
  view.box, view.threat = Art.Box(frame, "frame"), Art.Box(frame, "threat")
  if view.threat then Art.Show(view.threat, false) end
  view.life = bar(view, 1)
  if view.simple then shadeOver(view.life) end
  view.power = not options.noPower and bar(view, 1) or nil
  if not view.simple then
    view.life.shade = Shade.Create(view.life)
    if view.power then view.power.shade = Shade.Create(view.power) end
  end

  view.over = CreateFrame("Frame", nil, frame) -- above the bars
  view.over:SetAllPoints(frame)
  view.over:SetFrameLevel(frame:GetFrameLevel() + 5)
  view.name = text(view, "LEFT")
  view.percent = text(view, "RIGHT")
  if view.power then
    view.powerText = text(view, "RIGHT")
    Try(view.powerText.SetTextScale, view.powerText, POWER_SCALE)
  end
  view.role = view.over:CreateTexture(nil, "OVERLAY")
  view.leader = view.over:CreateTexture(nil, "OVERLAY")
  view.leader:SetAtlas("UI-HUD-UnitFrame-Player-Group-LeaderIcon")
  view.ready = view.over:CreateTexture(nil, "OVERLAY", nil, 2)
  view.ready:SetSize(22, 22)
  view.away = view.over:CreateTexture(nil, "OVERLAY", nil, 1)
  view.away:SetSize(18, 18)
  for _, icon in ipairs({ view.role, view.leader, view.ready, view.away }) do icon:Hide() end

  view.events = CreateFrame("Frame")
  view.events:SetScript("OnEvent", function(_, event)
    local what = UNIT_EVENTS[event] or EVENTS[event]
    if view.unit and (not view.simple or SIMPLE[what]) then update[what](view) end
  end)
  frame:SetScript("OnEnter", function()
    Try(function()
      GameTooltip_SetDefaultAnchor(GameTooltip, frame)
      GameTooltip:SetUnit(view.unit)
    end)
  end)
  frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
  if options.range then ns.Every(CreateFrame("Frame", nil, frame), INTERVAL, function() fade(view) end) end
  if options.polled then
    ns.Every(CreateFrame("Frame", nil, frame), INTERVAL, function()
      update.Health(view)
      update.Name(view)
    end)
  end
  return view
end

-- In a frame of its own, scaled to the ring's size in each layout.
local function createPortrait(view)
  local radius = Layout.PORTRAIT
  local holder = CreateFrame("Frame", nil, view.frame)
  holder:SetFrameLevel(view.frame:GetFrameLevel() + 3) -- over the end of the box
  holder:SetSize(radius * 2, radius * 2)
  local face = holder:CreateTexture(nil, "ARTWORK")
  local size = Art.PortraitSize(radius)
  face:SetSize(size, size)
  face:SetPoint("CENTER", holder, "CENTER")
  Art.Ring(holder, radius)
  view.portrait = { holder = holder, face = face }
end

local function placePortrait(view, at)
  if at and not view.portrait then createPortrait(view) end
  if not view.portrait then return end
  local holder = view.portrait.holder
  holder:SetShown(at ~= nil)
  if not at then return end
  local scale = at.radius / Layout.PORTRAIT
  holder:SetScale(scale)
  holder:SetPoint("CENTER", view.frame, "TOPLEFT", at.x / scale, at.y / scale) -- in units of its scale
end

-- place: from the Layout files. Out of combat only.
function View.Place(view, place)
  local box, frame = place.box, view.frame
  local left, top, height = box.left, box.top, Layout.Height(box)
  frame:SetSize(left + box.width + Layout.EDGE, height - top + Layout.EDGE)
  if view.box then Art.PlaceBox(view.box, box) end
  if view.threat then Art.PlaceBox(view.threat, box) end
  view.life:SetSize(box.width, box.life)
  view.life:SetPoint("TOPLEFT", frame, "TOPLEFT", left, top)
  if view.power then
    view.power:SetSize(box.width, box.power)
    view.power:SetPoint("TOPLEFT", frame, "TOPLEFT", left, top - box.life - Layout.LINE)
    view.powerText:SetPoint("RIGHT", view.power, "RIGHT", -3, 0)
    view.powerText:SetShown(place.powerText == true)
  end

  local name, crown = place.name, place.crown
  view.nameAt = name
  Try(view.name.SetWordWrap, view.name, name.lines ~= nil)
  Try(view.name.SetMaxLines, view.name, name.lines or 1)
  view.name:SetPoint("LEFT", frame, "TOPLEFT", name.x, name.y)
  local role, percent = place.role, place.percent
  view.role:SetSize(role[3] or Layout.ROLE, role[3] or Layout.ROLE)
  view.role:SetPoint("CENTER", frame, "TOPLEFT", role[1], role[2])
  view.percent:SetPoint(percent[3] or "RIGHT", frame, "TOPLEFT", percent[1], percent[2])
  view.wordScale = place.wordScale
  if crown then
    view.leader:SetSize(crown[3], crown[4])
    view.leader:SetPoint("CENTER", frame, "TOPLEFT", crown[1], crown[2])
  end
  local middle, life = left + box.width / 2, top - box.life / 2
  view.ready:SetPoint("CENTER", frame, "TOPLEFT", middle, life)
  view.away:SetPoint("CENTER", frame, "TOPLEFT", middle + 22, life)
  placePortrait(view, place.portrait)
end

-- Whose frame it is. Allowed in combat: the clicks have their unit from the frame's attributes.
function View.SetUnit(view, unit)
  if unit ~= view.unit then
    view.unit = unit
    view.events:UnregisterAllEvents()
    for event in pairs(UNIT_EVENTS) do Try(view.events.RegisterUnitEvent, view.events, event, unit) end
    for event in pairs(EVENTS) do Try(view.events.RegisterEvent, view.events, event) end
  end
  if unit then update.All(view) end
end

-- The glow of a unit under attack: shown when the game shows its own, whose reason it may hide.
function View.FollowThreat(view, flash)
  if not view.threat or not flash or view.follows then return end
  view.follows = true
  local function shown() Art.Show(view.threat, Plain(flash:IsShown()) == true) end
  for _, method in ipairs({ "Show", "Hide", "SetShown" }) do hooksecurefunc(flash, method, shown) end
  hooksecurefunc(flash, "SetVertexColor", function(_, ...) Art.Colour(view.threat, ...) end)
  Art.Colour(view.threat, Try(flash.GetVertexColor, flash))
  shown()
end
