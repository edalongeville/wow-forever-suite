local ADDON, ns = ...
local L = ns.L

-- Options page in the game's Settings panel (Options -> AddOns -> GFS Roll), also opened by
-- /gfsroll and by the add-on menu by the minimap (GFS_Roll_OnAddonCompartmentClick in Core.lua).
-- A canvas category with plain widgets, as in tools/templates.

local category
local controls = {} -- refreshed from the saved settings each time the page is shown
local refreshing = false

local function Version()
  local get = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
  if type(get) ~= "function" then return end
  local ok, v = pcall(get, ADDON, "Version")
  return ok and v or nil
end

-- The Settings panel covers the middle of the screen: close it before showing something there.
local function CloseSettings()
  local panel = _G.SettingsPanel
  if panel and panel.IsShown and panel:IsShown() then
    if HideUIPanel then pcall(HideUIPanel, panel) else panel:Hide() end
  end
end

-- The pages are filled in when they are built, and again each time the Settings panel opens and
-- each time a page shows: a page shown for the first time gets no OnShow (it was already "shown"
-- before Settings took it), which left every box unticked on the first visit.
function ns.RefreshOnOpen(fn)
  fn()
  local panel = _G.SettingsPanel
  if panel and panel.HookScript then panel:HookScript("OnShow", fn) end
end

local function Refresh()
  refreshing = true
  local s = GFS_RollDB.settings
  for _, c in ipairs(controls) do c(s) end
  refreshing = false
end

local Try = ns.Try

-- The suite's separator (CHARTER.md §3): a thin gold line fading out at both ends, a small gold
-- diamond in its middle. Returns the y below it.
local WIDTH, GOLD = 560, { 0.85, 0.7, 0.4 }

local function Fade(tex, fromAlpha, toAlpha)
  local r, g, b = GOLD[1], GOLD[2], GOLD[3]
  tex:SetColorTexture(1, 1, 1, 1)
  local done = type(CreateColor) == "function" and Try(function()
    tex:SetGradient("HORIZONTAL", CreateColor(r, g, b, fromAlpha), CreateColor(r, g, b, toAlpha))
    return true
  end)
  if not done then tex:SetColorTexture(r, g, b, 0.6) end
end

local function Separator(panel, y)
  y = y - 10
  local half = WIDTH / 2 - 8
  local left = panel:CreateTexture(nil, "ARTWORK")
  left:SetSize(half, 1)
  left:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, y)
  Fade(left, 0, 0.8)
  local right = panel:CreateTexture(nil, "ARTWORK")
  right:SetSize(half, 1)
  right:SetPoint("TOPLEFT", panel, "TOPLEFT", 16 + WIDTH - half, y)
  Fade(right, 0.8, 0)
  local diamond = panel:CreateTexture(nil, "ARTWORK")
  diamond:SetSize(6, 6)
  diamond:SetPoint("CENTER", panel, "TOPLEFT", 16 + WIDTH / 2, y)
  diamond:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
  Try(diamond.SetRotation, diamond, math.pi / 4)
  return y - 14
end

-- OptionSlider adds, at y on panel, a label, a slider from lo to hi by step and its value (with
-- suffix). It shows get() and calls set(v) when the player moves it to another value. Returns the
-- slider and the function that shows get() again. Both settings pages use it.
function ns.OptionSlider(panel, text, y, lo, hi, step, get, set, suffix)
  suffix = suffix or ""
  local function Text(s, x)
    local fs = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    fs:SetPoint("TOPLEFT", panel, "TOPLEFT", x, y)
    fs:SetJustifyH("LEFT")
    fs:SetText(s)
    return fs
  end
  Text(text, 16)
  local slider = CreateFrame("Slider", nil, panel, "OptionsSliderTemplate")
  slider:SetPoint("TOPLEFT", panel, "TOPLEFT", 200, y - 2)
  slider:SetWidth(200)
  slider:SetMinMaxValues(lo, hi)
  slider:SetValueStep(step)
  if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
  for _, part in ipairs({ "Low", "High", "Text" }) do
    if type(slider[part]) == "table" and slider[part].SetText then slider[part]:SetText("") end
  end
  local value = Text("", 412)
  local showing = false
  slider:SetScript("OnValueChanged", function(_, v)
    v = math.floor(v / step + 0.5) * step
    value:SetText(v .. suffix)
    if not showing and v ~= get() then set(v) end
  end)
  local function show()
    showing = true
    slider:SetValue(get())
    value:SetText(get() .. suffix)
    showing = false
  end
  return slider, show
end

