-- The settings page in the game's Settings panel (Options -> AddOns -> GFS UnitFrames), also opened by
-- /gfsunitframes. Its header is the suite's (CHARTER.md §3):
--   GFS UnitFrames <version>
--   ----------------- <> -----------------
--   What the addon does (L.OPT_INTRO, in the client's language)
--   ----------------- <> -----------------
--   the settings
local ADDON, ns = ...
local L = ns.L
local Try = ns.Try

local Options = {}
ns.Options = Options

local category
local refreshers = {} -- fill the widgets from the saved settings, each time the page shows

local WIDTH, GOLD = 560, { 0.85, 0.7, 0.4 }
local ROW = 28 -- a drop-down menu and the space under it: the page has no scroll bar and must fit

function Options.Version()
  return Try(C_AddOns and C_AddOns.GetAddOnMetadata, ADDON, "Version")
    or Try(GetAddOnMetadata, ADDON, "Version") or "?"
end

local function refresh()
  for _, fn in ipairs(refreshers) do fn() end
end

-- gold, from one alpha to the other left to right; a plain line where gradients are missing
local function fade(tex, fromAlpha, toAlpha)
  local r, g, b = GOLD[1], GOLD[2], GOLD[3]
  tex:SetColorTexture(1, 1, 1, 1)
  local done = CreateColor and Try(function()
    tex:SetGradient("HORIZONTAL", CreateColor(r, g, b, fromAlpha), CreateColor(r, g, b, toAlpha))
    return true
  end)
  if not done then tex:SetColorTexture(r, g, b, 0.6) end
end

-- The suite's separator: a thin gold line fading out at both ends, a small gold diamond in its
-- middle. Returns the y below it.
local function separator(panel, y)
  y = y - 10
  local half = WIDTH / 2 - 8
  local left = panel:CreateTexture(nil, "ARTWORK")
  left:SetSize(half, 1)
  left:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, y)
  fade(left, 0, 0.8)
  local right = panel:CreateTexture(nil, "ARTWORK")
  right:SetSize(half, 1)
  right:SetPoint("TOPLEFT", panel, "TOPLEFT", 16 + WIDTH - half, y)
  fade(right, 0.8, 0)
  local diamond = panel:CreateTexture(nil, "ARTWORK")
  diamond:SetSize(6, 6)
  diamond:SetPoint("CENTER", panel, "TOPLEFT", 16 + WIDTH / 2, y)
  diamond:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
  Try(diamond.SetRotation, diamond, math.pi / 4)
  return y - 14
end

local notice

