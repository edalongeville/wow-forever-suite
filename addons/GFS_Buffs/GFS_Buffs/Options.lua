-- The settings page in the game's Settings panel (Options -> AddOns -> GFS Buffs), also opened by
-- /gfsbuffs. Its header is the suite's (CHARTER.md §3):
--   GFS Buffs <version>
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

local ROW, MENU_X = 30, 220

-- choices(): { value, text } each, read when the menu opens: spells are learned meanwhile.
local function dropdown(panel, y, choices, get, set)
  local menu = CreateFrame("DropdownButton", nil, panel, "WowStyle1DropdownTemplate")
  menu:SetPoint("TOPLEFT", panel, "TOPLEFT", MENU_X, y + 6)
  menu:SetWidth(240)
  refreshers[#refreshers + 1] = function()
    for _, choice in ipairs(choices()) do
      if get() == choice[1] then menu:OverrideText(choice[2]) end
    end
  end
  menu:SetupMenu(function(_, root)
    for _, choice in ipairs(choices()) do
      root:CreateRadio(choice[2], function(value) return get() == value end, function(value)
        set(value)
        Options.Refresh()
        ns.Prompt.Update()
      end, choice[1])
    end
  end)
end

local function checkbox(panel, y, get, set)
  local box = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
  box:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, y)
  box:SetScript("OnClick", function(self)
    set(self:GetChecked() and true or false)
    ns.Prompt.Update()
  end)
  refreshers[#refreshers + 1] = function() box:SetChecked(get()) end
end

-- What may be chosen for one of the player's own families.
local function ownChoices(family)
  local list = { { "auto", family.learned and L.AUTO_LAST or L.AUTO }, { "none", L.NONE } }
  for _, spell in ipairs(ns.Own.Known(family)) do list[#list + 1] = { spell[1], ns.Book.Name(spell[2]) } end
  return list
end

-- And for a buff put on others.
local function otherChoices(slot)
  if not slot.blessing then
    return { { "group", L.FOR_GROUP }, { "self", L.FOR_SELF }, { "none", L.NONE } }
  end
  local list = { { "auto", L.AUTO_CLASS }, { "none", L.NONE } }
  for _, buff in ipairs(slot.buffs) do
    if ns.Book.Knows(buff[2]) then list[#list + 1] = { buff[1], ns.Book.Name(buff[2]) } end
  end
  return list
end

-- The effects learned (Items.lua), each ticked while it is suggested.
local function effectsMenu(panel, y)
  local menu = CreateFrame("DropdownButton", nil, panel, "WowStyle1DropdownTemplate")
  menu:SetPoint("TOPLEFT", panel, "TOPLEFT", MENU_X, y + 6)
  menu:SetWidth(240)
  refreshers[#refreshers + 1] = function()
    local kept, on = ns.Items.Kept(), 0
    for _, one in ipairs(kept) do on = on + (one[2].off and 0 or 1) end
    menu:OverrideText(#kept == 0 and L.ITEMS_NONE or L.ITEMS_SOME:format(on, #kept))
  end
  menu:SetupMenu(function(_, root)
    local kept = ns.Items.Kept()
    if #kept == 0 then root:CreateTitle(L.ITEMS_HOW) end
    for _, one in ipairs(kept) do
      local entry = one[2]
      root:CreateCheckbox(ns.Items.Label(one[1], entry), function() return not entry.off end, function()
        entry.off = not entry.off or nil
        Options.Refresh()
        ns.Prompt.Update()
      end)
    end
  end)
end

-- The page scrolls: some classes have more than fits. The bar shows only when there is something to scroll.
local function scrolled(outer)
  local scroll = CreateFrame("ScrollFrame", nil, outer, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", outer, "TOPLEFT", 0, -4)
  scroll:SetPoint("BOTTOMRIGHT", outer, "BOTTOMRIGHT", -28, 4)
  scroll.scrollBarHideable = true
  local page = CreateFrame("Frame", nil, scroll)
  scroll:SetScrollChild(page)
  return page
end

local function build()
  local outer = CreateFrame("Frame")
  outer.name = ns.TITLE
  outer:SetScript("OnShow", Options.Refresh)
  local panel = scrolled(outer)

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

  local function option(text, get, set)
    checkbox(panel, y, get, set)
    y = y - 9
    label(text, 50)
    y = y - 17
  end
  local function account(field)
    return function() return ns.account[field] end, function(on) ns.account[field] = on end
  end
  label(L.OPT_WHAT, 16, "GameFontNormal")
  y = y - 20
  option(L.OPT_OWN, account("own"))
  if ns.Pet.IsHunter() then option(L.OPT_PET, account("pet")) end
  if #ns.Others.Slots() > 0 then
    option(L.OPT_GROUP, account("group"))
    for _, slot in ipairs(ns.Others.Slots()) do
      if slot.buffs[1][3] then
        option(L.OPT_TOGETHER, account("together"))
        break
      end
    end
    option(L.OPT_GIFTS, account("gifts"))
  end
  if ns.Raise.Class() then option(L.OPT_RAISE, account("raise")) end
  if #ns.Others.Slots() > 0 or ns.Raise.Class() then option(L.OPT_PASSERS, account("passers")) end
  option(L.OPT_ITEMS, account("items"))
  option(L.OPT_CITIES, account("cities"))

  y = y - 14
  label(L.OPT_SPELLS, 16, "GameFontNormal")
  y = y - 26
  for _, slot in ipairs(ns.Others.Slots()) do
    label(slot.blessing and L.BLESSING or ns.Book.Name(slot.buffs[1][2]) or slot.key, 16)
    dropdown(panel, y, function() return otherChoices(slot) end,
      function() return ns.Others.Choice(slot) end, function(value) ns.char.others[slot.key] = value end)
    y = y - ROW
  end
  for _, family in ipairs(ns.Own.Families()) do
    label(L["OWN_" .. family.key:upper()], 16)
    dropdown(panel, y, function() return ownChoices(family) end,
      function() return ns.Own.Choice(family) end, function(value) ns.char.own[family.key] = value end)
    y = y - ROW
  end
  label(L.ITEMS, 16)
  effectsMenu(panel, y)
  y = y - ROW

  y = y - 4
  label(L.OPT_BUTTON, 16, "GameFontNormal")
  y = y - 20
  option(L.OPT_SHOWN, account("shown"))
  option(L.OPT_EMPTY, account("empty"))
  y = y - 8
  local hint = label(L.OPT_HINT, 16, "GameFontDisableSmall")
  hint:SetWidth(WIDTH)
  panel:SetSize(WIDTH + 40, 60 - y)

  category = Settings.RegisterCanvasLayoutCategory(outer, ns.TITLE)
  Settings.RegisterAddOnCategory(category)
  Options.Refresh()
  -- a page shown for the first time gets no OnShow: refresh when the Settings panel opens too
  local settingsPanel = _G.SettingsPanel
  if settingsPanel and settingsPanel.HookScript then settingsPanel:HookScript("OnShow", Options.Refresh) end
  Options.page = panel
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
