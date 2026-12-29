-- The game's list of tracked quests (ObjectiveTrackerFrame): a scroll bar when it is too long, its
-- text size and its opacity. The list stays the game's: it draws and updates it.
--
-- The game cuts the list at the height of its frame. Here the frame is made very tall, so that the
-- game lays out every quest, and its sections sit in a scroll frame as high as the list was meant to
-- be. Nothing of this may run the list's own code from the addon, nor write in its tables: the quest
-- item buttons of the list would then be blocked ("action blocked by an addon"). Only widget methods
-- are called, and the game redraws the list by itself at its next quest event.
local _, ns = ...
local Try = ns.Try

local List = {}
ns.List = List

local TALL = 4000    -- enough for the 25 quests the game can track
local OVERLAP = 4    -- the scrolled part starts this much above the first section, under the title bar
local MARGIN = 35    -- room left of the list for its quest markers (they stick out)
local BAR_W = 3
local STEP = 40      -- one notch of the mouse wheel
local FADE_CHECK = 0.1

local tracker, view, content, bar, thumb
local offset, range = 0, 0
local height          -- the height the game wants for the list

local function EditMode()
  local manager = _G.EditModeManagerFrame
  return manager and Try(manager.IsEditModeActive, manager) or false
end

---------------------------------------------------------------------------
-- Scrolling
---------------------------------------------------------------------------
-- From the top of the frame to the start of the scrolled part.
local function Top() return math.max(0, (tracker.topModulePadding or 38) - OVERLAP) end

local function ViewHeight() return math.max(1, (height or 0) - Top()) end

local function ContentHeight()
  local total, spacing = OVERLAP, tracker.moduleSpacing or 10
  for _, module in ipairs(tracker.modules or {}) do
    if module:IsShown() then total = total + module:GetHeight() + spacing end
  end
  return total
end

local function PlaceThumb()
  local track = ViewHeight()
  local size = math.max(24, track * track / (track + range))
  thumb:SetHeight(size)
  thumb:SetPoint("TOP", bar, "TOP", 0, -(track - size) * (range > 0 and offset / range or 0))
end

function List.ScrollTo(value)
  offset = math.max(0, math.min(range, value))
  view:SetVerticalScroll(Top() + offset)
  if range > 0 then PlaceThumb() end
end

-- After the game has laid out the list: does it fit?
function List.Refresh()
  if not view then return end
  view:SetPoint("TOPLEFT", tracker, "TOPLEFT", -MARGIN, -Top())
  view:SetSize(tracker:GetWidth() + 2 * MARGIN, ViewHeight())
  content:SetSize(tracker:GetWidth() + 2 * MARGIN, TALL)
  range = EditMode() and 0 or math.max(0, ContentHeight() - ViewHeight())
  if range < 1 then range = 0 end
  view:EnableMouseWheel(range > 0) -- the wheel zooms the camera as usual when there is nothing to scroll
  bar:SetShown(range > 0)
  -- the game's background goes down to the last section
  if range > 0 and tracker.NineSlice then tracker.NineSlice:SetPoint("BOTTOM", view, "BOTTOM", 0, -10) end
  List.ScrollTo(offset)
end

---------------------------------------------------------------------------
-- The frame's height: tall for the game's layout, its real one in Edit Mode, for the outline the
-- player drags. Its top must stay where it is, whatever point the frame is anchored by, and the
-- game must not push the tall frame up to keep it on the screen.
---------------------------------------------------------------------------
local moved -- { point, relativeTo, relativePoint, x, y, ourY }: the anchor changed for the tall frame

local function RestoreAnchor()
  if not moved then return end
  local point, to, toPoint, x, y = tracker:GetPoint(1)
  if point == moved[1] and math.abs(y - moved[6]) < 0.5 then tracker:SetPointBase(point, to, toPoint, x, moved[5]) end
  moved = nil
end

local function KeepTop()
  local point, to, toPoint, x, y = tracker:GetPoint(1)
  if not point or point:find("TOP") or not tracker.SetPointBase then return end
  local below = (TALL - height) * (point:find("BOTTOM") and 1 or 0.5)
  moved = { point, to, toPoint, x, y, y - below }
  tracker:SetPointBase(point, to, toPoint, x, y - below)
end

