-- The images the icon beside the chat can have, and /gfsbuffs icons, a window to compare them in game.
-- For the time of a choice: once Eric has made it, only that image stays.
local _, ns = ...
local L = ns.L

local Images = {}
ns.Images = Images

-- The game's own, cut out. { number, name, width, height, and where the drawing is in it: left, top,
-- right, bottom }, for many have much empty room around.
Images.LIST = {
  { 1, "Crosshair_enchant_128", 128, 128, 10, 12, 119, 125 },
  { 2, "icon_trackedbuffs", 64, 64, 19, 9, 47, 56 },
  { 3, "icons_64x64_heal", 64, 64, 3, 2, 63, 62 },
  { 4, "icons_64x64_magic", 64, 64, 2, 2, 63, 62 },
  { 5, "icons_64x64_curse", 64, 64, 4, 1, 60, 62 },
  { 6, "icons_64x64_poison", 64, 64, 10, 3, 56, 62 },
  { 7, "icons_64x64_disease", 64, 64, 3, 2, 63, 62 },
  { 8, "icons_64x64_bleed", 64, 64, 11, 3, 56, 62 },
  { 9, "Garr_LevelUpgradeArrow", 33, 39, 5, 6, 27, 32 },
  { 10, "CovenantSanctum-Upgrade-Icon-Available", 28, 32, 2, 2, 26, 30 },
  { 11, "Soulbinds_Tree_Conduit_Icon_Protect", 52, 62, 7, 11, 45, 49 },
  { 12, "Soulbinds_Tree_Conduit_Icon_Utility", 52, 62, 11, 10, 41, 52 },
  { 13, "Mobile-MechanicIcon-Curse", 128, 128, 0, 0, 128, 128 },
  { 14, "Mobile-MechanicIcon-Slowing", 128, 128, 30, 0, 101, 128 },
  { 15, "delves-scenario-heart-icon", 64, 64, 5, 7, 59, 56 },
  { 16, "DruidEclipse-SolarSun", 43, 45, 2, 3, 41, 41 },
  { 17, "DruidEclipse-LunarMoon", 42, 45, 5, 4, 36, 41 },
  { 18, "dreamsurge_fire-portal-icon", 64, 64, 9, 4, 54, 61 },
  { 19, "UF-SoulShard-Icon", 30, 40, 0, 0, 30, 39 },
  { 20, "Mobile-Jewelcrafting", 128, 128, 12, 1, 116, 127 },
  { 21, "Mobile-Herbalism", 128, 128, 0, 0, 128, 127 },
  { 22, "Rare-Elite-Star", 32, 32, 2, 1, 31, 30 },
  { 23, "CampCollection-icon-star", 40, 38, 1, 0, 39, 37 },
  { 24, "Relic-Holy-Slot", 72, 72, 6, 6, 66, 66 },
  { 25, "Relic-Arcane-Slot", 72, 72, 4, 4, 68, 68 },
  { 26, "Relic-Life-Slot", 72, 72, 3, 7, 69, 62 },
  { 27, "UF-HolyPower-Rune1-Ready", 45, 46, 5, 5, 40, 42 },
  { 28, "UI-EventPoi-WorldSoulMemory", 64, 64, 14, 14, 51, 49 },
  { 29, "Icon-Healer", 64, 64, 6, 6, 59, 59 },
  { 30, "SanctumUpgrades-NightFae-32x32", 32, 32, 0, 0, 32, 32 },
}

local COLUMNS, CELL, BIG, SMALL = 6, 84, 40, 22

-- By its name, for the numbers change with the list.
function Images.Chosen()
  for _, image in ipairs(Images.LIST) do
    if image[2] == ns.account.image then return image end
  end
  return Images.LIST[1]
end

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
      ns.account.image = image[2]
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
