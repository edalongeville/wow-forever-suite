-- The emotes window: the emotes with an animation or a voice (the two lists of the game's own menu),
-- five tabs of nine. A click does the emote, on the target if there is one.
local _, ns = ...
local L, Try = ns.L, ns.Try

local Emotes = {}
ns.Emotes = Emotes

-- { emote, icon, true when the character speaks }
Emotes.TABS = {
  { key = "GREET", {
    { "WAVE", "Spell_Holy_SealOfProtection" }, { "HELLO", "INV_Letter_15", true },
    { "BYE", "Ability_Rogue_Sprint", true }, { "BOW", "INV_Crown_01" }, { "SALUTE", "INV_BannerPVP_01" },
    { "THANK", "INV_Misc_Flower_02", true }, { "WELCOME", "INV_Misc_Rune_01", true },
    { "CONGRATULATE", "INV_Misc_Ribbon_01", true }, { "KNEEL", "Spell_Holy_PrayerOfHealing" },
  } },
  { key = "FUN", {
    { "DANCE", "INV_Misc_Drum_01" }, { "CHICKEN", "Spell_Magic_PolymorphChicken" },
    { "TRAIN", "Trade_Engineering", true }, { "JOKE", "INV_Mask_01", true },
    { "FLIRT", "INV_ValentinesCard01", true }, { "KISS", "Spell_Shadow_SoothingKiss" },
    { "FLEX", "Spell_Nature_Strength" }, { "ROAR", "Ability_Druid_ChallangingRoar" },
    { "LAUGH", "INV_Misc_Beer_02" },
  } },
  { key = "REACT", {
    { "APPLAUD", "Spell_Holy_LayOnHands" }, { "CHEER", "Ability_Warrior_BattleShout", true },
    { "CRY", "Spell_Frost_SummonWaterElemental" }, { "BEG", "INV_Misc_Coin_02" },
    { "SHY", "Ability_Stealth" }, { "RUDE", "INV_Gauntlets_04" },
    { "RASP", "Ability_Druid_DemoralizingRoar", true }, { "NOD", "Spell_ChargePositive", true },
    { "NO", "Spell_ChargeNegative", true },
  } },
  { key = "EVERYDAY", {
    { "SIT", "INV_FishingChair" }, { "SLEEP", "Spell_Nature_Sleep" }, { "STAND", "INV_Boots_05" },
    { "LEAN", "INV_Shield_04" }, { "EAT", "INV_Misc_Food_15" }, { "TALK", "INV_Misc_Note_01" },
    { "POINT", "Ability_Hunter_SniperShot" }, { "FOLLOW", "Ability_Tracking", true },
    { "WAIT", "INV_Misc_PocketWatch_01", true },
  } },
  { key = "COMBAT", {
    { "HELPME", "Spell_Holy_SealOfSacrifice", true }, { "INCOMING", "INV_Misc_Horn_01", true },
    { "CHARGE", "Ability_Warrior_Charge", true }, { "FLEE", "Ability_Rogue_FleetFooted", true },
    { "ATTACKMYTARGET", "Ability_DualWield", true }, { "OOM", "INV_Potion_76", true },
    { "HEALME", "Spell_Holy_FlashHeal", true }, { "OPENFIRE", "INV_Weapon_Rifle_01", true },
    { "FORTHEALLIANCE", "INV_BannerPVP_02", true, horde = { "FORTHEHORDE", "INV_BannerPVP_01", true } },
  } },
}
local FIRST_TAB = 2 -- Fun

local ICON, CELL_W, CELL_H, LEFT, TOP = 40, 104, 74, 24, -72
local window

-- "/dance", as the game writes it in the client's language
local function Command(token)
  for i = 1, _G.MAXEMOTEINDEX or 0 do
    if _G["EMOTE" .. i .. "_TOKEN"] == token then return _G["EMOTE" .. i .. "_CMD1"] end
  end
end

local function ShowTooltip(button)
  local emote = button.emote
  GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
  GameTooltip:SetText(L["EMOTE_" .. emote[1]])
  local command = Command(emote[1])
  if command then GameTooltip:AddLine(command, 0.6, 0.6, 0.6) end
  if emote[3] then GameTooltip:AddLine(L.EMOTE_VOICE, 1, 1, 1) end
  GameTooltip:Show()
end

local function Cell(i)
  local b = CreateFrame("Button", nil, window)
  b:SetSize(ICON, ICON)
  b:SetPoint("TOPLEFT", window, "TOPLEFT",
    LEFT + (i - 1) % 3 * CELL_W + (CELL_W - ICON) / 2, TOP - math.floor((i - 1) / 3) * CELL_H)
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetAllPoints()
  b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
  b.label = b:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  b.label:SetPoint("TOP", b, "BOTTOM", 0, -3)
  b.label:SetWidth(CELL_W - 4)
  b:SetScript("OnClick", function(self) Try(C_ChatInfo.PerformEmote, self.emote[1]) end)
  b:SetScript("OnEnter", ShowTooltip)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return b
end

function Emotes.Tab(index)
  local horde = Try(UnitFactionGroup, "player") == "Horde"
  for i, emote in ipairs(Emotes.TABS[index][1]) do
    if horde and emote.horde then emote = emote.horde end
    local cell = window.cells[i]
    cell.emote = emote
    cell.icon:SetTexture("Interface\\Icons\\" .. emote[2])
    cell.label:SetText(L["EMOTE_" .. emote[1]])
  end
  for i, tab in ipairs(window.tabs) do
    Try(i == index and PanelTemplates_SelectTab or PanelTemplates_DeselectTab, tab)
  end
end

local function Build()
  window = ns.Window("GFS_ChatEmotes", L.EMOTES_TITLE, "Interface\\Icons\\INV_Mask_01", 360, 310)
  window.cells, window.tabs = {}, {}
  for i = 1, 9 do window.cells[i] = Cell(i) end
  for i, tab in ipairs(Emotes.TABS) do
    local b = CreateFrame("Button", nil, window, "PanelTabButtonTemplate")
    b:SetText(L["EMOTES_" .. tab.key])
    if i == 1 then
      b:SetPoint("TOPLEFT", window, "BOTTOMLEFT", 8, 2)
    else
      b:SetPoint("LEFT", window.tabs[i - 1], "RIGHT", 1, 0)
    end
    Try(PanelTemplates_TabResize, b, 0)
    b:SetScript("OnClick", function() Emotes.Tab(i) end)
    window.tabs[i] = b
  end
  Emotes.Tab(FIRST_TAB)
  Emotes.window = window
end

function Emotes.Toggle()
  if not window then Build() end
  window:SetShown(not window:IsShown())
end
