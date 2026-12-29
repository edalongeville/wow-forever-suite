-- The options pages (Options -> AddOns -> GFS Nameplates), shown only when the client has the Settings
-- canvas API; otherwise the slash commands are all there is, silently.

local _, ns = ...
local Core = ns.Core
local P = ns.Plate

local Color, Enabled, EnemyMinions, Field, Flag = P.Color, P.Enabled, P.EnemyMinions, P.Field, P.Flag
local GameBits, Method, NpcPlates, Pets, Print = P.GameBits, P.Method, P.NpcPlates, P.Pets, P.Print
local SafeCall, SetFlag, SetNameFont, SoftInteract = P.SafeCall, P.SetFlag, P.SetNameFont, P.SoftInteract
local Stacking, Try = P.Stacking, P.Try

local W = P.Widgets
local db -- GFS_NameplatesDB once ADDON_LOADED ran
P.onReady[#P.onReady + 1] = function(saved)
  db = saved
end

local category -- the registered Settings category, to open it with /gfsnameplates options

-- L returns the options text of key in the client's language (English for any other locale
-- or key missing from it; never an error, also without GetLocale).
local function L(key)
  local locale
  if type(GetLocale) == "function" then
    local ok, v = pcall(GetLocale)
    if ok then
      locale = v
    end
  end
  return Core.Translate(locale, key)
end

