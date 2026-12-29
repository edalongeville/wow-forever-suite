-- The settings page in the game's Settings panel (Options -> AddOns -> GFS Quests), also opened by
-- /gfsquests. Its header is the suite's (CHARTER.md §3):
--   GFS Quests <version>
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

function Options.Version()
  return Try(C_AddOns and C_AddOns.GetAddOnMetadata, ADDON, "Version")
    or Try(GetAddOnMetadata, ADDON, "Version") or "?"
end

function Options.Refresh()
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

local function build()
  local panel = CreateFrame("Frame")
  panel.name = ns.TITLE
  panel:SetScript("OnShow", Options.Refresh)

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

  y = y - 10
  -- a check box showing get() and calling set(on)
  local function checkbox(text, get, set)
    local box = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    box:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, y)
    box:SetScript("OnClick", function() set(box:GetChecked() and true or false) end)
    refreshers[#refreshers + 1] = function() box:SetChecked(get()) end
    y = y - 6
    label(text, 48)
    y = y - 34
    return box
  end
  -- a label, a slider for ns.db[key] and its value as show(v) writes it
  local function slider(text, lo, hi, step, key, show, set)
    label(text, 16)
    local bar = CreateFrame("Slider", nil, panel, "OptionsSliderTemplate")
    bar:SetPoint("TOPLEFT", panel, "TOPLEFT", 260, y)
    bar:SetWidth(200)
    bar:SetMinMaxValues(lo, hi)
    bar:SetValueStep(step)
    bar:SetObeyStepOnDrag(true)
    for _, part in ipairs({ "Low", "High", "Text" }) do -- the template's own labels
      if type(bar[part]) == "table" then bar[part]:SetText("") end
    end
    local value = label("", 476)
    bar:SetScript("OnValueChanged", function(_, v)
      v = math.floor(v / step + 0.5) * step
      value:SetText(show(v))
      if v ~= bar.saved() then set(v) end
    end)
    function bar.saved() return math.max(lo, ns.db[key]) end
    refreshers[#refreshers + 1] = function()
      bar:SetValue(bar.saved())
      value:SetText(show(bar.saved()))
    end
    y = y - 40
    return bar
  end
  local function percent(v) return v .. " %" end
  local function opacity(key)
    return function(v)
      ns.db[key] = v
      ns.List.ApplyOpacity()
    end
  end

  Options.auto = checkbox(L.OPT_AUTO, function() return ns.db.auto end, function(on) ns.Tracking.SetAuto(on) end)
  -- the step under the smallest size is "the game's"
  local GAME = ns.List.MIN_TEXT - 1
  Options.textSize = slider(L.OPT_TEXT_SIZE, GAME, ns.List.MAX_TEXT, 1, "textSize",
    function(v) return v == GAME and L.OPT_TEXT_GAME or tostring(v) end,
    function(v) ns.List.SetTextSize(v == GAME and 0 or v) end)
  Options.alphaRest = slider(L.OPT_ALPHA_REST, 0, 100, 5, "alphaRest", percent, opacity("alphaRest"))
  Options.alphaHover = slider(L.OPT_ALPHA_HOVER, 0, 100, 5, "alphaHover", percent, opacity("alphaHover"))

  Options.offers = checkbox(L.OPT_OFFERS, function() return ns.db.offers end, function(on) ns.MapQuests.Set(on) end)
  Options.offersGrey = checkbox(L.OPT_OFFERS_GREY, function() return ns.db.offersGrey end, function(on)
    ns.db.offersGrey = on
    ns.MapQuests.Refresh()
  end)

  category = Settings.RegisterCanvasLayoutCategory(panel, ns.TITLE)
  Settings.RegisterAddOnCategory(category)
  Options.Refresh()
  -- a page shown for the first time gets no OnShow: refresh when the Settings panel opens too
  local settingsPanel = _G.SettingsPanel
  if settingsPanel and settingsPanel.HookScript then settingsPanel:HookScript("OnShow", Options.Refresh) end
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
