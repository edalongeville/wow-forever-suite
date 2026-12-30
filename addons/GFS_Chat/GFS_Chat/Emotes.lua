-- The emotes window: the emotes with an animation or a voice (the two lists of the game's own menu),
-- all on one page, by theme, in two columns of text. A click does the emote, on the target if there is one.
local _, ns = ...
local L, Try = ns.L, ns.Try

local Emotes = {}
ns.Emotes = Emotes

-- { emote, true when the character speaks }
Emotes.GROUPS = {
  { key = "GREET", {
    { "WAVE" }, { "HELLO", true }, { "BYE", true }, { "BOW" }, { "SALUTE" }, { "THANK", true },
    { "WELCOME", true }, { "CONGRATULATE", true }, { "KNEEL" },
  } },
  { key = "FUN", {
    { "DANCE" }, { "CHICKEN" }, { "TRAIN", true }, { "JOKE", true }, { "FLIRT", true }, { "KISS" },
    { "FLEX" }, { "ROAR" }, { "LAUGH" },
  } },
  { key = "REACT", {
    { "APPLAUD" }, { "CHEER", true }, { "CRY" }, { "BEG" }, { "SHY" }, { "RUDE" }, { "RASP", true },
    { "NOD", true }, { "NO", true },
  } },
  { key = "EVERYDAY", {
    { "SIT" }, { "SLEEP" }, { "STAND" }, { "LEAN" }, { "EAT" }, { "TALK" }, { "POINT" }, { "FOLLOW", true },
    { "WAIT", true },
  } },
  { key = "COMBAT", {
    { "HELPME", true }, { "INCOMING", true }, { "CHARGE", true }, { "FLEE", true },
    { "ATTACKMYTARGET", true }, { "OOM", true }, { "HEALME", true }, { "OPENFIRE", true },
    { "FORTHEALLIANCE", true, horde = { "FORTHEHORDE", true } },
  } },
}
local LEFT_GROUPS = 3 -- the others are in the right column

local WIDTH, HEIGHT, MARGIN, TOP, ROW, GAP = 340, 540, 14, -34, 16, 8
local COLUMN = (WIDTH - 2 * MARGIN) / 2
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
  if emote[2] then GameTooltip:AddLine(L.EMOTE_VOICE, 1, 1, 1) end
  GameTooltip:Show()
end

local function Row(emote, x, y)
  local b = CreateFrame("Button", nil, window)
  b:SetSize(COLUMN, ROW)
  b:SetPoint("TOPLEFT", window, "TOPLEFT", x, y)
  b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
  b.label = b:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  b.label:SetPoint("LEFT", 8, 0)
  b.label:SetText(L["EMOTE_" .. emote[1]])
  b.emote = emote
  b:SetScript("OnClick", function(self) Try(C_ChatInfo.PerformEmote, self.emote[1]) end)
  b:SetScript("OnEnter", ShowTooltip)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return b
end

local function Build()
  window = ns.Window("GFS_ChatEmotes", L.EMOTES_TITLE, nil, WIDTH, HEIGHT)
  window.rows = {}
  local horde = Try(UnitFactionGroup, "player") == "Horde"
  local x, y = MARGIN, TOP
  for i, group in ipairs(Emotes.GROUPS) do
    if i == LEFT_GROUPS + 1 then x, y = MARGIN + COLUMN, TOP end
    local title = window:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    title:SetPoint("TOPLEFT", window, "TOPLEFT", x + 8, y)
    title:SetText(L["EMOTES_" .. group.key])
    y = y - ROW
    for _, emote in ipairs(group[1]) do
      table.insert(window.rows, Row(horde and emote.horde or emote, x, y))
      y = y - ROW
    end
    y = y - GAP
  end
  Emotes.window = window
end

function Emotes.Toggle()
  if not window then Build() end
  window:SetShown(not window:IsShown())
end
