-- How rolls look everywhere: the choices' icons and colours, names in class colours, frames.
local _, ns = ...
local L = ns.L

local STATE_LABEL = {
  need = L.NEED, greed = L.GREED, transmog = L.TRANSMOG, pass = L.PASS, pending = L.PENDING,
}
local STATE_COLOR = {
  need = "|cff1eff00", greed = "|cffffd100", transmog = "|cffff80ff", pass = "|cff9d9d9d", pending = "|cff666666",
}
ns.WIN_ICON = "|TInterface\\RaidFrame\\ReadyCheck-Ready:12|t"
-- The game's own roll button icons (no icon for transmog: its colored label is used)
local STATE_ICON = {
  need = "|TInterface\\Buttons\\UI-GroupLoot-Dice-Up:14:14|t",
  greed = "|TInterface\\Buttons\\UI-GroupLoot-Coin-Up:14:14|t",
  pass = "|TInterface\\Buttons\\UI-GroupLoot-Pass-Up:14:14|t",
}
ns.STATE_ICON, ns.STATE_LABEL, ns.STATE_COLOR = STATE_ICON, STATE_LABEL, STATE_COLOR
-- the choices in display order
ns.STATE_SEQ = { "need", "transmog", "greed", "pass", "pending" }
local STATE_ORDER = {}
for i, state in ipairs(ns.STATE_SEQ) do STATE_ORDER[state] = i end

function ns.Colored(name, class)
  local colors = CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS
  local c = class and colors and colors[class]
  local short = ns.ShortName(name)
  if c then
    return ("|cff%02x%02x%02x%s|r"):format(math.floor(c.r * 255), math.floor(c.g * 255), math.floor(c.b * 255), short)
  end
  return short
end

-- The rolls of a drop: winner first, then by choice and roll.
function ns.SortedRolls(d)
  local t = {}
  for i, r in ipairs(d.rolls) do t[i] = r end
  table.sort(t, function(a, b)
    local wa, wb = a.winner and true or false, b.winner and true or false
    if wa ~= wb then return wa end
    local sa = STATE_ORDER[a.state or "pending"] or 9
    local sb = STATE_ORDER[b.state or "pending"] or 9
    if sa ~= sb then return sa < sb end
    local ra, rb = a.roll or -1, b.roll or -1
    if ra ~= rb then return ra > rb end
    return (a.name or "") < (b.name or "")
  end)
  return t
end

function ns.ApplyBackdrop(f)
  if not f.SetBackdrop then return end
  f:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true, tileSize = 16, edgeSize = 12,
    insets = { left = 3, right = 3, top = 3, bottom = 3 },
  })
  f:SetBackdropColor(0, 0, 0, 0.85)
  f:SetBackdropBorderColor(0.5, 0.5, 0.5)
end

ns.BACKDROP_TEMPLATE = BackdropTemplateMixin and "BackdropTemplate" or nil

-- One line of text that never wraps.
function ns.NewLine(parent, template)
  local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
  fs:SetJustifyH("LEFT")
  if fs.SetWordWrap then fs:SetWordWrap(false) end
  return fs
end

-- The icon of a choice, else its coloured name.
function ns.ChoiceIcon(state)
  return STATE_ICON[state] or (STATE_COLOR[state] .. STATE_LABEL[state] .. "|r")
end

-- A button for an item: its tooltip under the mouse, and the game's own clicks on item links (shift
-- links it in the chat). link() returns the item's link, or nil.
function ns.ItemLinkScripts(frame, anchor, link)
  frame:SetScript("OnEnter", function(self)
    if not link() then return end
    GameTooltip:SetOwner(self, anchor)
    ns.Try(GameTooltip.SetHyperlink, GameTooltip, link())
    GameTooltip:Show()
  end)
  frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
  frame:SetScript("OnClick", function(self, mouse)
    if link() then SetItemRef(link(), link(), mouse, self) end
  end)
end
