-- Test mode: fake roll windows that fill up over a few seconds.
local _, ns = ...
local RC, L = ns.RC, ns.L

local testFrames = {} -- pool of fake roll windows, each with .drop
ns.testFrames = testFrames

ns.MAX_TEST_ROLLS = 10

-- Gear of each quality and crafting materials, picked at random (PickTestItems).
-- { item ID, name until the game has the item, quality }
local TEST_ITEMS = {
  { 6948, L.ITEM_HEARTHSTONE, 1 },   -- common
  { 1121, L.ITEM_LYNX_FEET, 2 },     -- uncommon
  { 6504, L.ITEM_WINGBLADE, 3 },     -- rare
  { 18832, L.ITEM_BRUTALITY_BLADE, 4 }, -- epic
  { 2770, L.ITEM_COPPER_ORE, 1 },
  { 2589, L.ITEM_LINEN, 1 },
  { 4306, L.ITEM_SILK, 1 },
  { 4338, L.ITEM_MAGEWEAVE, 1 },
  { 765, L.ITEM_SILVERLEAF, 1 },
  { 2447, L.ITEM_PEACEBLOOM, 1 },
}
local QUALITY_RGB = { -- used when the client has no ITEM_QUALITY_COLORS
  [0] = { 0.62, 0.62, 0.62 }, [1] = { 1, 1, 1 }, [2] = { 0.12, 1, 0 },
  [3] = { 0, 0.44, 0.87 }, [4] = { 0.64, 0.21, 0.93 }, [5] = { 1, 0.5, 0 },
}
local function QualityColor(q)
  local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
  if c then return c.r, c.g, c.b end
  local t = QUALITY_RGB[q] or QUALITY_RGB[1]
  return t[1], t[2], t[3]
end

