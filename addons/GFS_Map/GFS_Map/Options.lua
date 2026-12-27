-- The settings page in the game's Settings panel (Options -> AddOns -> GFS Map), also opened
-- by /gfsmap and by the game's add-on menu by the minimap (GFS_Map_OnAddonCompartmentClick in
-- Core.lua). One page: a canvas category with plain widgets, as in tools/templates.
local ADDON, ns = ...
local L = ns.L

local category
local controls = {} -- each sets one widget from the settings; run each time the page shows
local refreshing = false

local function Version()
  local get = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
  if type(get) ~= "function" then return nil end
  local ok, v = pcall(get, ADDON, "Version")
  return ok and v or nil
end

function ns.RefreshOptions()
  if not ns.settings then return end
  refreshing = true
  for _, c in ipairs(controls) do c() end
  refreshing = false
end

-- The suite's separator (CHARTER.md §3): a thin gold line fading out at both ends, a small gold
-- diamond in its middle. Returns the y below it.
local WIDTH, GOLD = 560, { 0.85, 0.7, 0.4 }

local function Fade(tex, fromAlpha, toAlpha)
  local r, g, b = GOLD[1], GOLD[2], GOLD[3]
  tex:SetColorTexture(1, 1, 1, 1)
  local done = CreateColor and ns.Try(function()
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
  ns.Try(diamond.SetRotation, diamond, math.pi / 4)
  return y - 14
end

local function Build()
  if type(Settings) ~= "table" or type(Settings.RegisterCanvasLayoutCategory) ~= "function"
    or type(Settings.RegisterAddOnCategory) ~= "function" then
    return
  end

  local panel = CreateFrame("Frame")
  panel.name = ns.TITLE
  panel:SetScript("OnShow", ns.RefreshOptions)

  local y = -16
  local function Label(text, x, yy, template)
    local fs = panel:CreateFontString(nil, "ARTWORK", template or "GameFontHighlight")
    fs:SetPoint("TOPLEFT", panel, "TOPLEFT", x, yy)
    fs:SetJustifyH("LEFT")
    fs:SetText(text)
    return fs
  end

  local function Header(text)
    y = y - 14
    Label(text, 16, y, "GameFontNormal")
    y = y - 24
  end

  -- get() returns the setting, set(value) saves it; the maps are redrawn after each change.
  local function Checkbox(text, get, set, x)
    local cb = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    cb:SetPoint("TOPLEFT", panel, "TOPLEFT", x or 16, y)
    Label(text, (x or 16) + 32, y - 6)
    cb:SetScript("OnClick", function(self)
      if refreshing then return end
      set(self:GetChecked() and true or false)
      ns.SettingsChanged()
    end)
    controls[#controls + 1] = function() cb:SetChecked(get()) end
    return cb
  end

  local function Slider(text, limits, step, suffix, get, set)
    Label(text, 16, y)
    local slider = CreateFrame("Slider", nil, panel, "OptionsSliderTemplate")
    slider:SetPoint("TOPLEFT", panel, "TOPLEFT", 260, y - 2)
    slider:SetWidth(200)
    slider:SetMinMaxValues(limits[1], limits[2])
    slider:SetValueStep(step)
    if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
    for _, part in ipairs({ "Low", "High", "Text" }) do
      if type(slider[part]) == "table" and slider[part].SetText then slider[part]:SetText("") end
    end
    local value = Label("", 472, y)
    slider:SetScript("OnValueChanged", function(_, v)
      v = math.floor(v / step + 0.5) * step
      value:SetText(v .. suffix)
      if not refreshing and v ~= get() then
        set(v)
        ns.SettingsChanged()
      end
    end)
    controls[#controls + 1] = function()
      slider:SetValue(get())
      value:SetText(get() .. suffix)
    end
    y = y - 36
    return slider
  end

  local version = Version()
  Label(ns.TITLE .. (version and (" " .. version) or ""), 16, y, "GameFontNormalLarge")
  y = y - 20
  y = Separator(panel, y)
  local intro = Label(L["OPTIONS_INTRO"], 16, y)
  intro:SetWidth(WIDTH)
  y = y - math.max(14, ns.Try(intro.GetStringHeight, intro) or 14)
  y = Separator(panel, y)

  local s = function() return ns.settings end
  local factions = function() return ns.Player().factions end

  -- A bordered frame with its title, around the next `height` pixels.
  local function Box(title, height)
    y = y - 10
    local ok, box = pcall(CreateFrame, "Frame", nil, panel, "BackdropTemplate")
    if ok and box then
      box:SetSize(WIDTH + 16, height)
      box:SetPoint("TOPLEFT", panel, "TOPLEFT", 8, y)
      if box.SetBackdrop then
        ns.Try(box.SetBackdrop, box, { edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
        ns.Try(box.SetBackdropBorderColor, box, 0.5, 0.5, 0.5, 0.8)
      end
    end
    Label(title, 16, y - 8, "GameFontNormal")
    y = y - 28
  end

  -- Map markers
  Header(L["Map markers"])
  Slider(L["Markers size"], ns.LIMITS.size, 1, " px",
    function() return s().map.size end, function(v) s().map.size = v end)
  Slider(L["Markers opacity"], ns.LIMITS.alpha, 5, " %",
    function() return s().map.alpha end, function(v) s().map.alpha = v end)
  for _, kind in ipairs({ { "continent", L["Show on continent maps"] }, { "zone", L["Show on regional maps"] } }) do
    Checkbox(kind[2], function() return s().map[kind[1]] end, function(v) s().map[kind[1]] = v end)
    y = y - 28
  end

  -- Minimap
  Header(L["Minimap"])
  Checkbox(L["Markers on the minimap"], function() return s().minimap.enabled end,
    function(v) s().minimap.enabled = v end)
  y = y - 34
  Slider(L["Minimap markers size"], ns.LIMITS.size, 1, " px",
    function() return s().minimap.size end, function(v) s().minimap.size = v end)
  Slider(L["Minimap markers opacity"], ns.LIMITS.alpha, 5, " %",
    function() return s().minimap.alpha end, function(v) s().minimap.alpha = v end)

  -- What is shown: for which factions (per character), then which kinds of points.
  Box(L["Markers"], 162)
  Label(L["Factions shown (this character)"], 16, y)
  y = y - 16
  local sides = { { "A", FACTION_ALLIANCE or "Alliance" }, { "H", FACTION_HORDE or "Horde" }, { "N", L["Neutral"] } }
  for i, side in ipairs(sides) do
    Checkbox(side[2], function() return factions()[side[1]] end, function(v) factions()[side[1]] = v end,
      16 + (i - 1) * 150)
  end
  y = y - 34
  Label(L["Data"], 16, y)
  y = y - 16
  for _, data in ipairs({ { "transports", L["Ships"] }, { "flights", L["Flight masters"] } }) do
    Checkbox(data[2], function() return s().layers[data[1]].enabled end,
      function(v) s().layers[data[1]].enabled = v end)
    y = y - 28
  end

  ns.RefreshOptions()
  -- a page shown for the first time gets no OnShow: refresh when the Settings panel opens too
  local settingsPanel = _G.SettingsPanel
  if settingsPanel and settingsPanel.HookScript then settingsPanel:HookScript("OnShow", ns.RefreshOptions) end
  category = Settings.RegisterCanvasLayoutCategory(panel, ns.TITLE)
  Settings.RegisterAddOnCategory(category)
  ns.optionsPanel = panel
end

function ns.BuildOptions()
  if category then return end
  local ok = pcall(Build)
  if not ok then category = nil end
end

function ns.OpenOptions()
  -- the game blocks its settings panel in combat, with an error popup
  if InCombatLockdown() then
    ns.Print(L["The settings page can't open during combat."])
    return
  end
  if not category or type(Settings) ~= "table" or type(Settings.OpenToCategory) ~= "function" then
    ns.Print(L["The settings page is not available."])
    return
  end
  local id = category.GetID and category:GetID()
  if id == nil or not pcall(Settings.OpenToCategory, id) then
    ns.Print(L["The settings page is not available."])
  end
end
