-- A unit's frame: health and power bars, name, health in %, role, leader, portrait, and what happens to
-- them (dead, offline, attacked, ready check, elsewhere). Used for the party, the focus and its target.
--
-- The game hides health and some names from addons ("secret" values): they are only handed to the
-- game's widgets, which show them. A view is a secure button: with no other over it, a click targets
-- the unit or opens its menu.
local _, ns = ...
local Try, Read, Plain = ns.Try, ns.Read, ns.Plain
local Layout, Art, Buttons = ns.Layout, ns.Art, ns.Buttons

local View = {}
ns.View = View

-- The bars are a plain colour, shaded from top to bottom by the game. Its own bar art is small: at the
-- size of these bars, its pixels show. That art is only kept where the game refuses a plain colour.
local BAR = "Interface\\TargetingFrame\\UI-StatusBar"
local TOP, BOTTOM = 0.85, 0.45 -- how bright the colour is there
local ALLY, ENEMY, OFFLINE = { 0.36, 0.83, 0.21 }, { 0.85, 0.1, 0.06 }, { 0.5, 0.5, 0.5 }
local POWERS = {
  MANA = { 0.02, 0.34, 0.89 }, RAGE = { 0.85, 0.1, 0.06 }, ENERGY = { 0.9, 0.85, 0.1 }, FOCUS = { 0.95, 0.5, 0.26 },
}
local ROLES = { Tank = "roleicon-tiny-tank", Healer = "roleicon-tiny-healer", Damage = "roleicon-tiny-dps" }
local ICON, PERCENT, WORD = 13, 32, 50 -- the role icon's size, the room for the %, for "Offline" in its place
local WORD_SCALE, POWER_SCALE = 0.85, 0.8 -- the size of that word and of the power's %
local SMALLEST = 70 -- % of its size, for a long name
local FADED = 0.45 -- out of range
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

-- The flat colour first: it stays if the game refuses the shading.
local function paint(statusBar, colour)
  statusBar:SetStatusBarColor(unpack(colour))
  Try(function()
    statusBar:GetStatusBarTexture():SetGradient("VERTICAL", shade(colour, BOTTOM), shade(colour, TOP))
  end)
end