-- The items of a test run: picked at random from all of them, none twice until they have all
-- been used (a run of more than the pool starts over with a new shuffle).
local function PickTestItems(count)
  local picks, bag = {}, {}
  while #picks < count do
    if #bag == 0 then
      for k, item in ipairs(TEST_ITEMS) do bag[k] = item end
    end
    picks[#picks + 1] = table.remove(bag, math.random(#bag))
  end
  return picks
end

local TEST_DURATION = 15 -- seconds to choose, like a real roll's timer
local TEST_LINGER = 5    -- seconds a finished test roll stays on screen

-- The game's roll window on the Forever client: its size, how far apart it stacks them
-- (GroupLootContainer.reservedSize), and its art (the loot toast texture, the roll button atlases;
-- older files when an atlas is missing).
local WIN_W, WIN_H = 277, 67
local SLOT_H = 100
local TOAST = "Interface\\LootFrame\\LootToast"
local ROLL_BUTTONS = { -- choice, atlas, fallback file, label, x, y
  { "need", "lootroll-toast-icon-need", "Interface\\Buttons\\UI-GroupLoot-Dice", L.NEED, 202, -7 },
  { "greed", "lootroll-toast-icon-greed", "Interface\\Buttons\\UI-GroupLoot-Coin", L.GREED, 202, -34 },
  { "pass", "lootroll-toast-icon-pass", "Interface\\Buttons\\UI-GroupLoot-Pass", L.PASS, 240, -5 },
}

local function HasAtlas(name)
  return ns.Try(C_Texture and C_Texture.GetAtlasInfo, name) ~= nil
end

local function SetArt(tex, atlas, file)
  if atlas and HasAtlas(atlas) then tex:SetAtlas(atlas) else tex:SetTexture(file) end
end

-- Item link for a test roll. The global GetItemInfo errors on the Forever client, so C_Item is
-- tried first and every call is protected; a built link is the fallback.
local function TestItemLink(item)
  local link = select(2, ns.Try(C_Item and C_Item.GetItemInfo, item[1])) or select(2, ns.Try(GetItemInfo, item[1]))
  if link then return link end
  local r, g, b = QualityColor(item[3])
  local hex = ("ff%02x%02x%02x"):format(r * 255, g * 255, b * 255)
  return ("|c%s|Hitem:%d::::::::1:::::::|h[%s]|h|r"):format(hex, item[1], item[2])
end

local TestChoose -- defined below

local SLIDE_SPEED = 400 -- pixels per second
local restacking = false -- a new test run is hiding the old windows: nothing to slide

local function PlaceAt(f, y)
  f.y = y
  f:ClearAllPoints()
  f:SetPoint("CENTER", f.base, "BOTTOM", 0, y)
end

local function SlotY(f, slot)
  return f.baseY + SLOT_H * (slot - 0.5)
end

-- Moves a window one frame's worth towards its slot.
function ns.SlideStep(f, elapsed)
  local step = SLIDE_SPEED * elapsed
  local gap = f.targetY - f.y
  if math.abs(gap) <= step then PlaceAt(f, f.targetY) else PlaceAt(f, f.y + (gap > 0 and step or -step)) end
end

-- The test windows still up take the lowest slots, in the order they came, and slide there.
function ns.RestackTests()
  local up = {}
  for _, f in ipairs(testFrames) do
    if f:IsShown() and f.slot then up[#up + 1] = f end
  end
  table.sort(up, function(a, b) return a.slot < b.slot end)
  for k, f in ipairs(up) do
    f.slot = k
    f.targetY = SlotY(f, k)
  end
end

-- A test roll window, drawn like the game's own with the game's art (the game's real windows
-- are never touched). Its Need / Greed / Pass buttons play the test.
local function GetTestFrame(i)
  local f = testFrames[i]
  if f then return f end
  f = CreateFrame("Frame", nil, UIParent)
  f:SetSize(WIN_W, WIN_H)
  f:SetFrameStrata("MEDIUM")
  f:SetFrameLevel(20)

  local bg = f:CreateTexture(nil, "BACKGROUND")
  bg:SetTexture(TOAST)
  bg:SetTexCoord(0.28222656, 0.55273438, 0.30859375, 0.57031250)
  bg:SetAllPoints(f)
  f.border = f:CreateTexture(nil, "BORDER")
  f.border:SetTexture(TOAST)
  f.border:SetTexCoord(0.00097656, 0.28027344, 0.43750000, 0.73437500)
  f.border:SetSize(WIN_W + 9, WIN_H + 9)
  f.border:SetPoint("CENTER", f, "CENTER", 0, 0)

  -- the item: tooltip on hover, shift-click links it
  local icon = CreateFrame("Button", nil, f)
  icon:SetSize(34, 34)
  icon:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -11)
  f.iconTex = icon:CreateTexture(nil, "ARTWORK")
  f.iconTex:SetAllPoints(icon)
  f.iconBorder = icon:CreateTexture(nil, "OVERLAY")
  f.iconBorder:SetTexture("Interface\\Common\\WhiteIconFrame")
  f.iconBorder:SetAllPoints(icon)
  ns.ItemLinkScripts(icon, "ANCHOR_RIGHT", function() return f.link end)
  f.icon = icon

  f.name = f:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  f.name:SetSize(125, 30)
  f.name:SetPoint("TOPLEFT", f, "TOPLEFT", 60, -15)
  f.name:SetJustifyH("LEFT")
  if f.name.SetJustifyV then f.name:SetJustifyV("MIDDLE") end

  f.buttons = {}
  for k, b in ipairs(ROLL_BUTTONS) do
    local btn = CreateFrame("Button", nil, f)
    btn:SetSize(32, 32)
    btn:SetPoint("TOPLEFT", f, "TOPLEFT", b[5], b[6])
    btn:SetFrameLevel(f:GetFrameLevel() + 5)
    btn.art = btn:CreateTexture(nil, "ARTWORK")
    btn.art:SetAllPoints(btn)
    SetArt(btn.art, b[2] .. "-up", b[3] .. "-Up")
    local glow = btn:CreateTexture(nil, "HIGHLIGHT")
    glow:SetAllPoints(btn)
    SetArt(glow, b[2] .. "-up", b[3] .. "-Up")
    glow:SetBlendMode("ADD")
    glow:SetAlpha(0.5)
    btn.choice = b[1]
    btn:SetScript("OnClick", function() TestChoose(f, b[1]) end)
    btn:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText(b[4])
      GameTooltip:AddLine(L.TEST_TOOLTIP, 0.7, 0.7, 0.7)
      GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    f.buttons[k] = btn
  end

  -- the timer, tucked under the window's art like the game's
  local bar = CreateFrame("StatusBar", nil, f)
  bar:SetSize(190, 8)
  bar:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 3, 2)
  bar:SetFrameLevel(19)
  bar:SetStatusBarTexture("Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar")
  bar:SetStatusBarColor(1, 1, 0)
  bar:SetMinMaxValues(0, 1)
  local barBg = bar:CreateTexture(nil, "BACKGROUND")
  barBg:SetAllPoints(bar)
  barBg:SetColorTexture(0, 0, 0)
  f.bar = bar

  -- so a test roll is never mistaken for a real one
  local tag = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  tag:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -10, 4)
  tag:SetText(L.TEST_TAG)

  f:SetScript("OnUpdate", function(self, elapsed)
    if self.targetY and self.y ~= self.targetY then ns.SlideStep(self, elapsed or 0) end
    if not self.deadline then return end
    local left = self.deadline - GetTime()
    self.bar:SetValue(math.max(0, left / TEST_DURATION))
    if left <= 0 then ns.TestTimeout(self) end
  end)
  -- a finished roll leaves: the ones above slide down into the free slots
  f:HookScript("OnHide", function()
    if not restacking then ns.RestackTests() end
    ns.FeedRefresh()
  end)

  testFrames[i] = f
  return f