local function GoTall()
  if InCombatLockdown() and tracker:IsProtected() then return end
  RestoreAnchor()
  tracker:SetHeight(TALL)
  tracker:SetClampRectInsets(0, 0, 0, TALL - height)
  KeepTop()
end

local function GoReal()
  RestoreAnchor()
  tracker:SetClampRectInsets(0, 0, 0, 0)
  tracker:SetHeight(height)
end

-- The game has just set the height of the list (screen size, Edit Mode) or its place.
local function Placed()
  local now = tracker:GetHeight()
  if math.abs(now - TALL) > 1 then height = now end
  if not EditMode() then GoTall() end
  List.Refresh()
end

-- A section of the list goes in the scroll frame. The game anchors the first one to its parent.
local function Adopt(module)
  if module:GetParent() == content then return end
  module:SetParent(content)
  for i = 1, module:GetNumPoints() do
    local point, to, toPoint, x, y = module:GetPoint(i)
    if point == "TOP" and to == tracker then module:SetPoint(point, content, toPoint, x, y) end
  end
end

local function CreateBar()
  bar = CreateFrame("Frame", nil, tracker)
  bar:SetWidth(BAR_W)
  bar:SetPoint("TOPLEFT", view, "TOPRIGHT", -MARGIN + 2, 0)
  bar:SetPoint("BOTTOMLEFT", view, "BOTTOMRIGHT", -MARGIN + 2, 0)
  local track = bar:CreateTexture(nil, "BACKGROUND")
  track:SetAllPoints(bar)
  track:SetColorTexture(0, 0, 0, 0.35)
  thumb = CreateFrame("Button", nil, bar)
  thumb:SetWidth(BAR_W)
  thumb:SetHitRectInsets(-5, -5, 0, 0) -- easier to catch than three pixels
  local gold = thumb:CreateTexture(nil, "ARTWORK")
  gold:SetAllPoints(thumb)
  gold:SetColorTexture(0.85, 0.7, 0.4, 0.8)
  -- dragged: the list follows the mouse until the button is released
  local function Cursor()
    local _, y = GetCursorPosition()
    return y / thumb:GetEffectiveScale()
  end
  thumb:SetScript("OnMouseDown", function(self)
    local from, start = Cursor(), offset
    self:SetScript("OnUpdate", function()
      local room = ViewHeight() - thumb:GetHeight()
      if room > 0 then List.ScrollTo(start + (from - Cursor()) * range / room) end
    end)
  end)
  local function Drop(self) self:SetScript("OnUpdate", nil) end
  thumb:SetScript("OnMouseUp", Drop)
  thumb:SetScript("OnHide", Drop)
  bar:Hide()
end

local function SetUpScrolling()
  height = tracker:GetHeight()
  view = CreateFrame("ScrollFrame", nil, tracker)
  content = CreateFrame("Frame", nil, view)
  view:SetScrollChild(content)
  view:SetScript("OnMouseWheel", function(_, delta) List.ScrollTo(offset - delta * STEP) end)
  CreateBar()
  for _, module in ipairs(tracker.modules or {}) do Adopt(module) end
  -- the list redraws itself when its size changes; from here that would be the addon running it
  tracker:SetScript("OnSizeChanged", nil)
  hooksecurefunc(tracker, "UpdateHeight", Placed)
  if tracker.ApplySystemAnchor then hooksecurefunc(tracker, "ApplySystemAnchor", Placed) end
  hooksecurefunc(tracker, "UpdateHeaderPosition", List.Refresh) -- the last step of each redraw
  if EventRegistry then
    for _, event in ipairs({ "EditMode.Enter", "EditMode.Exit" }) do
      EventRegistry:RegisterCallback(event, function()
        if event == "EditMode.Enter" then GoReal() end
        C_Timer.After(0, Placed)
      end, List)
    end
  end
  Placed()
end

---------------------------------------------------------------------------
-- Text size: the list's two fonts, as the game's own Edit Mode setting does. ns.db.textDelta is added
-- to the size of that setting.
---------------------------------------------------------------------------
List.MIN_DELTA, List.MAX_DELTA = -4, 8
local HEADER_EXTRA = 2 -- titles are this much bigger
local SMALLEST, LARGEST = 8, 20
local gameFonts        -- what the game's own setting gives
local gameSize