local function Build()
  if type(Settings) ~= "table" or type(Settings.RegisterCanvasLayoutCategory) ~= "function"
    or type(Settings.RegisterAddOnCategory) ~= "function" then
    return
  end

  local panel = CreateFrame("Frame")
  panel.name = ns.TITLE
  panel:SetScript("OnShow", Refresh)

  local y = -16
  local function Label(text, x, yy, template)
    local fs = panel:CreateFontString(nil, "ARTWORK", template or "GameFontHighlight")
    fs:SetPoint("TOPLEFT", panel, "TOPLEFT", x, yy)
    fs:SetJustifyH("LEFT")
    fs:SetText(text)
    return fs
  end

  local function Header(text)
    y = y - 16
    Label(text, 16, y, "GameFontNormal")
    y = y - 22
  end

  local function Checkbox(text, get, set)
    local cb = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    cb:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, y)
    Label(text, 48, y - 6)
    cb:SetScript("OnClick", function(self)
      if not refreshing then set(self:GetChecked() and true or false) end
    end)
    controls[#controls + 1] = function(s) cb:SetChecked(get(s)) end
    y = y - 28
    return cb
  end

  local function Button(text, x, width, onClick)
    local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    b:SetSize(width or 180, 24)
    b:SetPoint("TOPLEFT", panel, "TOPLEFT", x, y)
    b:SetText(text)
    b:SetScript("OnClick", onClick)
    return b
  end

  -- A slider from lo to hi by step, showing and saving settings[key] through set.
  local function Slider(text, lo, hi, step, key, set, suffix)
    local slider, show = ns.OptionSlider(panel, text, y, lo, hi, step,
      function() return GFS_RollDB.settings[key] end, set, suffix)
    controls[#controls + 1] = show
    y = y - 34
    return slider
  end

  local version = Version()
  Label(ns.TITLE .. (version and (" " .. version) or ""), 16, y, "GameFontNormalLarge")
  y = y - 20
  y = Separator(panel, y)
  local intro = Label(L.OPT_INTRO, 16, y)
  intro:SetWidth(WIDTH)
  y = y - math.max(14, Try(intro.GetStringHeight, intro) or 14)
  y = Separator(panel, y)

  -- Display
  Header(L.OPT_DISPLAY)
  Checkbox(L.OPT_ATTACH, function(s) return s.attach end, ns.SetAttach)
  Checkbox(L.OPT_LIST_ALWAYS, function(s) return s.listAlways end, ns.SetListAlways)
  y = y - 6
  local moveButton
  moveButton = Button(L.OPT_MOVE, 16, 200, function()
    if ns.IsMoving() then
      ns.ToggleMove() -- lock
      moveButton:SetText(L.OPT_MOVE)
    else
      CloseSettings()
      ns.ToggleMove()
    end
  end)
  Button(L.OPT_RESET_POS, 224, 160, function() ns.ResetRollPosition() end)
  controls[#controls + 1] = function()
    moveButton:SetText(ns.IsMoving() and L.OPT_LOCK or L.OPT_MOVE)
  end
  y = y - 30
  -- on their own row: four buttons do not fit the width of the Settings panel
  Button(L.OPT_TEST, 16, 200, function()
    CloseSettings()
    ns.RunTest(1)
  end)
  Button(L.OPT_TEST_5, 224, 160, function()
    CloseSettings()
    ns.RunTest(5)
  end)
  y = y - 32

  -- History
  Header(L.OPT_HISTORY)
  Button(L.OPT_OPEN_HISTORY, 16, 200, function()
    CloseSettings()
    ns.ToggleHistory()
  end)
  Button(L.OPT_CLEAR, 224, 160, function()
    if StaticPopup_Show and StaticPopupDialogs then
      StaticPopupDialogs.GFS_ROLL_CLEAR = StaticPopupDialogs.GFS_ROLL_CLEAR or {
        text = L.OPT_CLEAR_CONFIRM,
        button1 = YES or "Yes",
        button2 = NO or "No",
        OnAccept = function() ns.ClearHistory() end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
      }
      StaticPopup_Show("GFS_ROLL_CLEAR")
    else
      ns.ClearHistory()
    end
  end)
  y = y - 40

  Slider(L.OPT_MAX_HISTORY, 50, 500, 50, "maxHistory", ns.SetMaxHistory)
  y = y - 34

  -- Data source: three checkboxes acting as radio buttons
  Header(L.OPT_DATA)
  local sources = { { "auto", L.OPT_SOURCE_AUTO }, { "api", L.OPT_SOURCE_API }, { "chat", L.OPT_SOURCE_CHAT } }
  for _, src in ipairs(sources) do
    Checkbox(src[2], function(s) return s.source == src[1] end, function()
      ns.SetSource(src[1])
      Refresh()
    end)
  end
  local inUse = Label("", 48, y - 2, "GameFontDisableSmall")
  controls[#controls + 1] = function()
    inUse:SetText(L.OPT_IN_USE:format(ns.RC:UseAPI() and L.OPT_SOURCE_API or L.OPT_SOURCE_CHAT))
  end
  y = y - 24
  Checkbox(L.OPT_DEBUG, function(s) return s.debug end, ns.SetDebug)

  ns.RefreshOnOpen(Refresh)
  category = Settings.RegisterCanvasLayoutCategory(panel, ns.TITLE)
  Settings.RegisterAddOnCategory(category)
  ns.BuildAdviceOptions(category)
  ns.BuildFeedOptions(category)
  ns.optionsPanel = panel
end

function ns.BuildOptions()
  if category then return end
  local ok, err = pcall(Build)
  if not ok then ns.Debug("options panel:", err) end
end

function ns.OpenOptions()
  -- the game blocks its settings panel in combat, with an error popup
  if InCombatLockdown() then
    ns.Print(L.OPT_COMBAT)
    return
  end
  if not category or type(Settings) ~= "table" or type(Settings.OpenToCategory) ~= "function" then
    ns.Print(L.OPT_UNAVAILABLE)
    return
  end
  local id = category.GetID and category:GetID()
  if id == nil or not pcall(Settings.OpenToCategory, id) then
    ns.Print(L.OPT_UNAVAILABLE)
  end
end
