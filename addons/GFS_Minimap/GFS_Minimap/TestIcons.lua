-- TEMPORARY, to be reverted: ten fake addon buttons, to see the column when it is crowded.
-- They look and are named like LibDBIcon's. Remove this file and its line in the .toc.
local _, ns = ...

local ICONS = {
  "INV_Misc_Gem_01", "INV_Potion_54", "INV_Sword_04", "INV_Shield_04", "INV_Misc_Bag_08",
  "INV_Misc_Book_09", "INV_Hammer_01", "INV_Misc_Key_03", "INV_Misc_Food_15", "INV_Scroll_03",
}

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_ENTERING_WORLD")
loader:SetScript("OnEvent", function(self)
  self:UnregisterEvent("PLAYER_ENTERING_WORLD")
  for i, icon in ipairs(ICONS) do
    local button = CreateFrame("Button", "LibDBIcon10_ZZTest" .. i, Minimap)
    button:SetSize(31, 31)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(8)
    local texture = button:CreateTexture(nil, "ARTWORK")
    texture:SetSize(18, 18)
    texture:SetPoint("CENTER")
    texture:SetTexture("Interface\\Icons\\" .. icon)
    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetSize(50, 50)
    border:SetPoint("TOPLEFT")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    button:Show()
  end
  ns.Buttons.Find()
end)
