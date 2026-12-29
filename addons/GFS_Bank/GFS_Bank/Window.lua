-- What we add to the game's bank window: a scrolling area where its slots were, and a +/- button
-- beside its search field. The window itself (frame, tabs, bank bags, search field, sort button) is
-- the game's and stays as it is. What the area shows is in View.lua.
local _, ns = ...
local L, UI, K, TEX = ns.L, ns.UI, ns.K, ns.TEX

-- The scrolling area, with the same scroll bar as GFS Bags. With an item on the cursor, a click or a
-- drag release on an empty part of it puts the item in the first free slot.
local function CreateContent(panel)
  local scroll = CreateFrame("ScrollFrame", "GFS_BankScroll", panel, "UIPanelScrollFrameTemplate")
  scroll.scrollBarHideable = 1
  scroll:SetPoint("TOPLEFT", K.LEFT, -K.TOP)
  scroll:SetPoint("BOTTOMRIGHT", -K.RIGHT, K.BOTTOM)
  UI.scroll = scroll

  -- the arrow buttons sit outside the slider: it is inset by their height, to stay in the area
  local bar = scroll.ScrollBar or _G.GFS_BankScrollScrollBar
  bar:ClearAllPoints()
  bar:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 6, -16)
  bar:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", 6, 16)
  UI.scrollBar = bar

  local child = CreateFrame("Frame", nil, scroll)
  child:SetSize(1, 1)
  scroll:SetScrollChild(child)
  UI.child = child

  local function drop() ns.PlaceCursorItem(UI.bankType) end
  for _, area in ipairs({ scroll, child }) do
    area:EnableMouse(true)
    area:HookScript("OnMouseUp", drop)
    area:SetScript("OnReceiveDrag", drop)
  end
  scroll:Hide()
end

-- Collapses or expands every category.
local function CreateFoldButton(panel, searchBox)
  local fold = CreateFrame("Button", nil, panel)
  fold:SetSize(18, 18)
  fold:SetPoint("RIGHT", searchBox, "LEFT", -12, 0)
  fold:SetNormalTexture(TEX.MINUS)
  fold:SetHighlightTexture(TEX.TOGGLE_HIGHLIGHT, "ADD")
  local function tooltip(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(UI:AnyExpanded() and L.COLLAPSE_ALL or L.EXPAND_ALL)
    GameTooltip:Show()
  end
  fold:SetScript("OnEnter", tooltip)
  fold:SetScript("OnLeave", function() GameTooltip:Hide() end)
  fold:SetScript("OnClick", function(self)
    UI:ToggleAll()
    tooltip(self) -- says what the next click does
  end)
  fold:Hide()
  UI.fold = fold
end

function UI:Create(panel, searchBox)
  self.panel, self.searchBox = panel, searchBox
  CreateContent(panel)
  CreateFoldButton(panel, searchBox)
end

function UI:IsShown() return self.scroll ~= nil and self.scroll:IsShown() end

function UI:SetShown(on)
  self.scroll:SetShown(on)
  self.fold:SetShown(on)
  if not on then self.scrollBar:Hide() end
end
