-- What our list shows and when: the categories, the search results, the layout of the buttons, and
-- the rules that keep items from moving under the cursor. The widgets are made in Window.lua.
local _, ns = ...
local L, UI, K, TEX = ns.L, ns.UI, ns.K, ns.TEX
local Categories, Layout = ns.Categories, ns.Layout

------------------------------------------------------------------------------------------------
-- Stable layout. While UI:Frozen() is true, slots keep their place: contents update in place (a
-- withdrawn item leaves an empty slot) and the re-sort waits until nothing holds the list still.

function UI:Frozen()
  if ns.HoldingItem() then return true end
  local justDropped = self.dropUntil ~= nil and GetTime() < self.dropUntil -- the player asked for the move
  return self.scroll:IsMouseOver() and not justDropped
end

function UI:ItemDropped()
  self.dropUntil = GetTime() + 1
  self:RequestUpdate(true)
end

-- The re-sort that waits: looked at every 0.2 s, only while there is one.
local wait = 0
local function WaitForStill(_, elapsed)
  wait = wait + elapsed
  if wait < 0.2 then return end
  wait = 0
  if not UI:Frozen() then UI:Rebuild() end
end

local function SetPending(on)
  UI.scroll:SetScript("OnUpdate", on and WaitForStill or nil)
end

-- contentsChanged: items moved, appeared or left (else only locks, cooldowns or marks changed).
-- Coalesced into one update.
function UI:RequestUpdate(contentsChanged)
  if not self:IsShown() then return end
  self.wantRebuild = self.wantRebuild or contentsChanged
  if self.updateQueued then return end
  self.updateQueued = true
  C_Timer.After(0.05, function()
    self.updateQueued = false
    local rebuild = self.wantRebuild
    self.wantRebuild = false
    if not self:IsShown() then return end
    if rebuild and not self:Frozen() then
      self:Rebuild()
    else
      if rebuild then SetPending(true) end
      self:UpdateButtons()
    end
  end)
end

-- Reads the bank, sorts it into categories, and lays them out.
function UI:Rebuild()
  SetPending(false)
  if not UI.MakeButtons(self.bankType) then
    ns.GameBank.Sync() -- a slot appeared in combat: the game's own list, until the fight ends
    return
  end
  local bags, slots, pending = ns.Collect(self.bankType)
  self.pendingInfo = pending
  self.cats = Categories.Build(bags, slots)
  self:Relayout()
end

-- Shows the list for a bank (Enum.BankType), from the top.
function UI:Open(bankType)
  self.bankType = bankType
  self.searchCollapsed = {}
  self:SetShown(true)
  self.scrollBar:SetValue(0)
  self:Rebuild()
end

function UI:Close()
  if not self:IsShown() then return end
  SetPending(false)
  self:SetShown(false)
end

------------------------------------------------------------------------------------------------
-- Search: the bank window's own field, which runs the game's bag search. The game marks the items
-- that do not match (isFiltered) and fires INVENTORY_SEARCH_UPDATE. While the field holds text, only
-- the matching items are shown.

function UI:SearchText()
  return (self.searchBox:GetText() or ""):match("^%s*(.-)%s*$")
end

