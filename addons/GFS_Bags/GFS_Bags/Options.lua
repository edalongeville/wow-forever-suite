-- The settings page in the game's Settings panel (Options -> AddOns -> GFS Bags), also opened by
-- /gfsbags options (/gfsbags alone opens the bags). Its header is the suite's (CHARTER.md §3):
--   GFS Bags <version>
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

-- The known characters, every ruleset, each with its Forget button (not the logged-in one). The
-- list scrolls.
local ROW, LIST_HEIGHT = 24, 240
function Options.Characters()
  local list = {}
  for guid, char in pairs(ns.db.characters) do
    list[#list + 1] = { guid = guid, char = char, current = guid == ns.guid }
  end
  table.sort(list, function(a, b)
    local x, y = a.char.name or "", b.char.name or ""
    if x ~= y then return x < y end
    return a.guid < b.guid
  end)
  return list
end

local function characterList(panel, y)
  local scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, y)
  scroll:SetSize(WIDTH - 24, LIST_HEIGHT)
  local content = CreateFrame("Frame", nil, scroll)
  content:SetSize(WIDTH - 24, 1)
  scroll:SetScrollChild(content)
  local rows = {}
  panel.rows = rows

  local function fill()
    local list = Options.Characters()
    for i, entry in ipairs(list) do
      local row = rows[i]
      if not row then
        row = CreateFrame("Frame", nil, content)
        row:SetSize(WIDTH - 24, ROW)
        row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -(i - 1) * ROW)
        row.name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        row.name:SetPoint("LEFT", 0, 0)
        row.forget = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
        row.forget:SetSize(90, 20)
        row.forget:SetPoint("RIGHT", 0, 0)
        row.forget:SetText(L["Forget"])
        rows[i] = row
      end
      local ruleset = entry.char.ruleset
      row.name:SetText(ns.Owners.Name(entry) .. (ruleset and " |cff999999(" .. ruleset .. ")|r" or ""))
      row.forget:SetShown(not entry.current)
      row.forget:SetScript("OnClick", function()
        ns.db.characters[entry.guid] = nil
        ns.Characters.DropGuilds(ns.db.characters, ns.db.guilds)
        fill()
      end)
      row:Show()
    end
    for i = #list + 1, #rows do rows[i]:Hide() end
    content:SetHeight(math.max(1, #list * ROW))
  end
  refreshers[#refreshers + 1] = fill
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
  local intro = label(L["OPT_INTRO"], 16)
  intro:SetWidth(WIDTH)
  y = y - math.max(14, Try(intro.GetStringHeight, intro) or 14)
  y = separator(panel, y)

  -- a check box for ns.db.settings[key]
  local function checkbox(text, key, changed)
    local cb = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    cb:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, y)
    cb:SetScript("OnClick", function(self)
      ns.db.settings[key] = self:GetChecked() and true or false
      if changed then changed() end
    end)
    refreshers[#refreshers + 1] = function() cb:SetChecked(ns.db.settings[key]) end
    panel[key] = cb
    y = y - 8
    label(text, 48)
    y = y - 22
  end
  checkbox(L["OPT_TOOLTIPS"], "tooltips")
  checkbox(L["OPT_HIDE_BAR"], "hideBar", ns.Equipped.UpdateBar)
  y = y - 12

  label(L["OPT_CHARACTERS"], 16, "GameFontNormal")
  y = y - 18
  local help = label(L["OPT_CHARACTERS_HELP"], 16, "GameFontHighlightSmall")
  help:SetWidth(WIDTH)
  y = y - math.max(12, Try(help.GetStringHeight, help) or 12) - 8
  characterList(panel, y)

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
  if not ok then ns.Print(L["OPT_UNAVAILABLE"], err) end
end

function Options.Open()
  -- the game blocks its settings panel in combat, with an error popup
  if InCombatLockdown() then
    ns.Print(L["OPT_COMBAT"])
    return
  end
  local id = category and category.GetID and category:GetID()
  if not id or not Try(function() Settings.OpenToCategory(id) return true end) then
    ns.Print(L["OPT_UNAVAILABLE"])
  end
end
