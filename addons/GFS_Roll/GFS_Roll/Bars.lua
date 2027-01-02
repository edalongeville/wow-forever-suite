-- A bar under each roll frame (the game's frame itself is left as it is):
--  1. the roll appears:      "5 joueurs choisissent"
--  2. players choose:        <need> 2  <greed> 1  <pass> 1
--  3. the roll is decided:   "Garzak gagne 87 <need>" (or "tout le monde a passé")
--  4. it goes away with the roll frame (or RESULT_TIME seconds later if the frame stays up).
-- The bar leaves with the roll frame when the game hides it (you chose, or the roll ended): the
-- roll goes on in the list of recent rolls (Feed.lua).
-- A click on the bar shows, to its right, who chose what.
local _, ns = ...
local RC, L = ns.RC, ns.L

local ROW_H = 14
local PAD = 6
local LIST_W = 176
local MAX_ROWS = 25     -- detail list: past that, the rest is summed up as "+N"
local BAR_H = 20
local RESULT_TIME = 10  -- a decided roll whose frame stays up: the bar goes away after this
local bars = {}         -- [rollFrame] = bar, reused for each roll the frame shows
local hooked = {}       -- [rollFrame] = true

local function ChoiceText(r)
  local txt = ns.ChoiceIcon(r.state or "pending")
  if r.roll then txt = txt .. " |cffffffff" .. r.roll .. "|r" end
  return txt
end

local function GroupSize()
  local n = GetNumGroupMembers()
  return (type(n) == "number" and n > 0) and n or 1
end

-- The detail list: everyone, winner first, then by choice and roll.
local function GetRow(p, i)
  local row = p.rows[i]
  if not row then
    row = {}
    row.name = ns.NewLine(p)
    row.name:SetWidth(LIST_W - 2 * PAD - 52)
    row.choice = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.choice:SetJustifyH("RIGHT")
    p.rows[i] = row
  end
  return row
end

local function FillList(p, d)
  local entries = {}
  local pending = 0
  for _, r in ipairs(d and ns.SortedRolls(d) or {}) do
    if (r.state or "pending") == "pending" then
      pending = pending + 1
    else
      local mark = r.winner and (ns.WIN_ICON .. " ") or ""
      entries[#entries + 1] = { mark .. ns.Colored(r.name, r.class), ChoiceText(r), 1 }
    end
  end
  if pending > 0 then
    entries[#entries + 1] = { "|cff888888" .. L.PENDING .. " : " .. pending .. "|r", "", pending }
  elseif #entries == 0 then
    entries[1] = { "|cff888888" .. L.WAITING_CHOICES .. "|r", "", 0 }
  end
  if #entries > MAX_ROWS then
    local hidden = 0
    for k = #entries, MAX_ROWS, -1 do
      hidden = hidden + entries[k][3]
      entries[k] = nil
    end
    entries[MAX_ROWS] = { "|cff888888+" .. hidden .. "|r", "", hidden }
  end
  for k, e in ipairs(entries) do
    local row = GetRow(p, k)
    local y = -PAD - 1 - (k - 1) * ROW_H
    row.name:ClearAllPoints()
    row.name:SetPoint("TOPLEFT", p, "TOPLEFT", PAD + 2, y)
    row.choice:ClearAllPoints()
    row.choice:SetPoint("TOPRIGHT", p, "TOPRIGHT", -PAD - 2, y)
    row.name:SetText(e[1])
    row.choice:SetText(e[2])
    row.name:Show()
    row.choice:Show()
  end
  for k = #entries + 1, #p.rows do
    p.rows[k].name:Hide()
    p.rows[k].choice:Hide()
  end
  p:SetHeight(2 * PAD + 2 + #entries * ROW_H)
  p.shownEntries = #entries -- for the tests
end

-- What the bar says, by phase.
local function BarText(d)
  local counts, winner, chosen = {}, nil, false
  for _, r in ipairs(d and d.rolls or {}) do
    local s = r.state or "pending"
    counts[s] = (counts[s] or 0) + 1
    if s ~= "pending" then chosen = true end
    if r.winner then winner = r end
  end
  if d and d.winner then
    local name, class, roll, state = d.winner, nil, nil, nil
    if winner then class, roll, state = winner.class, winner.roll, winner.state end
    local text = roll and L.WINS:format(ns.Colored(name, class), roll) or L.WINS_NO_ROLL:format(ns.Colored(name, class))
    return ns.WIN_ICON .. " " .. text .. (state and ns.STATE_ICON[state] and (" " .. ns.STATE_ICON[state]) or "")
  end
  if d and d.allPassed then
    return "|cff9d9d9d" .. L.ALL_PASSED_BAR .. "|r"
  end
  if chosen then
    local parts = {}
    for _, s in ipairs({ "need", "transmog", "greed", "pass" }) do
      if s ~= "transmog" or counts[s] then
        parts[#parts + 1] = ns.ChoiceIcon(s) .. " " .. (counts[s] or 0)
      end
    end
    return table.concat(parts, "    ")
  end
  local n = counts.pending or GroupSize()
  return n == 1 and L.CHOOSING_ONE or L.CHOOSING:format(n)
end
ns.BarText = BarText -- for the tests

local function CreateBar()
  local b = CreateFrame("Button", nil, UIParent, ns.BACKDROP_TEMPLATE)
  b:SetHeight(BAR_H)
  ns.ApplyBackdrop(b)
  b:RegisterForClicks("LeftButtonUp")
  b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.text:SetPoint("LEFT", b, "LEFT", PAD, 0)
  b.text:SetPoint("RIGHT", b, "RIGHT", -PAD, 0)
  b.text:SetJustifyH("CENTER")
  if b.text.SetWordWrap then b.text:SetWordWrap(false) end

  -- above the action bars and the like: a roll window at the bottom of the screen sits on them
  b:SetFrameStrata("FULLSCREEN_DIALOG")
  b:SetFrameLevel(50)

  local list = CreateFrame("Frame", nil, b, ns.BACKDROP_TEMPLATE)
  list:SetWidth(LIST_W)
  list:SetPoint("BOTTOMLEFT", b, "BOTTOMRIGHT", 2, 0)
  list:SetFrameStrata("DIALOG")
  ns.ApplyBackdrop(list)
  list.rows = {}
  list:Hide()
  b.list = list

  b:SetScript("OnClick", function(self)
    self.listOpen = not self.listOpen
    ns.ApplyList(self)
  end)
  b:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(L.BAR_TOOLTIP)
    if self.rollFrame then ns.AddAdviceToTooltip(self.rollFrame) end
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  b:Hide()
  return b
end

-- The detail list beside a bar: open or closed as the bar's listOpen says.
function ns.ApplyList(bar)
  if bar.listOpen and bar:IsShown() then
    FillList(bar.list, bar.drop)
    bar.list:Show()
  else
    bar.list:Hide()
  end
end

local function HideBar(bar)
  bar:Hide()
  bar.list:Hide()
end

-- Hide the bar after delay seconds, unless it has moved on to another roll by then.
local function ScheduleHide(bar, delay)
  bar.hideToken = (bar.hideToken or 0) + 1
  local token, d = bar.hideToken, bar.drop
  C_Timer.After(delay, function()
    if bar.hideToken == token and bar.drop == d then HideBar(bar) end
  end)
end

-- Whether a drop is decided.
local function Finished(d)
  return d ~= nil and (d.winner ~= nil or d.allPassed == true)
end
ns.Finished = Finished

local function UpdateBar(bar)
  local d = bar.drop
  bar.text:SetText(BarText(d))
  bar:Show()
  ns.ApplyList(bar)
  if Finished(d) and not bar.finished then
    bar.finished = true
    ScheduleHide(bar, RESULT_TIME)
  end
end

local function Attach(bar, f)
  bar:ClearAllPoints()
  bar:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, -2)
  bar:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", 0, -2)
end

-- The bar leaves with the game's roll frame; the roll carries on in the list of recent rolls.
local function OnRollFrameHidden(f)
  local bar = bars[f]
  if bar and bar:IsShown() then HideBar(bar) end
  ns.FeedRefresh()
end

-- f shows the roll d (nil while no data has arrived for it).
function ns.UpdateRollFrame(f, d)
  if not hooked[f] then
    f:HookScript("OnHide", function() OnRollFrameHidden(f) end)
    hooked[f] = true
  end
  local bar = bars[f]
  if not GFS_RollDB.settings.attach then
    if bar then HideBar(bar) end
    return
  end
  if not bar then
    bar = CreateBar()
    bar.rollFrame = f
    bars[f] = bar
  end
  if bar.drop ~= d or not bar:IsShown() then
    -- a new roll in this frame: start over
    bar.drop, bar.finished = d, nil
    bar.hideToken = (bar.hideToken or 0) + 1
    bar.listOpen = GFS_RollDB.settings.listAlways
    bar.list:Hide()
  end
  if f:IsShown() then Attach(bar, f) end
  UpdateBar(bar)
end
ns.bars = bars -- for the tests

-- The "always show the list" setting changed: open or close every list.
function ns.ApplyListSetting(v)
  for _, bar in pairs(bars) do
    bar.listOpen = v
    ns.ApplyList(bar)
  end
end

function ns.HideAllBars()
  for _, bar in pairs(bars) do HideBar(bar) end
end

-- A roll changed: update the bars showing it, even when their roll frame is gone.
function ns.UpdateBarsFor(d)
  for _, bar in pairs(bars) do
    if bar.drop == d and bar:IsShown() then UpdateBar(bar) end
  end
end

-- The game's open roll windows. Forever keeps them in GroupLootContainer.rollFrames; older
-- clients have GroupLootFrame1..4. Both are checked.
local function RollWindows()
  local list, seen = {}, {}
  local function add(f)
    if type(f) == "table" and f.HookScript and not seen[f] then
      seen[f] = true
      list[#list + 1] = f
    end
  end
  for i = 1, (NUM_GROUP_LOOT_FRAMES or 4) do add(_G["GroupLootFrame" .. i]) end
  local holder = _G.GroupLootContainer
  if holder and type(holder.rollFrames) == "table" then
    for _, f in pairs(holder.rollFrames) do add(f) end
  end
  -- whatever else hangs off the container and carries a roll
  if holder and type(holder.GetChildren) == "function" then
    for _, f in ipairs({ pcall(holder.GetChildren, holder) }) do
      if type(f) == "table" and f.rollID then add(f) end
    end
  end
  return list
end

-- /gfsroll windows: what the addon sees of the game's roll windows (for bug reports)
function ns.DescribeWindows(print)
  local holder = _G.GroupLootContainer
  print(("GroupLootContainer: %s, rollFrames: %s, GroupLootContainer_Update: %s"):format(
    holder and "yes" or "NO", holder and type(holder.rollFrames) or "-", type(_G.GroupLootContainer_Update)))
  local list = RollWindows()
  print(("%d roll window(s) found"):format(#list))
  for i, f in ipairs(list) do
    print(("  #%d %s shown=%s rollID=%s bar=%s advice=%s"):format(i, tostring(f.GetName and f:GetName()),
      tostring(f:IsShown()), tostring(ns.RollID(f)), ns.bars[f] and "yes" or "no", ns.adviceTags[f] and "yes" or "no"))
  end
  for i, f in ipairs(list) do
    local bar = ns.bars[f]
    if bar then
      print(("  bar #%d: shown=%s strata=%s level=%s alpha=%s left=%s bottom=%s width=%s text=%s"):format(i,
        tostring(bar:IsShown()), tostring(bar:GetFrameStrata()), tostring(bar:GetFrameLevel()),
        tostring(bar:GetAlpha()), tostring(bar:GetLeft()), tostring(bar:GetBottom()), tostring(bar:GetWidth()),
        tostring(bar.text:GetText())))
    end
  end
  print(("active rolls known: %d, source: %s"):format(RC:ActiveCount(), tostring(GFS_RollDB.settings.source)))
end

local containerHooked = false
local showHooked = {}
function ns.RefreshRollFrames()
  ns.ApplyRollPosition()
  if not containerHooked and type(_G.GroupLootContainer_Update) == "function" then
    hooksecurefunc("GroupLootContainer_Update", ns.RefreshRollFramesSoon)
    containerHooked = true
  end
  for _, f in ipairs(RollWindows()) do
    if not showHooked[f] then
      f:HookScript("OnShow", ns.RefreshRollFramesSoon)
      showHooked[f] = true
    end
    local id = ns.RollID(f)
    if id and f:IsShown() then
      local d = RC:DropForRoll(id)
      ns.UpdateRollFrame(f, d)
      ns.ShowAdvice(f, ns.Try(GetLootRollItemLink, id) or (d and d.link))
    end
  end
end

-- The game's events about its windows come together: one refresh for all of them, at the next frame.
local refreshPending = false
function ns.RefreshRollFramesSoon()
  if refreshPending then return end
  refreshPending = true
  C_Timer.After(0, function()
    refreshPending = false
    ns.RefreshRollFrames()
  end)
end

-- A drop changed (Core.lua, Chat.lua, TestRolls.lua): everything that shows it follows.
function ns.OnDropChanged(d)
  ns.RefreshRollFrames()
  ns.UpdateBarsFor(d)
  if d.test then
    for _, f in ipairs(ns.testFrames) do
      if f.drop == d and f:IsShown() then ns.UpdateRollFrame(f, d) end
    end
  end
  ns.RenderHistory()
  ns.FeedOnDropChanged(d)
end

-- Is the roll d still in one of the roll windows on screen (the game's or a test one)?
function ns.DropOnScreen(d)
  for _, f in ipairs(ns.testFrames) do
    if f.drop == d and f:IsShown() then return true end
  end
  for _, f in ipairs(RollWindows()) do
    if f:IsShown() then
      local id = ns.RollID(f)
      if id and RC:DropForRoll(id) == d then return true end
    end
  end
  return false
end