-- The categories to show and their collapsed state.
function UI:ShownCategories()
  if self:SearchText() == "" then return self.cats, ns.collapsed end
  local results = {}
  for _, cat in ipairs(self.cats) do
    for _, rec in ipairs(cat.slots) do
      local info = ns.ItemInfo(rec.bag, rec.slot)
      if info and not info.isFiltered then results[#results + 1] = rec end
    end
  end
  return { { key = "search", title = L.RESULTS, slots = results } }, self.searchCollapsed
end

function UI:SearchChanged()
  if self:IsShown() and self.cats then self:Relayout() end
end

------------------------------------------------------------------------------------------------
-- Collapsing: a category title toggles its category; the +/- button collapses every category when
-- at least one is open, else expands them all.

local function AnyOpen(cats, collapsed)
  for _, cat in ipairs(cats) do
    if not collapsed[cat.key] then return true end
  end
  return false
end

function UI:AnyExpanded()
  return AnyOpen(self:ShownCategories())
end

function UI:ToggleAll()
  local cats, collapsed = self:ShownCategories()
  local collapse = AnyOpen(cats, collapsed)
  for _, cat in ipairs(cats) do collapsed[cat.key] = collapse or nil end
  self:Relayout()
end

-- Category titles: +/- toggle, "Title (n)", the sell value on the right, a separator line above.
-- With an item on the cursor, a click on a title only drops it in a free slot.
local headers = {}
local function NewHeader()
  local h = CreateFrame("Button", nil, UI.child)
  h:SetHeight(Layout.HEADER_H)
  h.toggle = h:CreateTexture(nil, "ARTWORK")
  h.toggle:SetSize(14, 14)
  h.toggle:SetPoint("LEFT", 0, 0)
  -- the game shows the HIGHLIGHT layer while the mouse is over the title: all of it can be clicked
  h.glow = h:CreateTexture(nil, "HIGHLIGHT")
  h.glow:SetTexture(TEX.TOGGLE_HIGHLIGHT)
  h.glow:SetBlendMode("ADD")
  h.glow:SetAllPoints(h.toggle)
  h.text = h:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  h.text:SetPoint("LEFT", h.toggle, "RIGHT", 4, 0)
  h.text:SetJustifyH("LEFT")
  h.value = h:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  h.value:SetPoint("RIGHT", 0, 0)
  h.sep = UI.child:CreateTexture(nil, "ARTWORK")
  h.sep:SetHeight(1)
  h.sep:SetColorTexture(1, 1, 1, 0.2)
  h:SetScript("OnReceiveDrag", function() ns.PlaceCursorItem(UI.bankType) end)
  h:SetScript("OnClick", function(self)
    if ns.PlaceCursorItem(UI.bankType) then return end
    local _, collapsed = UI:ShownCategories()
    collapsed[self.key] = (not collapsed[self.key]) or nil
    UI:Relayout()
  end)
  return h
end

------------------------------------------------------------------------------------------------
-- Layout

local function LayoutHeader(i, block, width)
  local h = headers[i] or NewHeader()
  headers[i] = h
  h.key = block.cat.key
  h:ClearAllPoints()
  h:SetPoint("TOPLEFT", UI.child, "TOPLEFT", 0, -block.headerY)
  h:SetWidth(width)
  h.toggle:SetTexture(block.collapsed and TEX.PLUS or TEX.MINUS)
  h.text:SetText(Categories.Title(block.cat))
  local value = block.cat.value or 0
  h.value:SetText(value > 0 and ns.Money.Format(value) or "")
  h:Show()
  h.sep:SetShown(block.separatorY ~= nil)
  if block.separatorY then
    h.sep:ClearAllPoints()
    h.sep:SetPoint("TOPLEFT", UI.child, "TOPLEFT", 0, -block.separatorY)
    h.sep:SetWidth(width)
  end
end

-- Places the titles and the buttons. The game gives its bank window a height that depends on the
-- number of slots; our area follows it, and scrolls when the categories need more.
function UI:Relayout()
  if self:SearchText() == "" then self.searchCollapsed = {} end
  local width = self.panel:GetWidth() - K.LEFT - K.RIGHT
  local view = self.panel:GetHeight() - K.TOP - K.BOTTOM
  local cats, collapsed = self:ShownCategories()
  local lay = Layout.Fit(cats, collapsed, width, view, ns.db.slotSize, K.SCROLLBAR_W)

  self.scroll:SetPoint("BOTTOMRIGHT", -(K.RIGHT + (lay.scroll and K.SCROLLBAR_W or 0)), K.BOTTOM)
  self.scrollBar:SetShown(lay.scroll and true or false)
  if not lay.scroll then self.scrollBar:SetValue(0) end
  self.child:SetSize(lay.width, math.max(lay.height, view, 1)) -- the whole area takes a dropped item

  local used, scale = {}, lay.size / K.BASE
  for i, block in ipairs(lay.blocks) do
    LayoutHeader(i, block, lay.width)
    for _, p in ipairs(block.slots) do
      local b = UI.Button(p.rec.bag, p.rec.slot)
      used[b] = true
      b:SetScale(scale) -- a button's offsets are in its own (scaled) units
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", self.child, "TOPLEFT", p.x / scale, -p.y / scale)
      b:Show()
    end
  end
  for i = #lay.blocks + 1, #headers do
    headers[i]:Hide()
    headers[i].sep:Hide()
  end
  for _, b in pairs(UI.Buttons()) do
    if not used[b] then b:Hide() end
  end
  self.fold:SetNormalTexture(AnyOpen(cats, collapsed) and TEX.MINUS or TEX.PLUS)
  self:UpdateButtons()
end

function UI:UpdateButtons()
  local shield = ns.HeldRefundable(self.bankType) ~= nil -- the same answer for every button
  for _, b in pairs(UI.Buttons()) do
    if b:IsShown() then UI.UpdateButton(b, shield) end
  end
end
