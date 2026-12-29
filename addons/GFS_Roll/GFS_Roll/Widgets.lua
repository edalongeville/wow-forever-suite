-- The widgets of the options pages (Options.lua). ns.OptionsPage(title) returns a page: its panel, and
-- methods that add a widget at page.y and move it down where the widget says so. Every control shows
-- its saved value again each time the page or the Settings panel shows.
local _, ns = ...
local Try = ns.Try

local Page = {}
Page.__index = Page

-- The suite's separator (CHARTER.md §3): a thin gold line fading out at both ends, a small gold
-- diamond in its middle.
local WIDTH, GOLD = 560, { 0.85, 0.7, 0.4 }
ns.OPTIONS_WIDTH = WIDTH

local function Fade(tex, fromAlpha, toAlpha)
  local r, g, b = GOLD[1], GOLD[2], GOLD[3]
  tex:SetColorTexture(1, 1, 1, 1)
  local done = type(CreateColor) == "function" and Try(function()
    tex:SetGradient("HORIZONTAL", CreateColor(r, g, b, fromAlpha), CreateColor(r, g, b, toAlpha))
    return true
  end)
  if not done then tex:SetColorTexture(r, g, b, 0.6) end
end

function ns.OptionsPage(title)
  local page = setmetatable({ y = -16, refreshers = {}, refreshing = false }, Page)
  page.panel = CreateFrame("Frame")
  page.panel.name = title
  return page
end

function Page:Refresh()
  self.refreshing = true
  for _, refresh in ipairs(self.refreshers) do refresh() end
  self.refreshing = false
end

function Page:OnRefresh(fn) self.refreshers[#self.refreshers + 1] = fn end

-- The page is filled in when it is built, and again each time the Settings panel opens and each time it
-- shows: a page shown for the first time gets no OnShow (it was already "shown" before Settings took
-- it), which left every box unticked on the first visit.
function Page:Finish()
  local function refresh() self:Refresh() end
  self.panel:SetScript("OnShow", refresh)
  refresh()
  local settings = _G.SettingsPanel
  if settings and settings.HookScript then settings:HookScript("OnShow", refresh) end
end

function Page:Text(text, x, dy, template)
  local fs = self.panel:CreateFontString(nil, "ARTWORK", template or "GameFontHighlight")
  fs:SetPoint("TOPLEFT", self.panel, "TOPLEFT", x, self.y + (dy or 0))
  fs:SetJustifyH("LEFT")
  fs:SetText(text)
  return fs
end

function Page:Separator()
  local panel, y, half = self.panel, self.y - 10, WIDTH / 2 - 8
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
  self.y = y - 14
end

function Page:Header(text)
  self.y = self.y - 16
  self:Text(text, 16, 0, "GameFontNormal")
  self.y = self.y - 22
end

-- A check box showing get() and calling set(on) on a click.
function Page:Checkbox(text, get, set)
  local cb = CreateFrame("CheckButton", nil, self.panel, "UICheckButtonTemplate")
  cb:SetPoint("TOPLEFT", self.panel, "TOPLEFT", 16, self.y)
  self:Text(text, 48, -6)
  cb:SetScript("OnClick", function(box)
    if not self.refreshing then set(box:GetChecked() and true or false) end
  end)
  self:OnRefresh(function() cb:SetChecked(get()) end)
  self.y = self.y - 28
  return cb
end

function Page:Button(text, x, width, onClick)
  local b = CreateFrame("Button", nil, self.panel, "UIPanelButtonTemplate")
  b:SetSize(width, 24)
  b:SetPoint("TOPLEFT", self.panel, "TOPLEFT", x, self.y)
  b:SetText(text)
  b:SetScript("OnClick", onClick)
  return b
end

-- A label, a slider from lo to hi by step and its value, for settings[key]: set(v) is called when the
-- player moves it to another value.
function Page:Slider(text, lo, hi, step, key, set)
  local function get() return GFS_RollDB.settings[key] end
  self:Text(text, 16)
  local slider = CreateFrame("Slider", nil, self.panel, "OptionsSliderTemplate")
  slider:SetPoint("TOPLEFT", self.panel, "TOPLEFT", 200, self.y - 2)
  slider:SetWidth(200)
  slider:SetMinMaxValues(lo, hi)
  slider:SetValueStep(step)
  if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
  for _, part in ipairs({ "Low", "High", "Text" }) do
    if type(slider[part]) == "table" and slider[part].SetText then slider[part]:SetText("") end
  end
  local value = self:Text("", 412)
  slider:SetScript("OnValueChanged", function(_, v)
    v = math.floor(v / step + 0.5) * step
    value:SetText(tostring(v))
    if not self.refreshing and v ~= get() then set(v) end
  end)
  self:OnRefresh(function()
    slider:SetValue(get())
    value:SetText(tostring(get()))
  end)
  return slider
end
