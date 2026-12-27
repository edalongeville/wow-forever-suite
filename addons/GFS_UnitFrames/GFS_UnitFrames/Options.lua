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

-- The menu that chooses the spell of a click: the game's own action, then the spells that can be
-- cast on an ally. A spell with several ranks opens a list of them, the highest known first.
local function spellDropdown(panel, click, y)
  local dropdown = CreateFrame("DropdownButton", nil, panel, "WowStyle1DropdownTemplate")
  dropdown:SetPoint("TOPLEFT", panel, "TOPLEFT", 160, y + 6)
  dropdown:SetWidth(260)
  local none = L["NONE_" .. click.key:upper()]

  local function selected(data)
    local choice = ns.db.spells[click.key]
    if not data or not choice then return not data and not choice end
    if data.rank or choice.rank then return data.rank == choice.rank and data.id == choice.id end
    return ns.Spells.Name(data.id) == ns.Spells.Name(choice.id)
  end
  local function choose(data)
    ns.db.spells[click.key] = data and { id = data.id, rank = data.rank } or nil
    notice:SetText(ns.Frames.Update() and "" or L.AFTER_COMBAT)
    Options.ShowChoice(dropdown, click)
  end

  dropdown:SetupMenu(function(_, root)
    root:SetScrollMode(400)
    root:CreateRadio(none, function() return selected(nil) end, function() choose(nil) end)
    for _, spell in ipairs(ns.Spells.Helpful()) do
      local best = { id = spell.id }
      if #spell.ranks < 2 then
        root:CreateRadio(spell.name, selected, choose, best)
      else
        local sub = root:CreateButton(spell.name)
        sub:CreateRadio(L.HIGHEST_RANK, selected, choose, best)
        for i = #spell.ranks, 1, -1 do
          local rank = spell.ranks[i]
          sub:CreateRadio(rank.text, selected, choose, { id = rank.id, rank = true })
        end
      end
    end
  end)
  refreshers[#refreshers + 1] = function() Options.ShowChoice(dropdown, click) end
end

-- The text of a closed menu: the spell, with its rank when an exact one was chosen.
function Options.ShowChoice(dropdown, click)
  local choice = ns.db.spells[click.key]
  local text = L["NONE_" .. click.key:upper()]
  if choice then
    text = ns.Spells.Name(choice.id) or "?"
    local rank = choice.rank and Try(C_Spell.GetSpellSubtext, choice.id)
    if rank and rank ~= "" then text = text .. " (" .. rank .. ")" end
  end
  dropdown:OverrideText(text)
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
    y = y - 34
  end
  notice = label("", 16, "GameFontDisable")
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
