-- The widgets of the options pages: plain ones, on our own canvas. Each shows its saved value at every
-- refresh by itself. Loaded before Options.lua, which lays the pages out.

local _, ns = ...
local Core = ns.Core
local P = ns.Plate

local BACKDROP_TEXTURE, CHEVRON_HEIGHT = P.BACKDROP_TEXTURE, P.CHEVRON_HEIGHT
local CHEVRON_TEXTURE, LOWER_ALPHA, OUTLINE_DIRS = P.CHEVRON_TEXTURE, P.LOWER_ALPHA, P.OUTLINE_DIRS
local OUTLINE_UNIT, SINGLE_HEIGHT, STEP, V_HEIGHT = P.OUTLINE_UNIT, P.SINGLE_HEIGHT, P.STEP, P.V_HEIGHT
local V_WIDTH, Color, Factor, Field, Flag, Method = P.V_WIDTH, P.Color, P.Factor, P.Field, P.Flag, P.Method
local Print, QuestMarks, ResetPage, SafeCall = P.Print, P.QuestMarks, P.ResetPage, P.SafeCall
local SetColor, SetFactor, SetFlag = P.SetColor, P.SetFactor, P.SetFlag

local W = {}
P.Widgets = W

local content -- the page the widgets are created on (W.On)
local refreshing = false -- true while the controls are set from the saved values
local refreshers = {} -- one per control: shows its saved value
-- The chevron previews, { thicknessKind, sizeKind, update }: a slider of the outline thickness or of
-- the chevron size of a preview redraws it while it is dragged, before the value is saved.
local previews = {}

-- Refresh sets every control from the saved values.
local function Refresh()
  refreshing = true
  local ok, err = pcall(function()
    for _, refresh in ipairs(refreshers) do
      refresh()
    end
  end)
  refreshing = false
  if not ok then
    error(err, 0)
  end
end
W.Refresh = Refresh

-- W.OnRefresh adds a function run at each refresh.
function W.OnRefresh(fn)
  refreshers[#refreshers + 1] = fn
end

-- W.On switches to a page of W.NewPage: the widgets created next go on it.
function W.On(page)
  content = page.content
  return content
end

-- W.NewPage returns a page { panel, content, title }: a scroll frame (scroll bar on the right, 28 px
-- margin, shown only when the page is taller than the panel) whose child frame holds the widgets.
-- Every page refreshes all the controls when it is shown.
function W.NewPage(title, height)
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
    SafeCall("options panel show", Refresh)
    SafeCall("options scroll bar", SyncBar)
  end)
  return { panel = panel, content = child, title = title }
end

function W.Label(text, x, y, template)
  local fs = content:CreateFontString(nil, "ARTWORK", template or "GameFontHighlight")
  fs:SetPoint("TOPLEFT", content, "TOPLEFT", x, y)
  fs:SetText(text)
  return fs
end

-- W.Separator draws the suite's separator (CHARTER.md §3): a thin gold line fading out at both ends,
-- with a small gold diamond in its middle. It returns the y below it.
W.WIDTH = 560
local GOLD = { 0.85, 0.7, 0.4 }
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
function W.Separator(y)
  y = y - 10
  local half = W.WIDTH / 2 - 8
  local left = content:CreateTexture(nil, "ARTWORK")
  left:SetSize(half, 1)
  left:SetPoint("TOPLEFT", content, "TOPLEFT", 16, y)
  Fade(left, 0, 0.8)
  local right = content:CreateTexture(nil, "ARTWORK")
  right:SetSize(half, 1)
  right:SetPoint("TOPLEFT", content, "TOPLEFT", 16 + W.WIDTH - half, y)
  Fade(right, 0.8, 0)
  local diamond = content:CreateTexture(nil, "ARTWORK")
  diamond:SetSize(6, 6)
  diamond:SetPoint("CENTER", content, "TOPLEFT", 16 + W.WIDTH / 2, y)
  diamond:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
  Method(diamond, "SetRotation", math.pi / 4)
  return y - 14