local function spellDropdown(panel, click, y)
  local dropdown = CreateFrame("DropdownButton", nil, panel, "WowStyle1DropdownTemplate")
  dropdown:SetPoint("TOPLEFT", panel, "TOPLEFT", 160, y + 6)
  dropdown:SetWidth(260)
  local function show() dropdown:OverrideText(ns.Menus.Text(click)) end
  dropdown:SetupMenu(function(_, root)
    ns.Menus.AddSpells(root, click, function(applied)
      notice:SetText(applied and "" or L.AFTER_COMBAT)
      show()
    end)
  end)
  refreshers[#refreshers + 1] = show
end

-- choices: { value, text } each.
local function choiceDropdown(panel, y, choices, get, set)
  local dropdown = CreateFrame("DropdownButton", nil, panel, "WowStyle1DropdownTemplate")
  dropdown:SetPoint("TOPLEFT", panel, "TOPLEFT", 160, y + 6)
  dropdown:SetWidth(260)
  local function show()
    for _, choice in ipairs(choices) do
      if get() == choice[1] then dropdown:OverrideText(choice[2]) end
    end
  end
  dropdown:SetupMenu(function(_, root)
    for _, choice in ipairs(choices) do
      root:CreateRadio(choice[2], function(value) return get() == value end, function(value)
        set(value)
        refresh()
      end, choice[1])
    end
  end)
  refreshers[#refreshers + 1] = show
  return dropdown
end

-- After a change about the frames.
local function applyFrames() notice:SetText(ns.Frames.Update() and "" or L.AFTER_COMBAT) end

-- A choice about the party's frames.
local function partyDropdown(panel, key, choices, y)
  local party = ns.Party.Choice()
  return choiceDropdown(panel, y, choices, function() return party[key] end, function(value)
    party[key] = value
    applyFrames()
  end)
end

-- Its label is written by the caller.
local function checkbox(panel, y, get, set)
  local box = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
  box:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, y)
  box:SetScript("OnClick", function(self) set(self:GetChecked() and true or false) end)
  refreshers[#refreshers + 1] = function() box:SetChecked(get()) end
  return box
end

local function build()
  local panel = CreateFrame("Frame")
  panel.name = ns.TITLE
  panel:SetScript("OnShow", refresh)

  local y = -16
  local function label(text, x, template)
    local fs = panel:CreateFontString(nil, "ARTWORK", template or "GameFontHighlight")
    fs:SetPoint("TOPLEFT", panel, "TOPLEFT", x, y)
    fs:SetJustifyH("LEFT")
    fs:SetText(text)
    return fs
  end

  -- the suite's header: name and version, separator, what the addon does, separator
  label(ns.TITLE .. " " .. Options.Version(), 16, "GameFontNormalLarge")
  y = y - 20
  y = separator(panel, y)
  local intro = label(L.OPT_INTRO, 16)
  intro:SetWidth(WIDTH)
  y = y - math.max(14, Try(intro.GetStringHeight, intro) or 14)
  y = separator(panel, y)

  label(L.OPT_BARS, 16, "GameFontNormal")
  y = y - 26
  for _, click in ipairs(ns.Spells.CLICKS) do
    label(L["OPT_" .. click.key:upper()], 16)
    spellDropdown(panel, click, y)
    y = y - ROW
  end

  y = y - 4
  label(L.OPT_PARTY, 16, "GameFontNormal")
  y = y - 26
  local party = ns.Party.Choice()
  label(L.OPT_MODE, 16)
  partyDropdown(panel, "mode", {
    { "original", L.MODE_ORIGINAL }, { "bars", L.MODE_BARS }, { "tiles", L.MODE_TILES } }, y)
  y = y - ROW
  local buffsLabel = label(L.OPT_BUFFS, 16)
  local buffs = partyDropdown(panel, "buffs", { { "right", L.BUFFS_RIGHT }, { "below", L.BUFFS_BELOW } }, y)
  y = y - 28
  -- a checkbox and its label, one under the other
  local function option(text, get, set)
    local box = checkbox(panel, y, get, function(on)
      set(on)
      applyFrames()
    end)
    y = y - 9
    local fs = label(text, 50)
    y = y - 17
    return box, fs
  end
  local portrait, portraitLabel = option(L.OPT_PORTRAIT, function() return party.portrait end,
    function(on) party.portrait = on end)
  option(L.OPT_MINI, ns.Mini.Enabled, function(on)
    ns.db.mini.on = on
    refresh()
  end)
  local solo, soloLabel = option(L.OPT_MINI_SOLO, ns.Mini.Solo, function(on) ns.db.mini.solo = on end)
  refreshers[#refreshers + 1] = function()
    local on = ns.Mini.Enabled()
    Try(solo.SetEnabled, solo, on)
    soloLabel:SetAlpha(on and 1 or 0.5)
  end
  option(L.OPT_PREVIEW, ns.Preview.Enabled, function(on) ns.db.preview = on end)
  option(L.OPT_NO_OWN, function() return party.noOwn end, function(on) party.noOwn = on end)
  y = y - 5
  -- both are about the bars only: greyed out for the other kinds, their labels too
  refreshers[#refreshers + 1] = function()
    local on = party.mode == "bars"
    for _, widget in ipairs({ buffs, portrait }) do Try(widget.SetEnabled, widget, on) end
    for _, text in ipairs({ buffsLabel, portraitLabel }) do text:SetAlpha(on and 1 or 0.5) end
  end
  local size = label(L.OPT_SIZE_HINT, 16, "GameFontDisableSmall")
  size:SetWidth(WIDTH)
  y = y - math.max(14, Try(size.GetStringHeight, size) or 14) - 12

  label(L.OPT_ALERT, 16, "GameFontNormal")
  y = y - 22
  checkbox(panel, y, function() return ns.account.sound end, function(on)
    ns.Alert.SetEnabled(on)
    refresh()
  end)
  y = y - 9
  label(L.OPT_SOUND, 50)
  y = y - ROW
  local soundLabel = label(L.OPT_SOUND_FILE, 16)
  local sounds = {}
  for i, sound in ipairs(ns.Alert.SOUNDS) do sounds[i] = { sound[2], L["SOUND_" .. sound[1]] } end
  local soundChoice = choiceDropdown(panel, y, sounds, ns.Alert.Sound, ns.Alert.SetSound)
  refreshers[#refreshers + 1] = function()
    Try(soundChoice.SetEnabled, soundChoice, ns.account.sound)
    soundLabel:SetAlpha(ns.account.sound and 1 or 0.5)
  end
  y = y - ROW
  local hint = label(L.OPT_SOUND_HINT, 16, "GameFontDisableSmall")
  hint:SetWidth(WIDTH)
  y = y - math.max(14, Try(hint.GetStringHeight, hint) or 14) - 8
  notice = label("", 16, "GameFontNormal")
  notice:SetWidth(WIDTH)

  category = Settings.RegisterCanvasLayoutCategory(panel, ns.TITLE)
  Settings.RegisterAddOnCategory(category)
  refresh()
  -- a page shown for the first time gets no OnShow: refresh when the Settings panel opens too
  local settingsPanel = _G.SettingsPanel
  if settingsPanel and settingsPanel.HookScript then settingsPanel:HookScript("OnShow", refresh) end
  Options.panel = panel
end

function Options.Build()
  if category or type(Settings) ~= "table" or type(Settings.RegisterCanvasLayoutCategory) ~= "function" then
    return
  end
  local ok, err = pcall(build)
  if not ok then ns.Print(L.OPT_UNAVAILABLE, err) end
end

function Options.Open()
  -- the game blocks its settings panel in combat, with an error popup
  if InCombatLockdown() then
    ns.Print(L.OPT_COMBAT)
    return
  end
  local id = category and category.GetID and category:GetID()
  if not id or not Try(function() Settings.OpenToCategory(id) return true end) then
    ns.Print(L.OPT_UNAVAILABLE)
  end
end
