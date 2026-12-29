-- TEMPORARY, to be removed before the merge: /gfsquests icons shows candidates for the button's icon, at the
-- button's size in both modes and larger. A click on one tries it on the real button, until the next /reload.
local _, ns = ...

local IconTest = {}
ns.IconTest = IconTest

-- Names of the game's own art: atlases, or files (with a backslash).
local ICONS = {
  "ui-questtrackerbutton-filter", "Map-Filter-Button", "common-search-magnifyingglass", "socialqueuing-icon-eye",
  "islands-queue-prop-compass", "poi-traveldirections-arrow", "waypoint-mappin-minimap-tracked",
  "Waypoint-MapPin-Tracked", "Worldquest-icon", "QuestIcon-Exclamation", "questlog-questtypeicon-quest",
  "questlog-tab-icon-quest", "questlog-tab-icon-maplegend", "gamepad-radial-icon-quests",
  "Interface\\Icons\\INV_Misc_Map_01", "Interface\\Icons\\INV_Misc_Spyglass_02", "Interface\\Icons\\INV_Misc_Note_01",
}
local SIZE, BIG, ROW, WIDTH = 20, 34, 38, 420 -- SIZE: the button's

local window

-- Puts the icon on a texture, as large as fits in a square of that size. False when the game lacks it.
function IconTest.Put(texture, icon, size, lit)
  local w, h = size, size
  if icon:find("\\", 1, true) then
    texture:SetTexture(icon)
  else
    local info = ns.Try(C_Texture.GetAtlasInfo, icon)
    if not info then return false end
    texture:SetAtlas(icon)
    local scale = size / math.max(info.width, info.height)
    w, h = info.width * scale, info.height * scale
  end
  texture:SetSize(w, h)
  texture:SetDesaturated(not lit)
  return true
end

local function addRow(i, icon, y)
  local row = CreateFrame("Button", nil, window)
  row:SetSize(WIDTH - 20, ROW)
  row:SetPoint("TOPLEFT", window, "TOPLEFT", 10, y)
  local hover = row:CreateTexture(nil, "HIGHLIGHT")
  hover:SetAllPoints(row)
  hover:SetColorTexture(1, 1, 1, 0.1)
  local label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  label:SetPoint("LEFT", row, "LEFT", 150, 0)
  label:SetText(i .. ". " .. icon:gsub("^.*\\", ""))
  local found = true
  for _, at in ipairs({ { 20, SIZE, false }, { 55, SIZE, true }, { 105, BIG, true } }) do
    local texture = row:CreateTexture(nil, "ARTWORK")
    texture:SetPoint("CENTER", row, "LEFT", at[1], 0)
    found = IconTest.Put(texture, icon, at[2], at[3]) and found
  end
  if not found then label:SetText(i .. ". (absent) " .. icon) end
  row:SetScript("OnClick", function()
    if not found then return end
    ns.Button.Try(icon)
    ns.Print(i .. ". " .. icon)
  end)
end

function IconTest.Toggle()
  if window then return window:SetShown(not window:IsShown()) end
  window = CreateFrame("Frame", nil, UIParent)
  window:SetSize(WIDTH, 50 + #ICONS * ROW)
  window:SetPoint("CENTER", UIParent, "CENTER")
  window:SetFrameStrata("DIALOG")
  local back = window:CreateTexture(nil, "BACKGROUND")
  back:SetAllPoints(window)
  back:SetColorTexture(0.08, 0.07, 0.06, 0.95)
  local title = window:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  title:SetPoint("TOPLEFT", window, "TOPLEFT", 16, -14)
  title:SetText("Manual / auto / large. Click: try it on the button.")
  local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", window, "TOPRIGHT", -2, -2)
  close:SetScript("OnClick", function() window:Hide() end)
  for i, icon in ipairs(ICONS) do addRow(i, icon, -40 - (i - 1) * ROW) end
  IconTest.window, IconTest.ICONS = window, ICONS
end
