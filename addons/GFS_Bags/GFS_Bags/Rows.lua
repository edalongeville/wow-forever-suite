-- The list rows of the search (Search.lua): icon, name in the quality's colour, and on the right how
-- many, whose and where. Only to read: these items cannot be used from the bags. A click shows the
-- item's tooltip (over the list, it would hide the other rows if the mouse alone showed it), another
-- click or leaving the row hides it. With an item on the cursor, a click drops it in a free slot.
local _, ns = ...
local UI, Try = ns.UI, ns.Try

local rows = {}

local function NewRow()
  local row = CreateFrame("Button", nil, UI.child)
  row:SetHeight(ns.Layout.ROW_H)
  row.icon = row:CreateTexture(nil, "ARTWORK")
  row.icon:SetSize(ns.Layout.ROW_H - 4, ns.Layout.ROW_H - 4)
  row.icon:SetPoint("LEFT", 2, 0)
  row.owner = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  row.owner:SetPoint("RIGHT", -2, 0)
  row.owner:SetJustifyH("RIGHT")
  row.name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  row.name:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
  row.name:SetPoint("RIGHT", row.owner, "LEFT", -8, 0) -- a long name ends with "…"
  row.name:SetJustifyH("LEFT")
  row.name:SetWordWrap(false)
  local light = row:CreateTexture(nil, "HIGHLIGHT") -- shown by the game under the mouse
  light:SetAllPoints()
  light:SetColorTexture(1, 1, 1, 0.1)
  local function hideTooltip()
    row.tooltipShown = false
    GameTooltip:Hide()
  end
  row:SetScript("OnReceiveDrag", function() ns.PlaceCursorItem() end)
  row:SetScript("OnClick", function(self)
    if ns.PlaceCursorItem() then return end
    if self.tooltipShown then return hideTooltip() end
    self.tooltipShown = true
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    Try(GameTooltip.SetItemByID, GameTooltip, self.itemID)
    GameTooltip:Show()
  end)
  row:SetScript("OnLeave", hideTooltip)
  return row
end

local function Fill(row, data)
  row.itemID = data.itemID
  row.icon:SetTexture(Try(ns.ItemAPI("GetItemIconByID"), data.itemID))
  local quality = select(3, Try(ns.ItemAPI("GetItemInfo"), data.itemID))
  local color = quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
  row.name:SetText(color and color.hex and color.hex .. data.name .. "|r" or data.name)
  local owner
  if data.guild then
    owner = "|cff40ff40" .. data.guild.name .. "|r  " .. ns.Owners.GuildCount(data.guild.count)
  else
    owner = ns.Owners.Counts(data.entry)
  end
  if data.entry and not data.entry.current then owner = ns.Owners.Name(data.entry) .. "  " .. owner end
  row.owner:SetText(owner)
end

-- Shows the rows of the laid out blocks (Layout.Compute), hides the others.
function UI:LayoutRows(blocks, width, resizing)
  local n = 0
  for _, block in ipairs(blocks) do
    for _, p in ipairs(block.rows) do
      n = n + 1
      local row = rows[n] or NewRow()
      rows[n] = row
      row:ClearAllPoints()
      row:SetPoint("TOPLEFT", self.child, "TOPLEFT", 0, -p.y)
      row:SetWidth(width)
      if not resizing then Fill(row, p.row) end
      row:Show()
    end
  end
  for i = n + 1, #rows do rows[i]:Hide() end
end
