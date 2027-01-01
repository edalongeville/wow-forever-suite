-- The images the icon beside the chat can have, and /gfsbuffs icons, a window to compare them in game.
-- For the time of a choice: once Eric has made it, only that image stays.
local _, ns = ...
local L = ns.L

local Images = {}
ns.Images = Images

-- The game's own, cut out. { number, name, width, height, and where the drawing is in it: left, top,
-- right, bottom }, for many have much empty room around.
Images.LIST = {
  { 1, "poi-nzothvision", 68, 68, 7, 7, 61, 61 },
  { 2, "bfa-threats-cornereye", 242, 220, 0, 103, 134, 217 },
  { 3, "Nzoth-tooltip-topper", 95, 27, 11, 1, 85, 27 },
  { 4, "GM-icon-visible", 80, 80, 17, 23, 63, 54 },
  { 5, "UI_Editor_Eye_Icon", 14, 14, 1, 4, 13, 10 },
  { 6, "UF-Arcane-Icon", 38, 38, 1, 1, 37, 38 },
  { 7, "Relic-Arcane-TraitGlow", 120, 120, 6, 6, 113, 113 },
  { 8, "Mage-ArcaneCharge", 39, 39, 4, 4, 34, 34 },
}
local DEFAULT = 4

local COLUMNS, CELL, BIG, SMALL = 4, 84, 40, 22

function Images.Chosen() return Images.LIST[ns.account.image] or Images.LIST[DEFAULT] end

-- The drawing fills the width or the height of a square of that size, in the middle of a frame.
function Images.Draw(texture, parent, image, size)
  local _, name, width, height, left, top, right, bottom = unpack(image)
  local scale = size / math.max(right - left, bottom - top)
  texture:SetAtlas(name)
  texture:ClearAllPoints()
  texture:SetPoint("CENTER", parent, "CENTER", (width - left - right) / 2 * scale, (top + bottom - height) / 2 * scale)
  texture:SetSize(width * scale, height * scale)
end

local window

local function build()
  local list = Images.LIST
  window = CreateFrame("Frame", "GFS_BuffsImages", UIParent, "BackdropTemplate")
  window:SetSize(COLUMNS * CELL + 24, math.ceil(#list / COLUMNS) * CELL + 64)
  window:SetPoint("CENTER")
  window:SetFrameStrata("DIALOG")
  window:EnableMouse(true)
  window:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 },
  })
  window:SetBackdropColor(0, 0, 0, 0.92)
  local title = window:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  title:SetPoint("TOP", window, "TOP", 0, -14)
  title:SetText(L.IMAGES_TITLE)
  local hint = window:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  hint:SetPoint("TOP", title, "BOTTOM", 0, -4)
  hint:SetText(L.IMAGES_HINT)
  CreateFrame("Button", nil, window, "UIPanelCloseButton"):SetPoint("TOPRIGHT", window, "TOPRIGHT", -2, -2)
  table.insert(UISpecialFrames, "GFS_BuffsImages") -- Escape closes it

  for i, image in ipairs(list) do
    local cell = CreateFrame("Button", nil, window)
    cell:SetSize(CELL - 6, CELL - 6)
    cell:SetPoint("TOPLEFT", window, "TOPLEFT", 15 + (i - 1) % COLUMNS * CELL,
      -50 - math.floor((i - 1) / COLUMNS) * CELL)
    cell:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    -- large, then as it is beside the chat
    for _, one in ipairs({ { BIG, 4 }, { SMALL, 50 } }) do
      local holder = CreateFrame("Frame", nil, cell)
      holder:SetSize(one[1], one[1])
      holder:SetPoint("LEFT", cell, "LEFT", one[2], 6)
      Images.Draw(holder:CreateTexture(nil, "ARTWORK"), holder, image, one[1])
    end
    local number = cell:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    number:SetPoint("BOTTOM", cell, "BOTTOM", 0, 2)
    number:SetText(image[1])
    cell:SetScript("OnClick", function()
      ns.account.image = image[1]
      ns.BarButton.Draw()
      ns.Print(L.IMAGES_CHOSEN:format(image[1]))
    end)
  end
end

function Images.Toggle()
  if not window then
    build()
  else
    window:SetShown(not window:IsShown())
  end
end