end

-- Shows the item on a test window: icon, then the name, the icon's edge and the window's border
-- in the colour of its quality, like the game's.
local function ShowTestItem(f, item, link)
  f.link = link
  f.iconTex:SetTexture(ns.ItemIcon(item[1]))
  local r, g, b = QualityColor(item[3])
  f.name:SetText(link:match("|h%[(.-)%]|h") or item[2])
  f.name:SetTextColor(r, g, b)
  f.border:SetVertexColor(r, g, b)
  f.iconBorder:SetVertexColor(r, g, b)
end

local function SetButtonsEnabled(f, enabled)
  for _, btn in ipairs(f.buttons) do
    if enabled then btn:Enable() else btn:Disable() end
    if btn.art.SetDesaturated then btn.art:SetDesaturated(not enabled) end
    btn.art:SetAlpha(enabled and 1 or 0.5)
  end
end

-- the best need wins, else the best greed, else everyone passed
local function Resolve(f)
  local d = f.drop
  if f.resolved then return end
  f.resolved = true
  f.deadline = nil
  SetButtonsEnabled(f, false)
  local best
  for _, want in ipairs({ "need", "greed" }) do
    for _, r in ipairs(d.rolls) do
      if r.state == want then
        r.roll = math.random(1, 100)
        if not best or r.roll > best.roll then best = r end
      end
    end
    if best then break end
  end
  if best then
    best.winner = true
    d.winner = best.name
  else
    d.allPassed = true
  end
  ns.OnDropChanged(d)
  -- leaves with its bar, so the slot frees up all at once
  C_Timer.After(TEST_LINGER, function()
    if f.drop == d then f:Hide() end
  end)
end

local function ResolveIfDone(f)
  for _, r in ipairs(f.drop.rolls) do
    if (r.state or "pending") == "pending" then return end
  end
  Resolve(f)
end

-- The slow player of a test roll chooses now (see RunTest).
local function LateChoice(f)
  local late = f.late
  if not late or f.resolved then return end
  f.late = nil
  RC:SetRoll(f.drop, late[1], nil, late[2])
  ns.OnDropChanged(f.drop)