local PAGES = { "root", "players", "npcs", "units", "pets" } -- root: the category's own page
-- The narrow sliders (outline thickness, the players' chevron size) sit left of the chevron preview.
local NARROW = { 16, 90, 140, 240 }

local function PageTitle(title)
  return ns.TITLE .. " - " .. title
end

-- AddonVersion returns the .toc's "## Version", or nil.
local function AddonVersion()
  local get = Field(C_AddOns, "GetAddOnMetadata")
  if type(get) ~= "function" then
    get = GetAddOnMetadata
  end
  local version = Try(get, "GFS_Nameplates", "Version")
  return type(version) == "string" and version ~= "" and version or nil
end

-- FontMenu: a drop-down listing Core.FONTS; without the client's UIDropDownMenu API, a button that
-- cycles through them.
local function FontMenu(content, y)
  W.Label(L("name_font"), 260, y - 6)
  local function Saved()
    return type(db) == "table" and db.font
  end
  local function Current()
    return Core.FindFont(Saved()) or Core.FONTS[1]
  end
  local show
  local function Choose(key)
    SafeCall("options font", function()
      SetNameFont(key)
      show()
    end)
  end
  local ok = pcall(function()
    if type(UIDropDownMenu_Initialize) ~= "function" or type(UIDropDownMenu_AddButton) ~= "function"
      or type(UIDropDownMenu_SetText) ~= "function" then
      error("no drop-down API")
    end
    local drop = CreateFrame("Frame", nil, content, "UIDropDownMenuTemplate")
    drop:SetPoint("TOPLEFT", content, "TOPLEFT", 340, y)
    if type(UIDropDownMenu_SetWidth) == "function" then
      UIDropDownMenu_SetWidth(drop, 160)
    end
    UIDropDownMenu_Initialize(drop, function()
      local current = Current()
      for _, f in ipairs(Core.FONTS) do
        local info = type(UIDropDownMenu_CreateInfo) == "function" and UIDropDownMenu_CreateInfo() or {}
        info.text = f.label
        info.checked = f == current
        info.func = function()
          Choose(f.key)
        end
        UIDropDownMenu_AddButton(info)
      end
    end)
    show = function()
      UIDropDownMenu_SetText(drop, Current().label)
    end
  end)
  if not ok then
    local button = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
    button:SetSize(200, 24)
    button:SetPoint("TOPLEFT", content, "TOPLEFT", 360, y)
    show = function()
      button:SetText(Current().label)
    end
    button:SetScript("OnClick", function()
      Choose(Core.NextFont(Saved()))
    end)
  end
  W.OnRefresh(function()
    show()
  end)
end

-- The category page: the suite's header (CHARTER.md §3) under the title, then Enabled, the name font
-- beside it, the game's settings (GameBits), the Overlap group (nameplate stacking).
local function BuildRoot(content)
  local y = W.Separator(-36)
  local intro = W.Label(L("intro"), 16, y)
  Method(intro, "SetJustifyH", "LEFT")
  intro:SetWidth(W.WIDTH)
  local height = Method(intro, "GetStringHeight")
  y = W.Separator(y - math.max(14, type(height) == "number" and height or 14))

  W.Checkbox(L("enabled"), y, Enabled, function(on) SetFlag("enabled", on) end)
  FontMenu(content, y)
  for i, setting in ipairs(GameBits.list) do
    local key = setting.key
    W.GameBox(L(key), y - 10 - 30 * i, key, function() return GameBits.Get(key) end,
      function(on) return GameBits.Set(key, on) end, function(why) return GameBits.Refused(key, why) end)
  end
  W.Group(L("overlap"), y - 144, 100)
  for i, kind in ipairs({ "friendly", "enemy" }) do
    W.GameBox(L("stacking_" .. kind), y - 144 - 30 * i, "nameplate stacking",
      function() return Stacking.Get(kind) end, function(on) return Stacking.Set(on, kind) end, Stacking.Refused)
  end
  W.ResetButton(L("reset"), y - 256, "main")
end

-- PlayerGroup: a group of players with a chevron of its own colour (the name's too), then its text and
-- health bar sizes.
local function PlayerGroup(title, y, height, flag, colour, size, barsize)
  W.Group(title, y, height)
  W.Label(L("chevron_label"), 16, y - 34)
  W.Box(116, y - 28, function() return Flag(flag) end, function(on) SetFlag(flag, on) end)
  W.Label(L("colour_label"), 260, y - 34)
  W.Swatch(y - 28, colour, 360)
  W.Slider(L("text_size"), y - 70, size)
  W.Slider(L("bar_size"), y - 110, barsize)
end

-- Friendly players: the chevron first (one size and outline for group members, friends and
-- guildmates; the preview stays yellow), then each group's own settings.
local function BuildPlayers()
  W.Group(L("chevrons"), -48, 132)
  W.Preview(-92, false, function() return 1, 1, 0 end, "memberoutlinesize", "chevsize")
  W.Slider(L("size"), -96, "chevsize", NARROW)
  W.Slider(L("outline_size"), -136, "memberoutlinesize", NARROW)

  PlayerGroup(L("group_members"), -190, 140, "memberchevron", "color", "textsize", "barsize")
  PlayerGroup(L("friends"), -340, 178, "friendchevron", "friendcolor", "friendsize", "friendbarsize")
  W.FlagBox(L("bnet_friends"), -478, "bnetfriends")
  PlayerGroup(L("guildmates"), -528, 140, "guildchevron", "guildcolor", "guildsize", "guildbarsize")

  -- Friendlies (friendly players outside the group), the only group without a chevron.
  W.Group(L("friendlies"), -678, 252)
  W.FlagBox(L("compact"), -710, "compact")
  W.FlagBox(L("class_colour"), -710, "classcolor", 260)
  W.FlagBox(L("show_level"), -710, "showlevel", 440)
  W.Slider(L("text_size"), -752, "othersize")
  W.Slider(L("bar_size"), -792, "otherbarsize")
  -- Their plates in major cities: one choice or none, with the discreet plates' opacity on its line.
  W.FlagBox(L("capitallight"), -852, "capitallight")
  W.FlagBox(L("capitalhidden"), -892, "capitalhidden")
  W.Slider(L("opacity"), -858, "capitalalpha", { 350, 420, 110, 540 })
  W.ResetButton(L("reset"), -946, "players")
end

-- Friendly NPCs: the game's friendly NPC nameplates and the interaction soft target (gamepad), then
-- name only and the name's text size. Role icons: on or off, their size and opacity.
local function BuildNpcs()
  W.GameBox(L("npc_plates"), -56, "friendly NPC nameplates", NpcPlates.Get, NpcPlates.Set, NpcPlates.Refused)
  W.GameBox(L("soft_interact"), -56, "interaction soft target", SoftInteract.Get, SoftInteract.Set,
    SoftInteract.Refused, 260)
  W.FlagBox(L("compact"), -96, "npccompact")
  W.Slider(L("text_size"), -138, "npcsize")

  W.Group(L("role_icons"), -178, 154)
  W.FlagBox(L("show_icons"), -210, "npcicons")
  W.Slider(L("icon_size"), -252, "npciconsize")
  W.Slider(L("icon_alpha"), -292, "npciconalpha")
  W.ResetButton(L("reset"), -348, "npcs")
end

-- ColourRow: the colour of a unit's name and marks, with a preview of the mark and its outline.
local function ColourRow(y, key, outline, size, questIcons)
  W.Label(L("name_colour"), 16, y - 6)
  W.Swatch(y, key)
  W.Preview(y, true, function() return Color(key) end, outline, size, questIcons)
  W.Slider(L("outline_size"), y - 46, outline, NARROW)
end

-- Attackable units: the enemies' name and their plates' size in dungeons, the quest hostiles (yours,
-- then your party's: the kill / loot icons take the chevron's size), the focus's target, the totems.
local function BuildUnits()
  W.Group(L("enemies"), -48, 120)
  W.Slider(L("text_size"), -88, "enemysize")
  W.Slider(L("dungeon_size"), -128, "dungeonscale")

  for _, group in ipairs({ { "hostiles", -178, "hostile" }, { "party_hostiles", -380, "partyquest" } }) do
    local y, prefix = group[2], group[3]
    W.Group(L(group[1]), y, 192)
    ColourRow(y - 34, prefix .. "color", prefix .. "outlinesize", prefix .. "chevsize", true)
    W.Slider(L("icon_size"), y - 120, prefix .. "chevsize")
    W.Slider(L("text_size"), y - 160, prefix .. "size")
  end

  W.Group(L("focus_title"), -582, 188)
  W.FlagBox(L("focus"), -610, "focus")
  ColourRow(-646, "focuscolor", "focusoutlinesize", "focuschevsize")
  W.Slider(L("chevron_size"), -732, "focuschevsize")

  -- Enemy totems: our icon, the game's setting that gives them a plate, and the icon's size.
  W.Group(L("totems_title"), -782, 150)
  W.FlagBox(L("totemicons"), -810, "totemicons")
  W.GameBox(L("enemyminions"), -840, "enemy minion nameplates", EnemyMinions.Get, EnemyMinions.Set,
    EnemyMinions.Refused)
  W.Slider(L("icon_size"), -882, "totemiconsize")
  W.ResetButton(L("reset"), -944, "units")
end

-- Pets: the game's two pet nameplate settings.
local function BuildPets()
  for i, kind in ipairs({ "friendly", "enemy" }) do
    W.GameBox(L("pets_" .. kind), -26 - 30 * i, "pet nameplates", function() return Pets.Get(kind) end,
      function(on) return Pets.Set(on, kind) end, function(why) return Pets.Refused(why, kind) end)
  end
  W.ResetButton(L("reset"), -136, "pets")
end

local function BuildPanel()
  if type(Settings) ~= "table" or type(Settings.RegisterCanvasLayoutCategory) ~= "function"
    or type(Settings.RegisterAddOnCategory) ~= "function" or type(CreateFrame) ~= "function" then
    return
  end
  local pages = {
    root = W.NewPage(ns.TITLE, 450),
    players = W.NewPage(L("page_players"), 994),
    npcs = W.NewPage(L("page_npcs"), 396),
    units = W.NewPage(L("page_units"), 990),
    pets = W.NewPage(L("pets"), 200),
  }
  local build = { root = BuildRoot, players = BuildPlayers, npcs = BuildNpcs, units = BuildUnits, pets = BuildPets }
  local version = AddonVersion()
  for _, key in ipairs(PAGES) do
    local content = W.On(pages[key])
    local title = key == "root" and ns.TITLE .. (version and " " .. version or "") or PageTitle(pages[key].title)
    W.Label(title, 16, -16, "GameFontNormalLarge")
    build[key](content)
  end
  P.RefreshPanel = W.Refresh

  -- The category and its sub-categories. A client without sub-categories gets one category per page.
  category = Settings.RegisterCanvasLayoutCategory(pages.root.panel, ns.TITLE)
  Settings.RegisterAddOnCategory(category)
  for _, key in ipairs({ "players", "npcs", "units", "pets" }) do
    local page = pages[key]
    local sub = Settings.RegisterCanvasLayoutSubcategory
    if type(sub) ~= "function" or not pcall(sub, category, page.panel, page.title) then
      Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutCategory(page.panel, PageTitle(page.title)))
    end
  end
end

-- OpenOptions opens the panel (/gfsnameplates options). It may be refused in combat: never an error.
local function OpenOptions()
  if not category or type(Settings) ~= "table" or type(Settings.OpenToCategory) ~= "function" then
    Print("the options panel is not available on this client: use the /gfsnameplates commands")
    return
  end
  local id = Method(category, "GetID")
  -- The game protects opening its settings panel in combat: a call would be blocked with an error
  -- popup (ADDON_ACTION_BLOCKED), which pcall does not catch.
  if id == nil or Try(InCombatLockdown) == true or not pcall(Settings.OpenToCategory, id) then
    Print("could not open the options panel (in combat?): try again out of combat")
  end
end

-- The game's add-on menu under the minimap's calendar (the "Addon Compartment", patch 10.1.0 and
-- the Forever client): `## AddonCompartmentFunc` in the .toc names this global, called on a click
-- on GFS Nameplates' entry (its icon is the .toc's IconTexture). It opens the options, like
-- /gfsnameplates options. A global, not a local: the .toc can only name globals.
function GFS_Nameplates_OnAddonCompartmentClick()
  SafeCall("addon compartment", OpenOptions)
end

P.BuildPanel = BuildPanel
P.OpenOptions = OpenOptions