end
-- W.Box adds a check box at x, y, without a label: get() is what it shows, set(on) runs on a click.
function W.Box(x, y, get, set)
  local cb = CreateFrame("CheckButton", nil, content, "UICheckButtonTemplate")
  cb:SetPoint("TOPLEFT", content, "TOPLEFT", x, y)
  cb:SetScript("OnClick", function(self)
    if not refreshing then
      SafeCall("options checkbox", set, self:GetChecked() and true or false)
    end
  end)
  refreshers[#refreshers + 1] = function()
    cb:SetChecked(get())
  end
  return cb
end

-- W.Checkbox adds a check box with its label on the right.
function W.Checkbox(text, y, get, set, x)
  x = x or 16
  W.Label(text, x + 32, y - 6)
  return W.Box(x, y, get, set)
end

-- W.FlagBox: a check box of the addon's on/off setting key.
function W.FlagBox(text, y, key, x)
  return W.Checkbox(text, y, function()
    return Flag(key)
  end, function(on)
    SetFlag(key, on)
  end, x)
end

-- W.GameBox: a check box of one of the game's settings (GameSettings.lua): get(), set(on) and
-- refused(why). A refused change is said in the chat (what: the setting's name there) and undone.
function W.GameBox(text, y, what, get, set, refused, x)
  return W.Checkbox(text, y, function()
    return get() == true
  end, function(on)
    local ok, why = set(on)
    if not ok then
      Print(what .. " not changed: " .. refused(why))
      Refresh()
    end
  end, x)
end

-- W.Swatch adds, at y, a button showing the colour setting key. It opens the colour picker on it (live
-- apply, Cancel restores the previous colour).
function W.Swatch(y, key, x)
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
      local pr, pg, pb = Color(key)
      ColorPickerFrame:SetupColorPickerAndShow({
        r = pr,
        g = pg,
        b = pb,
        hasOpacity = false,
        swatchFunc = function()
          SafeCall("options colour apply", function()
            local r, g, b = ColorPickerFrame:GetColorRGB()
            SetColor(key, r, g, b)
          end)
        end,
        cancelFunc = function()
          SafeCall("options colour cancel", SetColor, key, pr, pg, pb)
        end,
      })
    end)
  end)
  refreshers[#refreshers + 1] = function()
    fill:SetColorTexture(Color(key))
  end
  return swatch
end

-- Group draws a thin titled frame (x 8..592) from y (its top edge) down `height` px, under
-- the widgets of one option group, and puts the group's title just inside its top edge. It
-- is created before the group's controls so they sit on top. A client without
-- BackdropTemplate / SetBackdrop gets four 1 px texture lines instead; nothing here errors.
local BORDER = { 0.5, 0.5, 0.5, 0.8 }
function W.Group(title, y, height)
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
  return W.Label(title, 16, y - 8, "GameFontNormal")
end

-- W.Slider adds a slider of the size setting kind (0.05 steps). The value label follows the drag, the
-- setting is applied on release (or at once when changed without dragging, e.g. the mouse wheel), so a
-- drag does not refresh every plate at each step. geometry: label, slider and value x, width.
function W.Slider(text, y, kind, geometry)
  local min, max, step = Core.MinFactor(kind), Core.MaxFactor(kind), 0.05
  local default = Core.DefaultFactor(kind)
  local function snap(v)
    return Core.SnapFactor(v, kind)
  end
  -- geometry (the outline thickness sliders, beside the colour swatch): label, slider and value x, width.
  geometry = geometry or { 16, 160, 220, 392 }
  W.Label(text, geometry[1], y)
  local s = CreateFrame("Slider", nil, content, "OptionsSliderTemplate")
  s:SetPoint("TOPLEFT", content, "TOPLEFT", geometry[2], y - 4)
  s:SetWidth(geometry[3])
  s:SetMinMaxValues(min, max)
  s:SetValueStep(step)
  if type(s.SetObeyStepOnDrag) == "function" then
    s:SetObeyStepOnDrag(true)
  end
  local valueText = W.Label("", geometry[4], y)
  local dragging = false
  local function Show(v)
    if kind == "capitalalpha" then
      valueText:SetText(string.format("%d %%", math.floor((snap(v) or default) * 100 + 0.5)))
    else
      valueText:SetText(string.format("%.2f", snap(v) or default))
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
        SetFactor(kind, v)
      end
    end)
  end)
  s:SetScript("OnMouseDown", function()
    dragging = true
  end)
  s:SetScript("OnMouseUp", function()
    dragging = false
    SafeCall("options slider release", function()
      SetFactor(kind, s:GetValue())
    end)
  end)
  refreshers[#refreshers + 1] = function()
    local v = Factor(kind)
    s:SetValue(v)
    Show(v)
  end
  return s
end

-- W.ResetButton adds, at y, a Reset button for the settings of one page (Core.PAGE_KEYS, or "pets").
function W.ResetButton(text, y, key)
  local button = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
  button:SetSize(160, 24)
  button:SetPoint("TOPLEFT", content, "TOPLEFT", 16, y)
  button:SetText(text)
  button:SetScript("OnClick", function()
    SafeCall("options reset", ResetPage, key)
  end)
  return button
end

local function AddPreview(thicknessKind, sizeKind, update)
  previews[#previews + 1] = { thicknessKind = thicknessKind, sizeKind = sizeKind, update = update }
  refreshers[#refreshers + 1] = function()
    update()
  end
end

local PREVIEW_X, PREVIEW_SIZE = 290, 72 -- the grey rounded square: left edge, side
-- Preview draws a chevron (single: one "V", else the double chevron) in a grey rounded square to
-- the right of the section's colour and outline rows (the colour swatch is at swatchY), at the size
-- of the plates' chevron (sizeKind: 1 to 5 points per chevron unit) with its outline (thicknessKind).
-- It adds { thicknessKind, sizeKind, update } to previews; update(kind, value) redraws it, with the
-- value being dragged for that kind, else the saved ones, and colours it with get().
-- With questIcons, the preview shows the quest hostiles' kill and loot icons side by side
-- (QuestMarks) in place of the chevron, scaled down if needed to fit the square; the chevron
-- when their textures cannot be loaded.
function W.Preview(swatchY, single, get, thicknessKind, sizeKind, questIcons)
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
    AddPreview(thicknessKind, sizeKind, UpdateIcons)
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
  AddPreview(thicknessKind, sizeKind, Update)
end
