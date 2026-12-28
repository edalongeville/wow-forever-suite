-- GFS Nameplates: the options panel. Loaded after Settings.lua.

local _, ns = ...
local Core = ns.Core
local P = ns.Plate

local BACKDROP_TEXTURE = P.BACKDROP_TEXTURE
local CHEVRON_HEIGHT = P.CHEVRON_HEIGHT
local CHEVRON_TEXTURE = P.CHEVRON_TEXTURE
local Color = P.Color
local Enabled = P.Enabled
local Factor = P.Factor
local Field = P.Field
local Flag = P.Flag
local LOWER_ALPHA = P.LOWER_ALPHA
local Method = P.Method
local NPC_PLATES_REFUSED = P.NPC_PLATES_REFUSED
local NpcPlates = P.NpcPlates
local OUTLINE_DIRS = P.OUTLINE_DIRS
local OUTLINE_UNIT = P.OUTLINE_UNIT
local Print = P.Print
local QuestMarks = P.QuestMarks
local ResetPage = P.ResetPage
local SINGLE_HEIGHT = P.SINGLE_HEIGHT
local STEP = P.STEP
local SafeCall = P.SafeCall
local SetColor = P.SetColor
local SetFactor = P.SetFactor
local SetFlag = P.SetFlag
local SetNameFont = P.SetNameFont
local SetNpcPlates = P.SetNpcPlates
local SoftInteract = P.SoftInteract
local Stacking = P.Stacking
local Pets = P.Pets
local GameBits = P.GameBits
local EnemyMinions = P.EnemyMinions
local Try = P.Try
local V_HEIGHT = P.V_HEIGHT
local V_WIDTH = P.V_WIDTH
local db -- GFS_NameplatesDB once ADDON_LOADED ran
P.onReady[#P.onReady + 1] = function(saved)
  db = saved
end

-- ---------------------------------------------------------------------------------------
-- Options panel (Options -> AddOns -> GFS Nameplates). Plain widgets on our own canvas, shown
-- only when the client has the Settings canvas API; otherwise the slash commands are all there
-- is, silently.

local category -- the registered Settings category, to open it with /gfsnameplates options
local RefreshPanel -- sets the controls from the saved values, once the panel exists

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

local function BuildPanel()
  if type(Settings) ~= "table" or type(Settings.RegisterCanvasLayoutCategory) ~= "function"
    or type(Settings.RegisterAddOnCategory) ~= "function" or type(CreateFrame) ~= "function" then
    return
  end
  local refreshing = false -- true while the controls are set from the saved values

  -- The options are split into pages, like the Settings sub-categories of other addons: the
  -- GFS Nameplates category itself (the header and the main settings) and its sub-categories Friendly
  -- players, Friendly NPCs and Attackable units. Each page is a scroll frame (scroll bar on the right, 28 px
  -- margin, shown only when the page is taller than the panel) whose child frame holds its
  -- widgets; `content` is the page the widgets below are created on (the helpers read it when they
  -- are called), switched before each section. Every page refreshes all the controls when it is
  -- shown.
  local content
  local function NewPage(title, height)
    local panel = CreateFrame("Frame", nil, nil)
    panel.name = title
    -- A new frame counts as shown: the game's Show() on the first visit would then fire no OnShow,
    -- leaving the controls empty until the page is opened again.
    panel:Hide()
    local scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, -4)
    scroll:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -28, 4)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(600, height)
    scroll:SetScrollChild(child)
    -- The scroll bar only when there is something to scroll: the template's own handler hides it
    -- with scrollBarHideable (ScrollFrame_OnScrollRangeChanged), and SyncBar does it again after
    -- that handler and when the page is shown, from the frame's scroll range (0: it all fits).
    scroll.scrollBarHideable = true
    local function SyncBar()
      local bar = Field(scroll, "ScrollBar")
      local range = Method(scroll, "GetVerticalScrollRange")
      if type(bar) ~= "table" or type(range) ~= "number" then
        return
      end
      if range > 0.5 then
        Method(bar, "Show")
      else
        Method(bar, "Hide")
        Method(scroll, "SetVerticalScroll", 0)
      end
    end
    Method(scroll, "HookScript", "OnScrollRangeChanged", function()
      SafeCall("options scroll bar", SyncBar)
    end)
    panel:SetScript("OnShow", function()
      SafeCall("options panel show", RefreshPanel)
      SafeCall("options scroll bar", SyncBar)
    end)
    return { panel = panel, content = child, title = title }
  end
  local pages = {
    root = NewPage("GFS Nameplates", 450),
    players = NewPage(L("page_players"), 994),
    npcs = NewPage(L("page_npcs"), 396),
    units = NewPage(L("page_units"), 990),
    pets = NewPage(L("pets"), 200),
  }

  local function Label(text, x, y, template)
    local fs = content:CreateFontString(nil, "ARTWORK", template or "GameFontHighlight")
    fs:SetPoint("TOPLEFT", content, "TOPLEFT", x, y)
    fs:SetText(text)
    return fs
  end

  -- The category's title carries the addon's version (the .toc's "## Version", read with
  -- C_AddOns.GetAddOnMetadata, else the older global GetAddOnMetadata; none: the name alone).
  local rootTitle = "GFS Nameplates"
  local getMeta = Field(C_AddOns, "GetAddOnMetadata")
  if type(getMeta) ~= "function" then
    getMeta = GetAddOnMetadata
  end
  local version = type(getMeta) == "function" and Try(getMeta, "GFS_Nameplates", "Version") or nil
  if type(version) == "string" and version ~= "" then
    rootTitle = rootTitle .. " " .. version
  end
  -- Page titles: "GFS Nameplates" on the category, "GFS Nameplates - <page>" on each sub-category.
  for _, key in ipairs({ "root", "players", "npcs", "units", "pets" }) do
    content = pages[key].content
    Label(key == "root" and rootTitle or ("GFS Nameplates - " .. pages[key].title), 16, -16, "GameFontNormalLarge")
  end

  -- The suite's header on the category's own page (CHARTER.md §3): the name and version above (the
  -- title), then a separator, what the addon does, a separator, then the settings.
  -- The separator is a thin gold line fading out at both ends, with a small gold diamond in its
  -- middle. Returns the y below it.
  local SEPARATOR_WIDTH, GOLD = 560, { 0.85, 0.7, 0.4 }
  local function Fade(tex, fromAlpha, toAlpha)
    local r, g, b = GOLD[1], GOLD[2], GOLD[3]
    tex:SetColorTexture(1, 1, 1, 1)
    local done = type(CreateColor) == "function" and pcall(function()
      tex:SetGradient("HORIZONTAL", CreateColor(r, g, b, fromAlpha), CreateColor(r, g, b, toAlpha))
    end)
    if not done then
      tex:SetColorTexture(r, g, b, 0.6)
    end
  end
  local function Separator(y)
    y = y - 10
    local half = SEPARATOR_WIDTH / 2 - 8
    local left = content:CreateTexture(nil, "ARTWORK")
    left:SetSize(half, 1)
    left:SetPoint("TOPLEFT", content, "TOPLEFT", 16, y)
    Fade(left, 0, 0.8)
    local right = content:CreateTexture(nil, "ARTWORK")
    right:SetSize(half, 1)
    right:SetPoint("TOPLEFT", content, "TOPLEFT", 16 + SEPARATOR_WIDTH - half, y)
    Fade(right, 0.8, 0)
    local diamond = content:CreateTexture(nil, "ARTWORK")
    diamond:SetSize(6, 6)
    diamond:SetPoint("CENTER", content, "TOPLEFT", 16 + SEPARATOR_WIDTH / 2, y)
    diamond:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
    Method(diamond, "SetRotation", math.pi / 4)
    return y - 14
  end
  content = pages.root.content
  local headerY = Separator(-36)
  local intro = Label(L("intro"), 16, headerY)
  Method(intro, "SetJustifyH", "LEFT")
  intro:SetWidth(SEPARATOR_WIDTH)
  local introHeight = Method(intro, "GetStringHeight")
  headerY = headerY - math.max(14, type(introHeight) == "number" and introHeight or 14)
  local settingsY = Separator(headerY) -- the category page's settings start here

  local function Checkbox(text, y, onClick, x)
    x = x or 16
    local cb = CreateFrame("CheckButton", nil, content, "UICheckButtonTemplate")
    cb:SetPoint("TOPLEFT", content, "TOPLEFT", x, y)
    Label(text, x + 32, y - 6)
    cb:SetScript("OnClick", function(self)
      if refreshing then
        return
      end
      SafeCall("options checkbox", function()
        onClick(self:GetChecked() and true or false)
      end)
    end)
    return cb
  end

  -- Swatch adds a colour swatch at y that opens the colour picker on get()'s colour (live
  -- apply through set, Cancel restores the previous colour) and returns its fill texture.
  -- ColorOf returns the getter of a colour setting; Swatch a button showing it, which opens the colour
  -- picker.
  local function ColorOf(key)
    return function()
      return Color(key)
    end
  end
  local function Swatch(y, key, x)
    local get = ColorOf(key)
    local function set(r, g, b)
      return SetColor(key, r, g, b)
    end
    local swatch = CreateFrame("Button", nil, content)
    swatch:SetSize(24, 24)
    swatch:SetPoint("TOPLEFT", content, "TOPLEFT", x or 160, y)
    local border = swatch:CreateTexture(nil, "BACKGROUND")
    border:SetAllPoints(swatch)
    border:SetColorTexture(1, 1, 1, 1)
    local fill = swatch:CreateTexture(nil, "ARTWORK")
    fill:SetPoint("TOPLEFT", swatch, "TOPLEFT", 2, -2)
    fill:SetPoint("BOTTOMRIGHT", swatch, "BOTTOMRIGHT", -2, 2)
    swatch:SetScript("OnClick", function()
      SafeCall("options colour picker", function()
        if type(ColorPickerFrame) ~= "table" or type(ColorPickerFrame.SetupColorPickerAndShow) ~= "function" then
          Print("the colour picker is not available: use /gfsnameplates " .. key .. " #RRGGBB")
          return
        end
        local pr, pg, pb = get()
        ColorPickerFrame:SetupColorPickerAndShow({
          r = pr,
          g = pg,
          b = pb,
          hasOpacity = false,
          swatchFunc = function()
            SafeCall("options colour apply", function()
              local r, g, b = ColorPickerFrame:GetColorRGB()
              set(r, g, b)
            end)
          end,
          cancelFunc = function()
            SafeCall("options colour cancel", set, pr, pg, pb)
          end,
        })
      end)
    end)
    return fill
  end

  -- Group draws a thin titled frame (x 8..592) from y (its top edge) down `height` px, under
  -- the widgets of one option group, and puts the group's title just inside its top edge. It
  -- is created before the group's controls so they sit on top. A client without
  -- BackdropTemplate / SetBackdrop gets four 1 px texture lines instead; nothing here errors.
  local BORDER = { 0.5, 0.5, 0.5, 0.8 }
  local function Group(title, y, height)
    local ok, box = pcall(CreateFrame, "Frame", nil, content, "BackdropTemplate")
    if not ok or type(box) ~= "table" then
      ok, box = pcall(CreateFrame, "Frame", nil, content)
    end
    if ok and type(box) == "table" then
      box:SetSize(584, height)
      box:SetPoint("TOPLEFT", content, "TOPLEFT", 8, y)
      local done = false
      if type(box.SetBackdrop) == "function" and type(box.SetBackdropBorderColor) == "function" then
        done = pcall(function()
          box:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
          box:SetBackdropBorderColor(BORDER[1], BORDER[2], BORDER[3], BORDER[4])
        end)
      end
      if not done and type(box.CreateTexture) == "function" then
        local function Line(p1, p2, w, h)
          local t = box:CreateTexture(nil, "BORDER")
          t:SetColorTexture(BORDER[1], BORDER[2], BORDER[3], BORDER[4])
          t:SetPoint(p1, box, p1, 0, 0)
          t:SetPoint(p2, box, p2, 0, 0)
          if w then
            t:SetWidth(w)
          end
          if h then
            t:SetHeight(h)
          end
        end
        Line("TOPLEFT", "TOPRIGHT", nil, 1)
        Line("BOTTOMLEFT", "BOTTOMRIGHT", nil, 1)
        Line("TOPLEFT", "BOTTOMLEFT", 1, nil)
        Line("TOPRIGHT", "BOTTOMRIGHT", 1, nil)
      end
    end
    return Label(title, 16, y - 8, "GameFontNormal")
  end

  -- Layout, in the order the controls are created: each page top to bottom, so a control is found
  -- by its page, group and label (the specs do), never by its creation order.
  --   The category page, under its header: Enabled, the name font, the game's settings
  --   (GameBits), the Overlap group (nameplate stacking), Reset.
  --   Friendly players: Chevrons, Group members, Friends (friends list, outside the group), Guildmates (in
  --   your guild, outside the group), Friendlies (friendly players outside the group, the only group
  --   without a chevron), Reset.
  --   Friendly NPCs: the NPCs' group, Reset.
  --   Attackable units: the enemies' name, Quest hostiles (enemies tied to a quest), Party quest
  --   hostiles, the focus's target, Reset.

  -- Sliders: the value label follows the drag, the setting is applied on release (or at once
  -- when changed without dragging, e.g. the mouse wheel), so a drag does not spam RefreshAll.
  -- Size sliders: Core factors, 0.05 steps, SetFactor.
  -- The chevron previews (filled below, { thicknessKind, sizeKind, update }): a slider of the outline
  -- thickness or of the chevron size of a preview redraws it while it is dragged, before the value
  -- is saved.
  local previews = {}
  -- The narrow sliders (outline thickness, the players' chevron size) sit left of the chevron preview.
  local OUTLINE_GEOMETRY = { 16, 90, 140, 240 }
  local function Slider(text, y, kind, geometry)
    local min, max, step = Core.MinFactor(kind), Core.MaxFactor(kind), 0.05
    local fmt, default, set = "%.2f", Core.DefaultFactor(kind), SetFactor
    local function snap(v)
      return Core.SnapFactor(v, kind)
    end
    -- geometry (the outline thickness sliders, beside the colour swatch): label, slider and value x, width.
    geometry = geometry or { 16, 160, 220, 392 }
    Label(text, geometry[1], y)
    local s = CreateFrame("Slider", nil, content, "OptionsSliderTemplate")
    s:SetPoint("TOPLEFT", content, "TOPLEFT", geometry[2], y - 4)
    s:SetWidth(geometry[3])
    s:SetMinMaxValues(min, max)
    s:SetValueStep(step)
    if type(s.SetObeyStepOnDrag) == "function" then
      s:SetObeyStepOnDrag(true)
    end
    local valueText = Label("", geometry[4], y)
    local dragging = false
    local function Show(v)
      if kind == "capitalalpha" then
        valueText:SetText(string.format("%d %%", math.floor((snap(v) or default) * 100 + 0.5)))
      else
        valueText:SetText(string.format(fmt, snap(v) or default))
      end
      for _, preview in ipairs(previews) do
        if preview.thicknessKind == kind or preview.sizeKind == kind then
          preview.update(kind, snap(v))
        end
      end
    end
    s:SetScript("OnValueChanged", function(_, v)
      if refreshing then
        return
      end
      SafeCall("options slider", function()
        Show(v)
        if not dragging then
          set(kind, v)
        end
      end)
    end)
    s:SetScript("OnMouseDown", function()
      dragging = true
    end)
    s:SetScript("OnMouseUp", function()
      dragging = false
      SafeCall("options slider release", function()
        set(kind, s:GetValue())
      end)
    end)
    return s, Show
  end

  -- Every slider of the panel, { setting key, slider, value label updater }: RefreshPanel reads the
  -- saved values into them.
  local sliders = {}

  -- ResetButton adds, at y on the current page, a Reset button that resets that page only.
  local function ResetButton(y, key)
    local button = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
    button:SetSize(160, 24)
    button:SetPoint("TOPLEFT", content, "TOPLEFT", 16, y)
    button:SetText(L("reset"))
    button:SetScript("OnClick", function()
      SafeCall("options reset", ResetPage, key)
    end)
    return button
  end

  -- Live chevron previews beside the colour swatches: the same texture, tinted with the chosen colour,
  -- with the black outline of the section's thickness (none at 0). Textures of the content frame (no
  -- frames of their own), updated by RefreshPanel, and by the thickness slider while it is dragged.

  local PREVIEW_X, PREVIEW_SIZE = 290, 72 -- the grey rounded square: left edge, side
  -- Preview draws a chevron (single: one "V", else the double chevron) in a grey rounded square to
  -- the right of the section's colour and outline rows (the colour swatch is at swatchY), at the size
  -- of the plates' chevron (sizeKind: 1 to 5 points per chevron unit) with its outline (thicknessKind).
  -- It adds { thicknessKind, sizeKind, update } to previews; update(kind, value) redraws it, with the
  -- value being dragged for that kind, else the saved ones, and colours it with get().
  -- With questIcons, the preview shows the quest hostiles' kill and loot icons side by side
  -- (QuestMarks) in place of the chevron, scaled down if needed to fit the square; the chevron
  -- when their textures cannot be loaded.
  local function Preview(swatchY, single, get, thicknessKind, sizeKind, questIcons)
    local items = {}
    local squareTop = swatchY + 6
    -- A grey rounded square, so that the colour and the black outline both stand out (a plain
    -- square when the client cannot load the texture).
    -- The page this preview is on: `content` moves on to other pages before Update runs.
    local page = content
    local backdrop = page:CreateTexture(nil, "BACKGROUND")
    local ok, loaded = pcall(backdrop.SetTexture, backdrop, BACKDROP_TEXTURE)
    if ok and loaded ~= false then
      backdrop:SetVertexColor(0.62, 0.62, 0.62, 1)
    else
      backdrop:SetColorTexture(0.62, 0.62, 0.62, 1)
    end
    backdrop:SetSize(PREVIEW_SIZE, PREVIEW_SIZE)
    backdrop:SetPoint("TOPLEFT", page, "TOPLEFT", PREVIEW_X, squareTop)
    local quest = questIcons and { kill = QuestMarks.AddIcon(page, "kill"), loot = QuestMarks.AddIcon(page, "loot") }
    if quest and quest.kill and quest.loot then
      local function UpdateIcons(kind, value)
        local color = { get() }
        local thickness = kind == thicknessKind and value or Factor(thicknessKind)
        local f = kind == sizeKind and value or Factor(sizeKind)
        -- Both icons and the outline inside the square, with a 4-unit margin.
        local fit = (PREVIEW_SIZE - 8) / (2 * QuestMarks.ICON_W + QuestMarks.SPACING + 2 * OUTLINE_UNIT * 5)
        f = math.min(f, fit, (PREVIEW_SIZE - 8) / QuestMarks.ICON_H)
        local w = (2 * QuestMarks.ICON_W + QuestMarks.SPACING) * f
        local h = QuestMarks.ICON_H * f
        QuestMarks.Place(quest, { kill = color, loot = color }, f, thickness, page, "TOPLEFT",
          PREVIEW_X + (PREVIEW_SIZE - w) / 2, squareTop - (PREVIEW_SIZE - h) / 2 - h)
      end
      previews[#previews + 1] = { thicknessKind = thicknessKind, sizeKind = sizeKind, update = UpdateIcons }
      return
    end
    local function Add(step, alpha)
      local v = page:CreateTexture(nil, "OVERLAY")
      local vok, vloaded = pcall(v.SetTexture, v, CHEVRON_TEXTURE)
      if not vok or vloaded == false then
        Method(v, "Hide")
        return
      end
      v:SetAlpha(alpha)
      local outlines = {}
      for _, dir in ipairs(OUTLINE_DIRS) do
        local outline = page:CreateTexture(nil, "ARTWORK")
        outline:SetTexture(CHEVRON_TEXTURE)
        outline:SetVertexColor(0, 0, 0, 1)
        outline:SetAlpha(alpha)
        outline.dx, outline.dy, outline.owner = dir[1], dir[2], v
        outlines[#outlines + 1] = outline
      end
      items[#items + 1] = { v = v, outlines = outlines, step = step }
    end
    Add(0, 1)
    if not single then
      Add(STEP, LOWER_ALPHA)
    end
    local function Update(kind, value)
      local r, g, b = get()
      local thickness = kind == thicknessKind and value or Factor(thicknessKind)
      local f = kind == sizeKind and value or Factor(sizeKind)
      local top = squareTop - (PREVIEW_SIZE - (single and SINGLE_HEIGHT or CHEVRON_HEIGHT) * f) / 2
      local left = PREVIEW_X + (PREVIEW_SIZE - V_WIDTH * f) / 2
      local offset = OUTLINE_UNIT * thickness * f
      for _, item in ipairs(items) do
        item.v:SetVertexColor(r, g, b, 1)
        item.v:SetSize(V_WIDTH * f, V_HEIGHT * f)
        item.v:ClearAllPoints()
        item.v:SetPoint("TOPLEFT", page, "TOPLEFT", left, top - item.step * f)
        for _, outline in ipairs(item.outlines) do
          outline:SetSize(V_WIDTH * f, V_HEIGHT * f)
          outline:ClearAllPoints()
          outline:SetPoint("CENTER", item.v, "CENTER", outline.dx * offset, outline.dy * offset)
          if thickness > 0 then
            outline:Show()
          else
            outline:Hide()
          end
        end
      end
    end
    previews[#previews + 1] = { thicknessKind = thicknessKind, sizeKind = sizeKind, update = Update }
  end

  -- The category page's settings, below its header: Enabled, the name font beside it, the nameplate
  -- the game settings, the Overlap group, then Reset.
  content = pages.root.content
  local enabledBox = Checkbox(L("enabled"), settingsY, function(v) SetFlag("enabled", v) end)

  -- Name font: a drop-down listing Core.FONTS, beside the name colour of the group members.
  -- Without the client's UIDropDownMenu API it falls back to a button that cycles through them.
  Label(L("name_font"), 260, settingsY - 6)
  local function CurrentFont()
    return Core.FindFont(type(db) == "table" and db.font) or Core.FONTS[1]
  end
  local ShowFont
  local dropOk = pcall(function()
    if type(UIDropDownMenu_Initialize) ~= "function" or type(UIDropDownMenu_AddButton) ~= "function"
      or type(UIDropDownMenu_SetText) ~= "function" then
      error("no drop-down API")
    end
    local drop = CreateFrame("Frame", nil, content, "UIDropDownMenuTemplate")
    drop:SetPoint("TOPLEFT", content, "TOPLEFT", 340, settingsY)
    if type(UIDropDownMenu_SetWidth) == "function" then
      UIDropDownMenu_SetWidth(drop, 160)
    end
    UIDropDownMenu_Initialize(drop, function()
      local current = CurrentFont()
      for _, f in ipairs(Core.FONTS) do
        local info = type(UIDropDownMenu_CreateInfo) == "function" and UIDropDownMenu_CreateInfo() or {}
        info.text = f.label
        info.checked = f == current
        info.func = function()
          SafeCall("options font", function()
            SetNameFont(f.key)
            ShowFont()
          end)
        end
        UIDropDownMenu_AddButton(info)
      end
    end)
    ShowFont = function()
      UIDropDownMenu_SetText(drop, CurrentFont().label)
    end
  end)
  if not dropOk then
    local fontButton = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
    fontButton:SetSize(200, 24)
    fontButton:SetPoint("TOPLEFT", content, "TOPLEFT", 360, settingsY)
    ShowFont = function()
      fontButton:SetText(CurrentFont().label)
    end
    fontButton:SetScript("OnClick", function()
      SafeCall("options font", function()
        SetNameFont(Core.NextFont(type(db) == "table" and db.font))
        ShowFont()
      end)
    end)
  end

  -- The game's other nameplate settings, under Enabled.
  local gameBoxes = {}
  for i, setting in ipairs(GameBits.list) do
    local key = setting.key
    gameBoxes[key] = Checkbox(L(key), settingsY - 10 - 30 * i, function(v)
      local ok, why = GameBits.Set(key, v)
      if not ok then
        Print(key .. " not changed: " .. GameBits.Refused(key, why))
        if RefreshPanel then
          RefreshPanel()
        end
      end
    end)
  end

  -- Overlap, after the other settings: the game's nameplate stacking setting, friendly units then
  -- enemies, one per line.
  Group(L("overlap"), settingsY - 144, 100)
  local stackingBoxes = {}
  for i, kind in ipairs({ "friendly", "enemy" }) do
    stackingBoxes[kind] = Checkbox(L("stacking_" .. kind), settingsY - 144 - 30 * i, function(v)
      local ok, why = Stacking.Set(v, kind)
      if not ok then
        Print("nameplate stacking not changed: " .. Stacking.Refused(why))
        if RefreshPanel then
          RefreshPanel()
        end
      end
    end)
  end

  ResetButton(settingsY - 256, "main")

  -- Friendly players: the chevron first (one size and outline for group members, friends and
  -- guildmates; the preview stays yellow), then each group's own settings.
  content = pages.players.content
  Group(L("chevrons"), -48, 132)
  local function PreviewColour()
    return 1, 1, 0
  end
  Preview(-92, false, PreviewColour, "memberoutlinesize", "chevsize")
  sliders[#sliders + 1] = { "chevsize", Slider(L("size"), -96, "chevsize", OUTLINE_GEOMETRY) }
  sliders[#sliders + 1] = { "memberoutlinesize", Slider(L("outline_size"), -136, "memberoutlinesize", OUTLINE_GEOMETRY) }

  -- Each group's first line: its chevron on or off, then its colour (the chevron's and the
  -- name's). The label is left of the box.
  local function ChevronRow(y, flag, colour)
    Label(L("chevron_label"), 16, y - 6)
    local box = CreateFrame("CheckButton", nil, content, "UICheckButtonTemplate")
    box:SetPoint("TOPLEFT", content, "TOPLEFT", 116, y)
    box:SetScript("OnClick", function(self)
      if not refreshing then
        SafeCall("options checkbox", SetFlag, flag, self:GetChecked() and true or false)
      end
    end)
    Label(L("colour_label"), 260, y - 6)
    return box, Swatch(y, colour, 360)
  end

  -- Group members.
  Group(L("group_members"), -190, 140)
  local memberChevronBox, fill = ChevronRow(-218, "memberchevron", "color")
  sliders[#sliders + 1] = { "textsize", Slider(L("text_size"), -260, "textsize") }
  sliders[#sliders + 1] = { "barsize", Slider(L("bar_size"), -300, "barsize") }

  -- Friends (on your friends list, outside your group).
  Group(L("friends"), -340, 178)
  local friendChevronBox, friendFill = ChevronRow(-368, "friendchevron", "friendcolor")
  sliders[#sliders + 1] = { "friendsize", Slider(L("text_size"), -410, "friendsize") }
  sliders[#sliders + 1] = { "friendbarsize", Slider(L("bar_size"), -450, "friendbarsize") }
  local bnetBox = Checkbox(L("bnet_friends"), -478, function(v) SetFlag("bnetfriends", v) end)

  -- Guildmates (in your guild, outside your group, not on your friends list).
  Group(L("guildmates"), -528, 140)
  local guildChevronBox, guildFill = ChevronRow(-556, "guildchevron", "guildcolor")
  sliders[#sliders + 1] = { "guildsize", Slider(L("text_size"), -598, "guildsize") }
  sliders[#sliders + 1] = { "guildbarsize", Slider(L("bar_size"), -638, "guildbarsize") }

  -- Friendlies (friendly players outside your group): compact plates, class colour and level on
  -- the first row, then their text size and health bar size.
  Group(L("friendlies"), -678, 252)
  local compactBox = Checkbox(L("compact"), -710, function(v) SetFlag("compact", v) end)
  local classBox = Checkbox(L("class_colour"), -710, function(v) SetFlag("classcolor", v) end, 260)
  local levelBox = Checkbox(L("show_level"), -710, function(v) SetFlag("showlevel", v) end, 440)
  sliders[#sliders + 1] = { "othersize", Slider(L("text_size"), -752, "othersize") }
  sliders[#sliders + 1] = { "otherbarsize", Slider(L("bar_size"), -792, "otherbarsize") }
  -- Their plates in major cities: one choice or none, with the discreet plates' opacity on its line.
  local capitalBoxes = {}
  for i, key in ipairs({ "capitallight", "capitalhidden" }) do
    capitalBoxes[key] = Checkbox(L(key), -812 - 40 * i, function(v) SetFlag(key, v) end)
  end
  sliders[#sliders + 1] = {
    "capitalalpha", Slider(L("opacity"), -858, "capitalalpha", { 350, 420, 110, 540 }),
  }
  ResetButton(-946, "players")

  -- NPCs. First, with no frame (the page's title says enough): the game's friendly NPC nameplates
  -- setting and the interaction soft target (gamepad) on the first row, then name only and the name's
  -- text size. Role icons: on or off, their size and opacity.
  content = pages.npcs.content
  local NPC_Y = -24

  local npcPlatesBox = Checkbox(L("npc_plates"), NPC_Y - 32, function(v)
    local ok, why = SetNpcPlates(v)
    if not ok then
      Print("friendly NPC nameplates not changed: " .. (NPC_PLATES_REFUSED[why] or tostring(why)))
      if RefreshPanel then
        RefreshPanel()
      end
    end
  end)
  local softInteractBox = Checkbox(L("soft_interact"), NPC_Y - 32, function(v)
    local ok, why = SoftInteract.Set(v)
    if not ok then
      Print("interaction soft target not changed: " .. SoftInteract.Refused(why))
      if RefreshPanel then
        RefreshPanel()
      end
    end
  end, 260)
  local serviceCompactBox = Checkbox(L("compact"), NPC_Y - 72, function(v) SetFlag("npccompact", v) end)
  sliders[#sliders + 1] = { "npcsize", Slider(L("text_size"), NPC_Y - 114, "npcsize") }

  Group(L("role_icons"), -178, 154)
  local servicesBox = Checkbox(L("show_icons"), -210, function(v) SetFlag("npcicons", v) end)
  sliders[#sliders + 1] = { "npciconsize", Slider(L("icon_size"), -252, "npciconsize") }
  sliders[#sliders + 1] = { "npciconalpha", Slider(L("icon_alpha"), -292, "npciconalpha") }
  ResetButton(-348, "npcs")

  -- Attackable units. First the enemies (quest hostiles aside): their name's text size and
  -- their plates' size in dungeons.
  content = pages.units.content
  Group(L("enemies"), -48, 120)
  sliders[#sliders + 1] = { "enemysize", Slider(L("text_size"), -88, "enemysize") }
  sliders[#sliders + 1] = { "dungeonscale", Slider(L("dungeon_size"), -128, "dungeonscale") }
  -- Quest mobs. Hostiles (enemies tied to one of your quests): name colour (name and chevron), the
  -- outline, then the icon size (the kill / loot icons take the chevron's size) and text size
  -- sliders.
  Group(L("hostiles"), -178, 192)
  Label(L("name_colour"), 16, -218)
  local hostileFill = Swatch(-212, "hostilecolor")
  Preview(-212, true, ColorOf("hostilecolor"), "hostileoutlinesize", "hostilechevsize", true)
  sliders[#sliders + 1] = {
    "hostileoutlinesize", Slider(L("outline_size"), -258, "hostileoutlinesize", OUTLINE_GEOMETRY),
  }
  sliders[#sliders + 1] = { "hostilechevsize", Slider(L("icon_size"), -298, "hostilechevsize") }
  sliders[#sliders + 1] = { "hostilesize", Slider(L("text_size"), -338, "hostilesize") }

  -- Party quest hostiles (enemies tied to a party member's quest): the same controls, in their own
  -- group right below the hostiles'.
  Group(L("party_hostiles"), -380, 192)
  Label(L("name_colour"), 16, -420)
  local partyQuestFill = Swatch(-414, "partyquestcolor")
  Preview(-414, true, ColorOf("partyquestcolor"), "partyquestoutlinesize", "partyquestchevsize", true)
  sliders[#sliders + 1] = {
    "partyquestoutlinesize", Slider(L("outline_size"), -460, "partyquestoutlinesize", OUTLINE_GEOMETRY),
  }
  sliders[#sliders + 1] = { "partyquestchevsize", Slider(L("icon_size"), -500, "partyquestchevsize") }
  sliders[#sliders + 1] = { "partyquestsize", Slider(L("text_size"), -540, "partyquestsize") }

  -- The marker of the focus's target.
  Group(L("focus_title"), -582, 188)
  local focusBox = Checkbox(L("focus"), -610, function(v) SetFlag("focus", v) end)
  Label(L("name_colour"), 16, -652)
  local focusFill = Swatch(-646, "focuscolor")
  Preview(-646, true, ColorOf("focuscolor"), "focusoutlinesize", "focuschevsize")
  sliders[#sliders + 1] = {
    "focusoutlinesize", Slider(L("outline_size"), -692, "focusoutlinesize", OUTLINE_GEOMETRY),
  }
  sliders[#sliders + 1] = { "focuschevsize", Slider(L("chevron_size"), -732, "focuschevsize") }
  -- Enemy totems: our icon, the game's setting that gives them a plate, and the icon's size.
  Group(L("totems_title"), -782, 150)
  local totemBox = Checkbox(L("totemicons"), -810, function(v) SetFlag("totemicons", v) end)
  local minionsBox = Checkbox(L("enemyminions"), -840, function(v)
    local ok, why = EnemyMinions.Set(v)
    if not ok then
      Print("enemy minion nameplates not changed: " .. EnemyMinions.Refused(why))
      if RefreshPanel then
        RefreshPanel()
      end
    end
  end)
  sliders[#sliders + 1] = { "totemiconsize", Slider(L("icon_size"), -882, "totemiconsize") }
  ResetButton(-944, "units")

  -- Pets: the game's two pet nameplate settings, friendly then enemy, one per line, unframed (the
  -- page's title says enough).
  content = pages.pets.content
  local petBoxes = {}
  for i, kind in ipairs({ "friendly", "enemy" }) do
    petBoxes[kind] = Checkbox(L("pets_" .. kind), -26 - 30 * i, function(v)
      local ok, why = Pets.Set(v, kind)
      if not ok then
        Print("pet nameplates not changed: " .. Pets.Refused(why, kind))
        if RefreshPanel then
          RefreshPanel()
        end
      end
    end)
  end
  ResetButton(-136, "pets")

  -- Reads the saved settings into the controls.
  RefreshPanel = function()
    refreshing = true
    local ok, err = pcall(function()
      ShowFont()
      enabledBox:SetChecked(Enabled())
      for key, box in pairs(capitalBoxes) do
        box:SetChecked(Flag(key))
      end
      compactBox:SetChecked(type(db) == "table" and db.compact == true)
      fill:SetColorTexture(Color("color"))
      friendFill:SetColorTexture(Color("friendcolor"))
      memberChevronBox:SetChecked(Flag("memberchevron"))
      friendChevronBox:SetChecked(Flag("friendchevron"))
      bnetBox:SetChecked(Flag("bnetfriends"))
      guildFill:SetColorTexture(Color("guildcolor"))
      guildChevronBox:SetChecked(Flag("guildchevron"))
      hostileFill:SetColorTexture(Color("hostilecolor"))
      focusBox:SetChecked(Flag("focus"))
      totemBox:SetChecked(Flag("totemicons"))
      minionsBox:SetChecked(EnemyMinions.Get() == true)
      focusFill:SetColorTexture(Color("focuscolor"))
      partyQuestFill:SetColorTexture(Color("partyquestcolor"))
      for _, preview in ipairs(previews) do
        preview.update()
      end
      classBox:SetChecked(Flag("classcolor"))
      levelBox:SetChecked(Flag("showlevel"))
      servicesBox:SetChecked(Flag("npcicons"))
      serviceCompactBox:SetChecked(Flag("npccompact"))
      npcPlatesBox:SetChecked(NpcPlates() == true)
      softInteractBox:SetChecked(SoftInteract.Get() == true)
      for kind, box in pairs(stackingBoxes) do
        box:SetChecked(Stacking.Get(kind) == true)
      end
      for kind, box in pairs(petBoxes) do
        box:SetChecked(Pets.Get(kind) == true)
      end
      for key, box in pairs(gameBoxes) do
        box:SetChecked(GameBits.Get(key) == true)
      end
      for _, sl in ipairs(sliders) do
        local v = Factor(sl[1])
        sl[2]:SetValue(v)
        sl[3](v)
      end
    end)
    refreshing = false
    if not ok then
      error(err, 0)
    end
  end
  P.RefreshPanel = RefreshPanel

  -- The GFS Nameplates category and its sub-categories. A client without sub-categories gets one
  -- category per page instead ("GFS Nameplates - <page>").
  local cat = Settings.RegisterCanvasLayoutCategory(pages.root.panel, "GFS Nameplates")
  Settings.RegisterAddOnCategory(cat)
  category = cat
  for _, key in ipairs({ "players", "npcs", "units", "pets" }) do
    local page = pages[key]
    local sub = Settings.RegisterCanvasLayoutSubcategory
    if type(sub) ~= "function" or not pcall(sub, cat, page.panel, page.title) then
      Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutCategory(page.panel,
        "GFS Nameplates - " .. page.title))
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