local function KeepGameFonts()
  gameFonts = { ObjectiveTrackerLineFont:GetFontObject(), ObjectiveTrackerHeaderFont:GetFontObject() }
  local _, size = ObjectiveTrackerLineFont:GetFont()
  gameSize = math.floor((size or 12) + 0.5)
end

-- The game has this font from 12 to 22. Below, the same one made smaller, for every alphabet.
local ALPHABETS = { "roman", "korean", "simplifiedchinese", "traditionalchinese", "russian" }
local small = {} -- [size] = font
local function FontOf(size)
  local font = _G["ObjectiveTrackerFont" .. size] or small[size]
  local model = _G.ObjectiveTrackerFont12
  if font or not model then return font end
  local members = {}
  for _, alphabet in ipairs(ALPHABETS) do
    local file, points, flags = model:GetFontObjectForAlphabet(alphabet):GetFont()
    members[#members + 1] = { alphabet = alphabet, file = file, height = points * size / 12, flags = flags or "" }
  end
  small[size] = CreateFontFamily("GFS_QuestsListFont" .. size, members)
  return small[size]
end

function List.ApplyTextSize()
  if not gameFonts then return end
  local line, header = gameFonts[1], gameFonts[2]
  if ns.db.textDelta ~= 0 then
    local size = math.max(SMALLEST, math.min(LARGEST, gameSize + ns.db.textDelta))
    local newLine, newHeader = Try(FontOf, size), Try(FontOf, size + HEADER_EXTRA)
    if newLine and newHeader then line, header = newLine, newHeader end
  end
  if line then ObjectiveTrackerLineFont:SetFontObject(line) end
  if header then ObjectiveTrackerHeaderFont:SetFontObject(header) end
end

-- The player's change: the game must also lay out the list again, which it does when its quests
-- are sorted (as at each change of zone).
function List.SetTextDelta(delta)
  ns.db.textDelta = delta
  List.ApplyTextSize()
  Try(C_QuestLog.SortQuestWatches)
end

local function SetUpText()
  if not (ObjectiveTrackerLineFont and ObjectiveTrackerHeaderFont) then return end
  KeepGameFonts()
  if ObjectiveTrackerManager then
    hooksecurefunc(ObjectiveTrackerManager, "SetTextSize", function()
      KeepGameFonts()
      List.ApplyTextSize()
    end)
  end
  List.ApplyTextSize()
end

---------------------------------------------------------------------------
-- Opacity, at rest and under the mouse
---------------------------------------------------------------------------
local fader -- looks for the mouse, only while the two opacities differ

-- The part of the list that shows quests, not the empty room under them.
local function Hovered()
  return tracker.Header:IsMouseOver() or view:IsMouseOver(0, math.max(0, ViewHeight() - ContentHeight()))
end

local function SetAlpha(alpha)
  if fader.alpha == alpha then return end
  fader.alpha = alpha
  tracker.Header:SetAlpha(alpha)
  view:SetAlpha(alpha)
  bar:SetAlpha(alpha)
end

function List.ApplyOpacity()
  if not fader then return end
  local rest, hover = ns.db.alphaRest / 100, ns.db.alphaHover / 100
  if rest == hover then
    fader:SetScript("OnUpdate", nil)
    SetAlpha(rest)
    return
  end
  -- no event tells that the mouse is over a list made of many frames, so a look ten times a second
  local wait = 0
  SetAlpha(Hovered() and hover or rest)
  fader:SetScript("OnUpdate", function(_, elapsed)
    wait = wait - elapsed
    if wait > 0 then return end
    wait = FADE_CHECK
    SetAlpha((Hovered() or thumb:GetScript("OnUpdate")) and hover or rest)
  end)
end

---------------------------------------------------------------------------

-- Once the game has filled its list (after PLAYER_ENTERING_WORLD).
function List.SetUp()
  tracker = _G.ObjectiveTrackerFrame
  if view or not (tracker and tracker.Header and tracker.UpdateHeight) then return end
  SetUpScrolling()
  SetUpText()
  fader = CreateFrame("Frame", nil, tracker) -- a child: it sleeps while the list is hidden
  List.ApplyOpacity()
  ns.Button.Create(tracker)
end

function List.Describe()
  if not view then return "list: not found" end
  return ("list: height %d, shown %d, content %d, scroll %d of %d, sections %d"):format(tracker:GetHeight(),
    ViewHeight(), ContentHeight(), offset, range, #(tracker.modules or {}))
end