function update.Health(view)
  local unit, offline = view.unit, ns.Offline(view.unit)
  Try(function()
    view.life:SetMinMaxValues(0, UnitHealthMax(unit))
    view.life:SetValue(UnitHealth(unit))
  end)
  local enemy = view.hostile and Read(UnitCanAttack, "player", unit) == true
  paint(view.life, offline and OFFLINE or enemy and ENEMY or ALLY)
  local dead = Read(UnitIsDeadOrGhost, unit) == true
  Try(view.percent.SetTextScale, view.percent, (offline or dead) and WORD_SCALE or 1)
  if offline then
    view.percent:SetText(PLAYER_OFFLINE)
  elseif dead then
    view.percent:SetText(DEAD)
  elseif not Try(function()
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
  paint(view.power, POWERS[token or "MANA"] or POWERS.MANA)
  if ns.Offline(unit) or not Try(function()
    view.powerText:SetFormattedText("%.0f%%", UnitPowerPercent(unit, nil, false, CurveConstants.ScaleTo100))
    return true
  end) then
    view.powerText:SetText("")
  end
end

-- Smaller when it is too long.
local function fit(view)
  for scale = view.nameScale or 100, SMALLEST, -5 do
    Try(view.name.SetTextScale, view.name, scale / 100)
    if Read(view.name.IsTruncated, view.name) ~= true then break end
  end
end

-- First name and name.
function update.Name(view)
  local fs, unit = view.name, view.unit
  local word = not view.tile and (ns.Offline(unit) or Read(UnitIsDeadOrGhost, unit) == true)
  fs:SetWidth(view.nameWidth - (word and WORD - PERCENT or 0))
  if not Try(function() fs:SetText(GetUnitName(unit, true)) return true end) then
    Try(function()
      local name = UnitName(unit)
      fs:SetText(name)
    end)
  end
  fit(view)
  if view.label then
    Try(function()
      local first = UnitName(unit) -- the first of its results only
      view.label:SetText(first)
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
  for _, what in ipairs({ "Health", "Power", "Name", "Role", "Leader", "Portrait", "Away" }) do update[what](view) end
end
View.Update = update.All

-- An invented member, for Preview.lua: { name, role, life and power in %, kind = of power, leader, attacked,
-- offline }.
function View.Sample(view, sample)
  local offline = sample.offline == true
  view.life:SetMinMaxValues(0, 100)
  view.life:SetValue(sample.life)
  paint(view.life, offline and OFFLINE or ALLY)
  Try(view.percent.SetTextScale, view.percent, offline and WORD_SCALE or 1)
  view.percent:SetText(offline and PLAYER_OFFLINE or sample.life .. "%")
  view.power:SetMinMaxValues(0, 100)
  view.power:SetValue(sample.power)
  paint(view.power, POWERS[sample.kind])
  view.powerText:SetText(offline and "" or sample.power .. "%")
  view.name:SetWidth(view.nameWidth - (offline and not view.tile and WORD - PERCENT or 0))
  view.name:SetText(sample.name)
  fit(view)
  view.label:SetText(sample.name:match("%S+"))
  view.role:SetAtlas(ROLES[sample.role])
  view.role:Show()
  view.leader:SetShown(sample.leader == true)
  view.frame:SetAlpha(offline and FADED or 1)
  if view.portrait then Try(SetPortraitTexture, view.portrait.face, "player") end
  if view.threat then
    Art.Colour(view.threat, 1, 0, 0)
    Art.Show(view.threat, sample.attacked == true)
  end
end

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

-- options: gameFrame, the game's frame that opens the unit's menu; box, as in Layout.lua; unit, else the
-- parent's; hostile, the unit may be an enemy; range, fades out of range; polled, the game has no event
-- for the unit (someone's target). Out of combat only.
function View.Create(parent, options)
  local frame = Buttons.Secure(parent, options.level or 10)
  if options.unit then
    frame:SetAttribute("useparent-unit", nil)
    frame:SetAttribute("unit", options.unit)
  end
  frame.gameFrame = options.gameFrame
  Buttons.CastOrGame(frame, 1, nil)
  Buttons.CastOrGame(frame, 2, nil)
  Try(frame.SetIgnoreParentAlpha, frame, true) -- the game's frame it hangs from is made transparent

  local view = { frame = frame, hostile = options.hostile }
  view.box = Art.Box(frame, "frame", options.box)
  view.threat = Art.Box(frame, "threat", options.box)
  if view.threat then Art.Show(view.threat, false) end
  view.life = bar(view, 1)
  view.power = options.box.power > 0 and bar(view, 1) or nil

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
  view.role:SetSize(ICON, ICON)
  view.leader = view.over:CreateTexture(nil, "OVERLAY")
  view.leader:SetAtlas("UI-HUD-UnitFrame-Player-Group-LeaderIcon")
  view.ready = view.over:CreateTexture(nil, "OVERLAY", nil, 2)
  view.ready:SetSize(22, 22)
  view.away = view.over:CreateTexture(nil, "OVERLAY", nil, 1)
  view.away:SetSize(18, 18)
  for _, icon in ipairs({ view.role, view.leader, view.ready, view.away }) do icon:Hide() end

  view.events = CreateFrame("Frame")
  view.events:SetScript("OnEvent", function(_, event)
    if view.unit then update[UNIT_EVENTS[event] or EVENTS[event]](view) end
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

-- place: from Layout.lua. Out of combat only.
function View.Place(view, place)
  local box, frame = place.box, view.frame
  local left, top, right, height = box.left, box.top, box.left + box.width, Layout.Height(box)
  frame:SetSize(right + Layout.EDGE, height - top + Layout.EDGE)
  if view.box then Art.PlaceBox(view.box, box, left, top) end
  if view.threat then Art.PlaceBox(view.threat, box, left, top) end
  view.life:SetSize(box.width, box.life)
  view.life:SetPoint("TOPLEFT", frame, "TOPLEFT", left, top)
  if view.power then
    view.power:SetSize(box.width, box.power)
    view.power:SetPoint("TOPLEFT", frame, "TOPLEFT", left, top - box.life - Layout.LINE)
    view.powerText:SetPoint("RIGHT", view.power, "RIGHT", -3, 0)
    view.powerText:SetShown(place.powerText == true)
  end

  -- a tile has its name at the top and the % at the bottom right, the others all in one line
  local line = place.tile and top - 9 or top - box.life / 2
  local start = left + (place.portrait and 9 or 3)
  local icon = view.hostile and 0 or ICON + 3
  local nameWidth = (place.nameEnd or right - 2 - (place.tile and 0 or PERCENT)) - start - icon
  view.role:SetPoint("CENTER", frame, "TOPLEFT", start + ICON / 2, line)
  view.nameWidth, view.tile, view.nameScale = nameWidth, place.tile, place.nameScale
  Try(view.name.SetWordWrap, view.name, place.lines ~= nil)
  Try(view.name.SetMaxLines, view.name, place.lines or 1)
  view.name:SetPoint("LEFT", frame, "TOPLEFT", start + icon, line)
  view.percent:SetPoint("RIGHT", frame, "TOPLEFT", right - 3, place.tile and top - box.life + 10 or line)
  local portrait, worn, corner = place.portrait, Layout.CROWN.worn, Layout.CROWN.corner
  view.leader:ClearAllPoints()
  if portrait then
    view.leader:SetSize(worn[1], worn[2])
    view.leader:SetPoint("CENTER", frame, "TOPLEFT", portrait.x, portrait.y + Layout.PORTRAIT + worn[3])
  else
    view.leader:SetSize(corner[1], corner[2])
    view.leader:SetPoint("CENTER", frame, "TOPLEFT", right - 10, top + corner[3])
  end
  view.ready:SetPoint("CENTER", frame, "TOPLEFT", (left + right) / 2, top - box.life / 2)
  view.away:SetPoint("CENTER", frame, "TOPLEFT", (left + right) / 2 + 22, top - box.life / 2)

  if place.portrait and not view.portrait then createPortrait(view) end
  if view.portrait then
    view.portrait.holder:SetShown(place.portrait ~= nil)
    if place.portrait then
      view.portrait.holder:SetPoint("CENTER", frame, "TOPLEFT", place.portrait.x, place.portrait.y)
    end
  end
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
