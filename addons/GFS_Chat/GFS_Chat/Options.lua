-- The settings page in the game's Settings panel (Options -> AddOns -> GFS Chat), also opened by
-- /gfschat. Its header is the suite's (CHARTER.md §3):
--   GFS Chat <version>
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

  -- a check box for ns.db[key]
  local function checkbox(text, key)
    local box = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    box:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, y)
    y = y - 6
    label(text, 48)
    y = y - 22
    box:SetScript("OnClick", function(self) ns.db[key] = self:GetChecked() and true or false end)
    refreshers[#refreshers + 1] = function() box:SetChecked(ns.db[key]) end
    return box
  end

  label(L.OPT_TABS, 16, "GameFontNormal")
  y = y - 20
  local text = label(L.OPT_TABS_TEXT, 16)
  text:SetWidth(WIDTH)
  y = y - math.max(14, Try(text.GetStringHeight, text) or 14) - 6
  local create = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
  create:SetSize(320, 24)
  create:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, y)
  create:SetText(L.OPT_CREATE)
  create:SetScript("OnClick", function() ns.Tabs.Create() end)
  refreshers[#refreshers + 1] = function() create:SetEnabled(#ns.Tabs.Missing() > 0) end
  Options.create = create
  y = y - 30
  checkbox(L.OPT_AUTO_GROUP, "autoGroup")
  checkbox(L.OPT_TEXTURE, "texture"):HookScript("OnClick", function()
    ns.Texture.Refresh()
    ns.Background.FollowTexture()
  end)
  y = y - 12

  label(L.OPT_MESSAGES, 16, "GameFontNormal")
  y = y - 20
  checkbox(L.OPT_HISTORY, "history")
  checkbox(L.OPT_SHORT, "shortNames")
  checkbox(L.OPT_TAB_CHANNEL, "tabChannel"):HookScript("OnClick", ns.Channel.Refresh)
  checkbox(L.OPT_CHANNEL, "channel"):HookScript("OnClick", ns.Channel.Refresh)
  checkbox(L.OPT_ALERTS, "alerts")
  y = y - 4
  label(L.OPT_WORDS, 48)
  y = y - 18
  local words = CreateFrame("EditBox", nil, panel, "InputBoxTemplate")
  words:SetSize(400, 20)
  words:SetPoint("TOPLEFT", panel, "TOPLEFT", 54, y)
  words:SetAutoFocus(false)
  words:SetScript("OnTextChanged", function(self, typed) if typed then ns.db.words = self:GetText() end end)
  words:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  words:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  refreshers[#refreshers + 1] = function() words:SetText(ns.db.words) end
  Options.words = words
  y = y - 36

  label(L.OPT_BAR, 16, "GameFontNormal")
  y = y - 20
  checkbox(L.OPT_MENU, "gameMenu"):HookScript("OnClick", function()
    ns.Buttons.Arrange()
    ns.GameMenu.Refresh()
  end)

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
