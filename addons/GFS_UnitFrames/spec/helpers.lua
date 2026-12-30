-- A stubbed WoW API, enough to load the addon files and drive them through events.
-- The stub is strict: a widget method it does not know is missing, like on a plain frame of the
-- game. Add a real game method to NOOP or implement it; never make unknown methods succeed.
local M = {}

local ADDON = "GFS_UnitFrames"

M.noop = function() end
M.missing = {} -- widget methods a client lacks, by name
local NOOP = {}
for _, name in ipairs({
  "SetFrameStrata", "SetJustifyH", "SetBlendMode", "RegisterForClicks",
  "SetPropagateMouseMotion", "SetAtlas", "SetFont", "SetTextColor",
  "SetReverse", "SetHideCountdownNumbers", "SetMouseClickEnabled", "SetMouseMotionEnabled",
  "SetMovable", "SetClampedToScreen",
  "SetNumConstrainedFlowLayoutLines", "SetSnapToPixelGrid", "SetTexelSnappingBias", "SetEnabled",
}) do NOOP[name] = true end

local FrameMethods = {}
local newFrame

function FrameMethods.StartMoving(self)
  assert(not M.combat, "ADDON_ACTION_BLOCKED")
  self._moving = true
end
function FrameMethods.StopMovingOrSizing(self) self._moving = false end
function FrameMethods.SetScript(self, n, fn) self._scripts[n] = fn end
function FrameMethods.GetScript(self, n) return self._scripts[n] end
function FrameMethods.HookScript(self, n, fn) self._hooks[n] = fn end
function FrameMethods.RegisterEvent(self, e)
  M.events[e] = M.events[e] or {}
  table.insert(M.events[e], self)
end
function FrameMethods.SetPassThroughButtons(self, ...)
  assert(not M.combat, "ADDON_ACTION_BLOCKED")
  self._through = {}
  for _, name in ipairs({ ... }) do self._through[name] = true end
end
function FrameMethods.Show(self) self._shown = true end
function FrameMethods.Hide(self) self._shown = false end
function FrameMethods.IsShown(self) return self._shown end
function FrameMethods.IsVisible(self)
  local f = self
  while f do
    if not f._shown then return false end
    f = f._parent
  end
  return true