end

-- Your choice on a test roll: the buttons work like the real ones.
TestChoose = function(f, choice)
  if f.resolved or f.mine then return end
  f.mine = choice
  SetButtonsEnabled(f, false)
  RC:SetRoll(f.drop, UnitName("player"), nil, choice)
  ns.OnDropChanged(f.drop)
  if f.late then
    local d = f.drop
    C_Timer.After(ns.TEST_LATE, function()
      if f.drop ~= d then return end
      LateChoice(f)
      ResolveIfDone(f)
    end)
  end
  ResolveIfDone(f)
end
ns.TestChoose = TestChoose

-- Time is up: like a real roll, no choice means pass.
function ns.TestTimeout(f)
  if f.resolved then return end
  if not f.mine then
    f.mine = "pass"
    RC:SetRoll(f.drop, UnitName("player"), nil, "pass")
  end
  LateChoice(f)
  Resolve(f)
end

-- What the other players choose on fake roll n: varied from one roll to the next, so a need win,
-- a greed win and everyone passing all show up.
local CAST = { { "Arwyn", "PALADIN" }, { "Brogar", "WARRIOR" }, { "Célia", "PRIEST" }, { "Dorn", "HUNTER" } }
local CHOICES = {
  { "pass", "pass", "need", "greed" },
  { "greed", "pass", "greed", "pass" },
  { "pass", "pass", "pass", "pass" },
  { "greed", "need", "pass", "need" },
}

local testRun = 0
-- The last fake player chooses this long after you, like a slow player in a real group: the roll
-- then goes on after your choice for a while (the watch on the recent rolls button, its tooltip).
ns.TEST_LATE = 4

function ns.RunTest(count)
  count = math.max(1, math.min(ns.MAX_TEST_ROLLS, math.floor(tonumber(count) or 1)))
  testRun = testRun + 1
  local run = testRun

  restacking = true
  for _, f in ipairs(testFrames) do
    f:Hide()
    f.slot = nil
  end
  restacking = false

  local me, myClass = UnitName("player"), select(2, UnitClass("player"))
  local picks = PickTestItems(count)

  -- stack the fake rolls upwards from where real rolls appear
  local base, baseY = ns.RollAnchor(), 0

  for i = 1, count do
    local f = GetTestFrame(i)
    local item = picks[i]
    local link = TestItemLink(item)
    -- stacked like the game's: one slot of SLOT_H each, room for the bar in between
    f.base, f.baseY, f.slot = base, baseY, i
    PlaceAt(f, SlotY(f, i))
    f.targetY = f.y
    ShowTestItem(f, item, link)
    ns.ShowAdvice(f, link)

    local d = RC:NewDrop("test:" .. run .. ":" .. i .. ":" .. time(), link)
    d.test = true
    d.encounterName = "Test"
    f.drop, f.mine, f.resolved = d, nil, nil
    RC:SetRoll(d, me, myClass, "pending")
    for _, c in ipairs(CAST) do RC:SetRoll(d, c[1], c[2], "pending") end
    SetButtonsEnabled(f, true)
    local delay = 0.3 * (i - 1) -- rolls start one after the other
    f.deadline = GetTime() + delay + TEST_DURATION
    f.bar:SetValue(1)
    f:Show()
    ns.OnDropChanged(d)

    local choices = CHOICES[(i - 1) % #CHOICES + 1]
    f.late = { CAST[#CAST][1], choices[#CAST] }
    for j = 1, #CAST - 1 do
      local c = CAST[j]
      C_Timer.After(delay + 0.6 * j, function()
        if f.drop ~= d or f.resolved then return end -- a newer test took the frame
        RC:SetRoll(d, c[1], nil, choices[j])
        ns.OnDropChanged(d)
        ResolveIfDone(f)
      end)
    end
  end
  return run
end
