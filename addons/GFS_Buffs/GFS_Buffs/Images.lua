-- The images the icon beside the chat can have, and /gfsbuffs icons, a window to compare them in game.
-- For the time of a choice: once Eric has made it, only that image stays.
local _, ns = ...
local L, Try = ns.L, ns.Try

local Images = {}
ns.Images = Images

-- { key, file = our own drawing, from tools/make_eyes.py } or { key, atlas = one of the game's images }
Images.LIST = {
  { "A", file = "EyeBlue" }, { "B", file = "EyePurple" }, { "C", file = "EyeCat" }, { "D", file = "EyeLight" },
  { "E", file = "EyeRaysBlue" }, { "F", file = "EyeRaysPurple" }, { "G", file = "EyeRaysGreen" },
  { "H", file = "EyeRaysLight" },
  { "I", atlas = "friends-icon-eye" }, { "J", atlas = "socialqueuing-icon-eye" },
  { "K", atlas = "ui-questtracker-lfg-eye" }, { "L", atlas = "groupfinder-eye-single" },
}
local DEFAULT = "E"

local COLUMNS, CELL, BIG, SMALL = 4, 84, 40, 22

local function proportions(image)
  if image.file then return 1, 1 end
  local info = Try(C_Texture and C_Texture.GetAtlasInfo, image.atlas)
  local width, height = info and info.width or 0, info and info.height or 0
  if width > 0 and height > 0 then return width, height end
end

-- Only those this version of the game has.
function Images.Available()
  local list = {}
  for _, image in ipairs(Images.LIST) do
    if proportions(image) then list[#list + 1] = image end
  end
  return list
end

function Images.Chosen()
  local default
  for _, image in ipairs(Images.Available()) do
    if image[1] == ns.account.image then return image end
    if image[1] == DEFAULT then default = image end
  end
  return default
end

-- Draws an image in the middle of a frame, size being its longest side.
function Images.Draw(texture, parent, image, size)
  local width, height = proportions(image)
  local scale = size / math.max(width, height)
  texture:ClearAllPoints()
  texture:SetPoint("CENTER", parent, "CENTER")
  texture:SetSize(width * scale, height * scale)
  if image.atlas then
    texture:SetAtlas(image.atlas)
  else
    texture:SetTexture("Interface\\AddOns\\GFS_Buffs\\Media\\" .. image.file)
    texture:SetTexCoord(0, 1, 0, 1) -- an atlas leaves its own
  end
end

local window

local function build()
  local list = Images.Available()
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