end
function FrameMethods.IsMouseOver(self) return M.over == self end
function FrameMethods.GetPoint(self, i) return unpack(self._points[i] or {}) end
-- The game sizes a container of aura groups, and keeps that from addons: only such a container, an aura
-- button or a frame of DisableUntrustedLayoutScriptsTemplate may be anchored to it.
local LAYOUT_FRAMES = { Frame = true, Button = true, AuraContainer = true, StatusBar = true }
function FrameMethods.SetPoint(self, ...)
  local to = select(2, ...)
  if type(to) == "table" and to._groups and LAYOUT_FRAMES[self._kind] and not self._groups
    and not (self._template or ""):find("DisableUntrustedLayoutScripts") then
    error("anchored to a container of aura groups")
  end
  self._points[#self._points + 1] = { ... }
end
function FrameMethods.SetAllPoints(self, to) self._all = to end
function FrameMethods.SetClipsChildren(self, on) self._clips = on end
function FrameMethods.SetSize(self, w, h) self._w, self._h = w, h end
function FrameMethods.SetTexture(self, t) self._texture = t end
function FrameMethods.SetDesaturated(self, on) self._grey = on end
function FrameMethods.AddMaskTexture(self, mask) self._mask = mask end
function FrameMethods.CreateMaskTexture(self) return newFrame("MaskTexture", nil, self) end
-- a status bar's: a file takes the atlas off the texture
function FrameMethods.GetStatusBarTexture(self)
  self._fill = self._fill or newFrame("Texture", nil, self)
  return self._fill
end
function FrameMethods.SetStatusBarTexture(self, asset)
  local fill = self:GetStatusBarTexture()
  local file = asset:find("\\", 1, true) ~= nil
  fill._texture, fill._atlas = file and asset or nil, not file and asset or nil
end
function FrameMethods.SetMinMaxValues(self, a, b) self._min, self._max = a, b end
function FrameMethods.SetValue(self, v) self._value = v end
function FrameMethods.SetFormattedText(self, form, ...) self._text = form:format(...) end
function FrameMethods.SetIgnoreParentAlpha(self, on) self._ignoresAlpha = on end
function FrameMethods.SetAlphaFromBoolean(self, value, yes, no) self._alpha = value and yes or no end
function FrameMethods.EnableMouse(self, on)
  assert(not M.combat, "ADDON_ACTION_BLOCKED")
  self._mouse = on
end
function FrameMethods.SetParent(self, parent)
  assert(not M.combat, "ADDON_ACTION_BLOCKED")
  self._parent = parent
end
function FrameMethods.RegisterUnitEvent(self, e, unit)
  self:RegisterEvent(e)
  self._unitEvents = self._unitEvents or {}
  self._unitEvents[e] = unit
end
function FrameMethods.UnregisterAllEvents(self)
  self._unitEvents = nil
  for _, list in pairs(M.events) do
    for i = #list, 1, -1 do
      if list[i] == self then table.remove(list, i) end
    end
  end
end
function FrameMethods.SetFlowLayoutMaximumLineSize(self, n) self._line = n end
function FrameMethods.IsProtected(self) return self._protected == true end
function FrameMethods.SetAuraGroupMaxFrameCount(self, key, n) self._groups[key].options.maxFrameCount = n end
function FrameMethods.SetStatusBarColor(self, ...) self._barColour = { ... } end
function FrameMethods.SetStatusBarDesaturated(self, on) self._barGrey = on end
function FrameMethods.SetScale(self, n) self._scale = n end
function FrameMethods.GetScale(self) return self._scale or 1 end
function FrameMethods.SetWidth(self, w) self._w = w end
function FrameMethods.SetHeight(self, h) self._h = h end
function FrameMethods.GetWidth(self) return self._w end
function FrameMethods.ClearAllPoints(self) self._points = {} end
function FrameMethods.SetAlpha(self, a) self._alpha = a end
function FrameMethods.SetTexCoord(self, ...) self._coords = { ... } end
function FrameMethods.GetAtlas(self) return self._atlas end
function FrameMethods.GetVertexColor(self) return unpack(self._vertex or { 1, 1, 1, 1 }) end
function FrameMethods.SetWordWrap(self, on) self._wrap = on end
function FrameMethods.SetMaxLines(self, n) self._lines = n end
function FrameMethods.SetTextScale(self, n) self._textScale = n end
function FrameMethods.IsTruncated(self) return #(self._text or "") * 6 * (self._textScale or 1) > (self._w or 1e9) end
function FrameMethods.SetVertexColor(self, ...) self._vertex = { ... } end
function FrameMethods.SetIcon(self, texture) self._icon = texture end
function FrameMethods.SetAuraSlotCandidateFilters(self, key, filters)
  assert(self._slots and self._slots[key], "aura slot was not found")
  self._slots[key].filters = filters
end
function FrameMethods.SetText(self, t) self._text = t end
function FrameMethods.GetText(self) return self._text end
function FrameMethods.GetStringHeight() return 28 end
function FrameMethods.SetColorTexture(self, ...) self._color = { ... } end
function FrameMethods.SetGradient(self, ...) self._gradient = { ... } end
function FrameMethods.SetRotation(self, r) self._rotation = r end
function FrameMethods.SetShown(self, on) self._shown = on and true or false end
function FrameMethods.GetParent(self) return self._parent end
function FrameMethods.SetFrameLevel(self, n) self._level = n end
function FrameMethods.GetFrameLevel(self) return self._level or 1 end
-- like the game: a secure button cannot change in combat
function FrameMethods.SetAttribute(self, k, v)
  assert(not M.combat, "ADDON_ACTION_BLOCKED: SetAttribute in combat")
  self._attributes[k] = v
end
function FrameMethods.GetAttribute(self, k) return self._attributes[k] end
function FrameMethods.SetChecked(self, on) self._checked = on end
function FrameMethods.GetChecked(self) return self._checked end
function FrameMethods.SetupMenu(self, fn) self._menu = fn end
function FrameMethods.OverrideText(self, t) self._text = t end
-- the game's aura container and its slot's button
function FrameMethods.SetUnit(self, unit)
  assert(self._kind == "AuraContainer", "SetUnit on a " .. self._kind)
  self._unit = unit
end
function FrameMethods.UpdateAllAuras(self)
  assert(self._kind == "AuraContainer")
  self._reads = (self._reads or 0) + 1
end
-- a group's buttons: one is made, as the game makes them beforehand
function FrameMethods.AddAuraGroup(self, key, filter, options)
  assert(self._kind == "AuraContainer")
  local button = newFrame("AuraButton", nil, self)
  function button.SetDurationCooldown(_, cooldown) button._cooldown = cooldown end
  function button.SetDurationText(_, text) button._time = text end
  function button.SetApplicationCount(_, count) button._count = count end
  options.initializeFrame(button)
  self._groups = self._groups or {}
  self._groups[key] = { filter = filter, options = options, button = button,
    filters = options.candidateFilters }
end
function FrameMethods.SetAuraGroupEnabled(self, key, on) self._groups[key].off = not on end
function FrameMethods.SetAuraGroupLayout(self, key, layout) self._groups[key].options.layout = layout end
function FrameMethods.SetAuraGroupCandidateFilters(self, key, filters) self._groups[key].filters = filters end
function FrameMethods.CreateAnimationGroup(self)
  local group = { playing = false, target = self }
  function group.SetLooping(_, mode) group.looping = mode end
  function group.Play() group.playing = true end
  function group.Stop() group.playing = false end
  function group.CreateAnimation(_, kind)
    assert(kind == "Alpha")
    return { SetFromAlpha = M.noop, SetToAlpha = M.noop, SetDuration = M.noop, SetSmoothing = M.noop }
  end
  self._animation = group
  return group
end
function FrameMethods.AddAuraSlot(self, key, filter, options)
  assert(self._kind == "AuraContainer")
  local slot = newFrame("AuraButton", nil, self)
  function slot.SetDurationText(_, text) slot._time = text end
  local function within(part)
    while part and part ~= slot do part = part._parent end
    assert(part == slot, "must be a descendant of the aura button")
  end
  function slot.AddDispelTypeTexture(_, texture, look)
    assert(texture._kind == "Texture" and look.style == 3)
    within(texture)
    slot._typed = slot._typed or {}
    slot._typed[texture] = look
  end
  function slot.AddAuraShownAnimation(_, group)
    within(group.target)
    slot._shownAnimation = group
  end
  self._slots = self._slots or {}
  self._slots[key] = { filter = filter, frame = slot, filters = options.candidateFilters }
  options.initializeFrame(slot)
  return slot
end
function FrameMethods.CreateTexture(self)
  local t = newFrame("Texture", nil, self)
  table.insert(self._textures, t)
  return t
end
-- font strings are listed on their parent in creation order, so a test can read the page
function FrameMethods.CreateFontString(self, _, _, template)
  local fs = newFrame("FontString", nil, self)
  fs._template = template
  table.insert(self._fontStrings, fs)
  return fs
end

newFrame = function(kind, name, parent, template)
  if M.combat and template and template:find("Secure") then error("secure frame created in combat") end
  local f = {
    _kind = kind, _name = name, _parent = parent, _template = template, _scripts = {}, _hooks = {}, _shown = true,
    _points = {}, _textures = {}, _fontStrings = {}, _attributes = {},
  }
  setmetatable(f, {
    __index = function(_, k)
      if M.missing[k] then return nil end
      if FrameMethods[k] then return FrameMethods[k] end
      if NOOP[k] then return M.noop end
    end,
  })
  if name then _G[name] = f end
  M.frames[#M.frames + 1] = f
  return f
end
M.newFrame = newFrame

-- A unit frame of the game, reduced to what the addon uses.
local function unitFrame(unit)
  local f = newFrame("Button")
  f._attributes.unit = unit
  f.HealthBarContainer, f.ManaBar = newFrame("Frame", nil, f), newFrame("StatusBar", nil, f)
  return f
end

-- A party member's, with what the longer bars use. ToPlayerArt: the game lays it out.
local function partyFrame(unit)
  local f = unitFrame(unit)
  local health, mana = f.HealthBarContainer, f.ManaBar
  local function picture(atlas)
    local t = newFrame("Texture", nil, f)
    t._atlas, t._shown = atlas, false
    return t
  end
  health.HealthBar, health.HealthBarMask = newFrame("StatusBar"), newFrame("MaskTexture")
  mana.ManaBarMask = newFrame("MaskTexture")
  f.Texture, f.Flash, f.Name = picture("art"), picture("flash"), newFrame("FontString")
  f.Portrait = newFrame("Texture", nil, f)
  f.PartyMemberOverlay = newFrame("Frame", nil, f)
  f.PartyMemberOverlay.Status, f.PartyMemberOverlay.RoleIcon = picture("status"), newFrame("Texture")
  for _, icon in ipairs({ "PVPIcon", "Disconnect", "LeaderIcon", "GuideIcon" }) do
    f.PartyMemberOverlay[icon] = newFrame("Texture", nil, f.PartyMemberOverlay)
  end
  f.AuraFrameContainer, f.PetFrame = newFrame("Frame"), newFrame("Button")
  f.NotPresentIcon = newFrame("Frame")
  function f.ToPlayerArt()
    health:SetSize(70, 10)
    health.HealthBar:GetStatusBarTexture()._atlas = "UI-HUD-UnitFrame-Party-PortraitOn-Bar-Health"
    health.HealthBar:GetStatusBarTexture()._texture = nil
    mana:SetStatusBarTexture("UI-HUD-UnitFrame-Party-PortraitOn-Bar-Mana")
    mana:SetStatusBarColor(1, 1, 1)
    health.HealthBar:SetSize(70, 10)
    mana:SetSize(74, 7)
    f.Name:SetWidth(55)
  end
  health.HealthBar:GetStatusBarTexture()._atlas = "UI-HUD-UnitFrame-Party-PortraitOn-Bar-Health"
  mana:SetStatusBarTexture("UI-HUD-UnitFrame-Party-PortraitOn-Bar-Mana")
  return f
end

-- The spellbook: { id, name, rank text, helpful, passive, range (default 30) }
M.BOOK = {
  { 635, "Holy Light", "Rank 1", true }, { 639, "Holy Light", "Rank 2", true },
  { 1152, "Purify", "", true }, { 853, "Hammer of Justice", "Rank 1", false },
  { 9999, "Some Passive", "", true, true },
  { 136, "Mend Pet", "Rank 1", true }, { 465, "Devotion Aura", "Rank 1", true, false, 0 },
  { 20154, "Seal of Righteousness", "Rank 1", true, false, 0 }, { 19740, "Blessing of Might", "Rank 1", true },
  { 19834, "Blessing of Might", "Rank 2", true }, { 1044, "Blessing of Freedom", "", true },
  { 20473, "Holy Shock", "Rank 1", false }, { 20929, "Holy Shock", "Rank 2", false },
}

-- opts.class (default "PALADIN"), opts.book, opts.party: how many party frames (default 4),
-- opts.pet: { [spellID] = true }, opts.noContainer: a client without the game's aura containers.
function M.game(opts)
  local book, byID = opts.book or M.BOOK, {}
  M.book = book
  for _, s in ipairs(book) do byID[s[1]] = s end
  M.byID = byID
  M.pet = opts.pet or {} -- the spells of the pet, by ID
  _G.Enum = {
    SpellBookSpellBank = { Player = 0, Pet = 1 }, SpellBookItemType = { Spell = 1, Flyout = 4 },
  }
  _G.C_Spell = {
    GetSpellName = function(id) return byID[id] and byID[id][2] or "Spell " .. id end,
    GetSpellSubtext = function(id) return byID[id] and byID[id][3] end,
    GetSpellInfo = function(id) return byID[id] and { maxRange = byID[id][6] or 30 } end,
    GetSpellTexture = function(id) return "icon" .. id end,
    IsSpellHelpful = function(id) return byID[id] ~= nil and byID[id][4] end,
  }
  M.far, M.noRange, M.errors = {}, {}, {} -- units not visible; "spell:unit" out of range; messages
  M.offline = {}
  _G.UnitIsConnected = function(unit) return not M.offline[unit] end
  _G.PLAYER_OFFLINE = "Offline"
  _G.UnitIsVisible = function(unit) return not M.far[unit] end
  _G.C_Spell.IsSpellInRange = function(spell, unit) return not M.noRange[spell .. ":" .. unit] end
  _G.SPELL_FAILED_OUT_OF_RANGE = "Out of range."
  _G.UIErrorsFrame = { AddExternalErrorMessage = function(_, text) M.errors[#M.errors + 1] = text end }
  _G.C_SpellBook = {
    IsSpellKnown = function(id, bank)
      if bank == 1 then return M.pet[id] == true end -- the pet's
      return byID[id] ~= nil
    end,
    GetNumSpellBookSkillLines = function() return 1 end,
    GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = #book } end,
    GetSpellBookItemInfo = function(slot)
      local s = book[slot]
      return { itemType = 1, spellID = s[1], actionID = s[1], name = s[2], subName = s[3], isPassive = s[5] or false }
    end,
  }
  -- opts.units: { unit = { name, class } }; the player's class is opts.class
  M.units = opts.units or {}
  _G.UnitClass = function(unit)
    if unit == "player" then return "x", opts.class or "PALADIN" end
    return "x", M.units[unit] and M.units[unit][2]
  end
  _G.UnitName = function(unit)
    if unit == "player" then return "Garzak" end
    return M.units[unit] and M.units[unit][1]
  end
  _G.MenuUtil = { CreateContextMenu = function(owner, generator)
    M.context, M.contextFrame = M.menu(owner, generator), newFrame("Frame")
    return M.contextFrame
  end }
  _G.GameTooltip = newFrame("GameTooltip")
  _G.PlayerName = newFrame("FontString")
  _G.PlayerFrame_UpdatePlayerNameTextAnchor = function()
    _G.PlayerName:ClearAllPoints()
    _G.PlayerName:SetPoint("CENTER", _G.PlayerFrame, "TOPLEFT", 149, -37)
  end
  _G.hooksecurefunc = function(owner, name, fn)
    if type(owner) == "string" then owner, name, fn = _G, owner, name end
    local original = owner[name]
    owner[name] = function(...) original(...) fn(...) end
  end
  _G.C_Texture = { GetAtlasInfo = function(name)
    if opts.noAtlas then return nil end
    return { file = name, width = 198, height = 71, leftTexCoord = 0, rightTexCoord = 0.5,
      topTexCoord = 0, bottomTexCoord = 0.25 }
  end }
  _G.InCombatLockdown = function() return M.combat end
  M.life, M.dead, M.enemy, M.reach, M.roles, M.leader = {}, {}, {}, {}, {}, nil
  _G.DEAD = "Dead"
  _G.CurveConstants = { ScaleTo100 = "to100" }
  _G.UnitHealth = function(unit) return M.life[unit] or 1000 end
  _G.UnitHealthMax = function() return 1000 end
  _G.UnitHealthPercent = function(unit, _, curve)
    if type(curve) == "table" then return curve:Evaluate((M.life[unit] or 1000) / 1000) end
    return (M.life[unit] or 1000) / (curve == "to100" and 10 or 1000)
  end
  _G.UnitPower, _G.UnitPowerMax = function() return 50 end, function() return 100 end
  _G.UnitPowerPercent = function(_, _, _, curve) return curve == "to100" and 50 or 0.5 end
  _G.UnitPowerType = function(unit)
    local class = M.units[unit] and M.units[unit][2]
    if class == "WARRIOR" then return 1, "RAGE" end
    return 0, "MANA"
  end
  _G.GetUnitName = function(unit) return M.units[unit] and M.units[unit][1] .. " Surname" or unit end
  M.same = {} -- a unit that is also the player
  _G.UnitIsUnit = function(a, b) return a == b or b == "player" and M.same[a] == true end
  _G.UnitIsDeadOrGhost = function(unit) return M.dead[unit] == true end
  _G.UnitCanAttack = function(_, unit) return M.enemy[unit] == true end
  _G.UnitInRange = function(unit) return M.reach[unit] ~= false, true end
  _G.UnitGroupRolesAssignedEnum = function(unit) return M.roles[unit] end
  _G.UnitIsGroupLeader = function(unit) return M.leader == unit end
  _G.UnitPhaseReason = function() return nil end
  _G.GetReadyCheckStatus = function() return M.readyCheck end
  M.later = {}
  _G.C_Timer = { After = function(_, fn) M.later[#M.later + 1] = fn end }
  _G.SetPortraitTexture = function(texture, unit) texture._portrait = unit end
  _G.GameTooltip_SetDefaultAnchor = M.noop
  _G.Enum.CustomAuraButtonDispelTypeTextureStyle = { PreserveAsset = 3 }
  _G.Enum.LFGRole = { Tank = 0, Healer = 1, Damage = 2 }
  _G.PlayerFrame = unitFrame("player")
  _G.PlayerFrame.PlayerFrameContent = { PlayerFrameContentMain = newFrame("Frame") }
  _G.PlayerFrame_GetHealthBarContainer = function() return _G.PlayerFrame.HealthBarContainer end
  _G.PlayerFrame_GetManaBar = function() return _G.PlayerFrame.ManaBar end
  M.cvars = opts.cvars or {}
  _G.C_CVar = { GetCVar = function(name) return M.cvars[name] end }
  _G.STANDARD_TEXT_FONT = "font"
  _G.RegisterStateDriver = function(frame, state, values)
    assert(not M.combat, "state driver in combat")
    frame._drivers = { [state] = values }
  end
  -- the game places the target's auras and cast bar again at each change
  local target, auras, castBar = newFrame("Button"), newFrame("AuraContainer"), newFrame("StatusBar")
  target.spellbar = castBar
  function target.GetAuraContainer() return auras end
  function target.ConfigureAuraContainer() auras:SetFlowLayoutMaximumLineSize(122) end
  function target.AnchorAuraContainer()
    auras:ClearAllPoints()
    auras:SetPoint("TOPLEFT", target, "BOTTOMLEFT", 5, 9)
  end
  function castBar.AdjustPosition() castBar:SetPoint("TOPLEFT", auras, "BOTTOMLEFT", 18, -10) end
  _G.TargetFrame = opts.noTarget and newFrame("Button") or target
  _G.FocusFrame = newFrame("Button")
  _G.FocusFrame._attributes.unit = "focus"
  _G.FocusFrame.TargetFrameContent = { TargetFrameContentMain = {
    HealthBarsContainer = newFrame("Frame"), ManaBar = newFrame("StatusBar") } }
  M.party = {}
  for i = 1, opts.party or 4 do M.party[i] = partyFrame("party" .. i) end
  _G.UIParent = newFrame("Frame")
  _G.PartyFrame = newFrame("Frame")
  _G.PartyFrame:SetPoint("TOPLEFT", _G.UIParent, "TOPLEFT", 30, -150)
  _G.EventRegistry = { calls = {} }
  function _G.EventRegistry.RegisterCallback(self, event, fn) self.calls[event] = fn end
  -- the game stacks the frames, 63 apart
  function _G.PartyFrame.Layout()
    for i, f in ipairs(M.party) do
      f.layoutIndex = i
      if f:IsShown() then -- like the game, which leaves the hidden ones
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", _G.PartyFrame, "TOPLEFT", 0, -63 * (i - 1))
      end
    end
  end
  _G.PartyFrame.Layout()
  _G.PartyFrame.PartyMemberFramePool = {
    EnumerateActive = function()
      local i = 0
      return function() i = i + 1 return M.party[i] end
    end,
  }
end

-- Debuffs: M.debuffs[unit] = { { spellId, dispelName, removable } }. M.secret: auras cannot be read;
-- M.restricted: no sound can be handed over. M.sounds: those the game holds, by ID; M.played: how
-- many times the addon rang by itself.
function M.auras()
  M.debuffs, M.sounds, M.played, M.secret, M.restricted = {}, {}, 0, false, false
  local count = 0
  _G.Enum.UnitAuraSoundTrigger = { Added = 0 }
  _G.Enum.AddOnRestrictionType = { Combat = 0, Encounter = 1, ChallengeMode = 2, PvPMatch = 3, Map = 4 }
  _G.C_RestrictedActions = {
    IsAddOnRestrictionActive = function(kind) return kind == 4 and M.restricted or kind == 0 and M.combat end,
  }
  _G.C_Secrets = { ShouldAurasBeSecret = function() return M.secret or M.combat end }
  _G.UnitExists = function(unit) return unit == "player" or M.units[unit] ~= nil end
  _G.PlaySoundFile = function(file) M.played, M.lastPlayed = M.played + 1, file end
  _G.C_UnitAuras = {
    GetUnitAuras = function(unit, filter)
      assert(not (M.secret or M.combat), "secret auras read")
      local found = {}
      for _, d in ipairs(M.debuffs[unit] or {}) do
        if filter == "HARMFUL" or d[3] then found[#found + 1] = { spellId = d[1], dispelName = d[2] } end
      end
      return found
    end,
    AddAuraSound = function(trigger, info)
      if M.combat or M.restricted then M.blocked = true error("ADDON_ACTION_BLOCKED") end
      assert(trigger == 0 and info.soundFileID)
      count = count + 1
      M.sounds[count] = info.unitToken .. ":" .. info.spellID
      M.soundFile = info.soundFileID
      return count
    end,
    RemoveAuraSound = function(id) M.sounds[id] = nil end,
  }
  M.blocked = false
end

-- The sounds the game holds, sorted: { "party1:123", ... }
function M.held()
  local list = {}
  for _, s in pairs(M.sounds) do list[#list + 1] = s end
  table.sort(list)
  return list
end

-- Loads the addon's files in .toc order with a fresh game state.
-- opts.locale: the client language (default "enUS").
-- opts.settings: false for a client without the game's Settings panel.
function M.load(opts)
  opts = opts or {}
  M.events = {}
  M.frames = {}
  M.combat = false
  M.over = nil -- the frame the mouse is over
  M.focus = nil -- what gets the mouse instead of it
  M.now = 0
  _G.GetTime = function() return M.now end
  _G.GetMouseFoci = function() return { M.focus or M.over } end
  M.game(opts)
  M.auras()
  M.printed = {}
  M.settings = { registered = nil, opened = nil }
  -- most tests are about the compact bars; opts.fresh: a character that never had the addon
  if not opts.fresh then
    opts.db = opts.db or {}
    opts.db.party = opts.db.party or { mode = "bars" }
  end
  _G.GFS_UnitFramesCharDB = opts.db
  _G.GFS_UnitFramesDB = opts.account
  _G.SlashCmdList = {}
  _G.CreateFrame = function(kind, ...)
    if kind == "AuraContainer" and opts.noContainer then error("unknown frame type") end
    return newFrame(kind, ...)
  end
  local Color = { __index = { GetRGB = function(self) return self[1], self[2], self[3] end } }
  _G.CreateColor = function(r, g, b, a) return setmetatable({ r, g, b, a }, Color) end
  _G.C_CurveUtil = { CreateColorCurve = function()
    local curve = { points = {} }
    function curve:AddPoint(x, color) self.points[#self.points + 1] = { x, color } end
    function curve:Evaluate(x)
      for i = 2, #self.points do
        local a, b = self.points[i - 1], self.points[i]
        if x <= b[1] then
          local t, mixed = (x - a[1]) / (b[1] - a[1]), {}
          for k = 1, 4 do mixed[k] = a[2][k] + (b[2][k] - a[2][k]) * t end
          return _G.CreateColor(unpack(mixed))
        end
      end
    end
    return curve
  end }
  _G.IsShiftKeyDown = function() return M.shift == true end
  _G.GetLocale = function() return opts.locale or "enUS" end
  _G.C_AddOns = {
    GetAddOnMetadata = function(addon, key)
      if addon == ADDON and key == "Version" then return "9.9.9" end
    end,
  }
  if opts.settings == false then
    _G.Settings = nil
  else
    _G.Settings = {
      RegisterCanvasLayoutCategory = function(panel, name)
        return { panel = panel, name = name, GetID = function() return name end }
      end,
      RegisterAddOnCategory = function(c) M.settings.registered = c end,
      OpenToCategory = function(id)
        if id == M.settings.registered:GetID() then M.settings.opened = M.settings.registered end
      end,
    }
  end
  _G.print = function(...)
    local parts = {}
    for i = 1, select("#", ...) do parts[i] = tostring(select(i, ...)) end
    M.printed[#M.printed + 1] = table.concat(parts, " ")
  end

  local ns = {}
  local toc = assert(io.open(ADDON .. "/" .. ADDON .. ".toc")):read("*a")
  for file in toc:gmatch("\n([%w_/]+%.lua)") do
    local chunk = assert(loadfile(ADDON .. "/" .. file))
    chunk(ADDON, ns)
  end
  M.fire("ADDON_LOADED", ADDON)
  M.fire("PLAYER_LOGIN")
  return ns
end

function M.fire(event, ...)
  local unit = ...
  for _, f in ipairs({ unpack(M.events[event] or {}) }) do
    local only = f._unitEvents and f._unitEvents[event]
    if not only or only == unit then f._scripts.OnEvent(f, event, ...) end
  end
end

-- The entries of a dropdown's menu, by text; submenus under their parent's text.
function M.menu(dropdown, generator)
  local function description()
    local d = { items = {} }
    function d.CreateTitle() end
    function d:CreateRadio(text, isSelected, choose, data)
      self.items[text] = {
        selected = function() return isSelected(data) end, pick = function() choose(data) end,
      }
    end
    function d:CreateButton(text)
      self.items[text] = description()
      return self.items[text]
    end
    return d
  end
  local root = description()
  local fill = generator or dropdown._menu
  fill(dropdown, root)
  return root.items
end

function M.dropdowns()
  local found = {}
  for _, f in ipairs(M.frames) do
    if f._kind == "DropdownButton" then found[#found + 1] = f end
  end
  return found
end

function M.slash(msg) _G.SlashCmdList.GFSUNITFRAMES(msg or "") end

-- The y offset of an element anchored to its page's top left (the page grows downwards).
function M.y(region)
  local p = region._points[1]
  return p and p[5]
end

-- What click n of a button does: its type, and its spell.
function M.click(button, n) return button._attributes["*type" .. n], button._attributes["*spell" .. n] end

-- What blinks in red on a round button: a texture, "?", or nil.
function M.blinking(round)
  local blink = round.blink
  if not blink or not blink:IsShown() then return nil end
  assert(blink._animation.playing and blink._animation.looping == "BOUNCE")
  assert(blink.icon:IsShown() ~= blink.mark:IsShown())
  assert(blink.fill:IsShown() == blink.mark:IsShown()) -- the whole slot, not the "?" alone
  return blink.mark:IsShown() and blink.mark._text or blink.icon._texture
end

-- The last place given to a widget: the arguments of its SetPoint.
function M.last(widget) return widget._points[#widget._points] end

return M
