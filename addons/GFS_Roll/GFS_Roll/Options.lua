-- The options in the game's Settings panel (Options -> AddOns -> GFS Roll), also opened by /gfsroll
-- and by the add-on menu by the minimap (Commands.lua): the main page, "Recommendation" and "Recent
-- rolls". Canvas categories with plain widgets (Widgets.lua), as in tools/templates.
local ADDON, ns = ...
local L, Try = ns.L, ns.Try

local category

local function S() return GFS_RollDB.settings end

local function Version()
  return Try(C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata, ADDON, "Version")
end

-- The Settings panel covers the middle of the screen: close it before showing something there.
local function CloseSettings()
  local panel = _G.SettingsPanel
  if panel and panel.IsShown and panel:IsShown() then
    if HideUIPanel then pcall(HideUIPanel, panel) else panel:Hide() end
  end
end

local function ConfirmClear()
  if not (StaticPopup_Show and StaticPopupDialogs) then return ns.ClearHistory() end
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
end

local function MainPage()
  local page = ns.OptionsPage(ns.TITLE)
  local version = Version()
  page:Text(ns.TITLE .. (version and (" " .. version) or ""), 16, 0, "GameFontNormalLarge")
  page.y = page.y - 20
  page:Separator()
  local intro = page:Text(L.OPT_INTRO, 16)
  intro:SetWidth(ns.OPTIONS_WIDTH)
  page.y = page.y - math.max(14, Try(intro.GetStringHeight, intro) or 14)
  page:Separator()

  page:Header(L.OPT_DISPLAY)
  page:Checkbox(L.OPT_ATTACH, function() return S().attach end, ns.SetAttach)
  page:Checkbox(L.OPT_LIST_ALWAYS, function() return S().listAlways end, ns.SetListAlways)
  page.y = page.y - 6
  local moveButton
  moveButton = page:Button(L.OPT_MOVE, 16, 200, function()
    if ns.IsMoving() then
      ns.ToggleMove() -- lock
      moveButton:SetText(L.OPT_MOVE)
    else
      CloseSettings()
      ns.ToggleMove()
    end
  end)
  page:OnRefresh(function() moveButton:SetText(ns.IsMoving() and L.OPT_LOCK or L.OPT_MOVE) end)
  page:Button(L.OPT_RESET_POS, 224, 160, function() ns.ResetRollPosition() end)
  page.y = page.y - 30
  -- on their own row: four buttons do not fit the width of the Settings panel
  page:Button(L.OPT_TEST, 16, 200, function()
    CloseSettings()
    ns.RunTest(1)
  end)
  page:Button(L.OPT_TEST_5, 224, 160, function()
    CloseSettings()
    ns.RunTest(5)
  end)
  page.y = page.y - 32

  page:Header(L.OPT_HISTORY)
  page:Button(L.OPT_OPEN_HISTORY, 16, 200, function()
    CloseSettings()
    ns.ToggleHistory()
  end)
  page:Button(L.OPT_CLEAR, 224, 160, ConfirmClear)
  page.y = page.y - 40
  page:Slider(L.OPT_MAX_HISTORY, 50, 500, 50, "maxHistory", ns.SetMaxHistory)
  page.y = page.y - 68

  -- Data source: three checkboxes acting as radio buttons
  page:Header(L.OPT_DATA)
  for _, src in ipairs({ { "auto", L.OPT_SOURCE_AUTO }, { "api", L.OPT_SOURCE_API }, { "chat", L.OPT_SOURCE_CHAT } }) do
    page:Checkbox(src[2], function() return S().source == src[1] end, function()
      ns.SetSource(src[1])
      page:Refresh()
    end)
  end
  local inUse = page:Text("", 48, -2, "GameFontDisableSmall")
  page:OnRefresh(function()
    inUse:SetText(L.OPT_IN_USE:format(ns.RC:UseAPI() and L.OPT_SOURCE_API or L.OPT_SOURCE_CHAT))
  end)
  page.y = page.y - 24
  page:Checkbox(L.OPT_DEBUG, function() return S().debug end, ns.SetDebug)
  return page
end

-- A sub-page's title and explanation.
local function SubPage(title, intro)
  local page = ns.OptionsPage(title)
  page:Text(title, 16, 0, "GameFontNormalLarge")
  page.y = page.y - 28
  page:Text(intro, 16):SetWidth(580)
  page.y = page.y - 52
  return page
end

local function AdvicePage()
  local page = SubPage(L.ADV_TITLE, L.ADV_INTRO)
  page:Checkbox(L.OPT_ADVICE, function() return S().advice end, function(on)
    S().advice = on
    ns.RefreshAdvice()
  end)
  page.y = page.y - 10
  page:Text(L.OPT_SPEC, 16, 0, "GameFontNormal")
  page.y = page.y - 24
  -- the specs, as radio buttons
  local class = ns.MyClass()
  for i = 1, #(ns.SPECS[class or ""] or {}) do
    page:Checkbox(ns.SpecName(class, i), function()
      local spec, picked = ns.GetSpec()
      return picked and i == spec
    end, function()
      ns.SetSpec(i)
      page:Refresh()
    end)
  end
  return page
end

local DIR_LABEL = {
  auto = L.FEED_DIR_AUTO, up = L.FEED_DIR_UP, down = L.FEED_DIR_DOWN, left = L.FEED_DIR_LEFT, right = L.FEED_DIR_RIGHT,
}

local function FeedPage()
  local page = SubPage(L.FEED_OPT_TITLE, L.FEED_OPT_INTRO)
  page:Checkbox(L.FEED_OPT_ENABLE, function() return S().feed end, ns.SetFeed)
  page.y = page.y - 8
  page:Slider(L.FEED_OPT_SIZE, 5, 50, 5, "feedSize", ns.SetFeedSize)
  page.y = page.y - 40
  page:Slider(L.FEED_OPT_VISIBLE, 1, 10, 1, "feedVisible", ns.SetFeedVisible)
  page.y = page.y - 40
  -- which way the list opens: a click goes to the next choice
  for _, way in ipairs({ { "feedV", L.FEED_OPT_V, 16 }, { "feedH", L.FEED_OPT_H, 284 } }) do
    local key, text = way[1], way[2]
    local button
    local function show() button:SetText(text:format(DIR_LABEL[S()[key]])) end
    button = page:Button("", way[3], 260, function()
      ns.CycleFeedDirection(key)
      show()
    end)
    page:OnRefresh(show)
  end
  page.y = page.y - 34
  page:Button(L.FEED_OPT_RESET, 16, 260, function() ns.ResetFeedPosition() end)
  return page
end

local function Build()
  if type(Settings) ~= "table" or type(Settings.RegisterCanvasLayoutCategory) ~= "function"
    or type(Settings.RegisterAddOnCategory) ~= "function" then
    return
  end
  local main = MainPage()
  main:Finish()
  category = Settings.RegisterCanvasLayoutCategory(main.panel, ns.TITLE)
  Settings.RegisterAddOnCategory(category)
  ns.optionsPanel = main.panel
  if not Settings.RegisterCanvasLayoutSubcategory then return end
  for _, sub in ipairs({ { "adviceOptions", AdvicePage }, { "feedOptions", FeedPage } }) do
    local page = sub[2]()
    page:Finish()
    Settings.RegisterCanvasLayoutSubcategory(category, page.panel, page.panel.name)
    ns[sub[1]] = page.panel
  end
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
