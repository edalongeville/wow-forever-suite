-- The emotes window: the emotes with an animation or a voice (the two lists of the game's own menu),
-- all on one page, in two columns of text, in alphabetical order. A click does the emote,
-- on the target if there is one.
local _, ns = ...
local L, Try = ns.L, ns.Try

local Emotes = {}
ns.Emotes = Emotes

-- { emote, true when the character speaks }
Emotes.LIST = {
  { "WAVE" }, { "HELLO", true }, { "BYE", true }, { "BOW" }, { "SALUTE" }, { "THANK", true },
  { "WELCOME", true }, { "CONGRATULATE", true }, { "KNEEL" }, { "DANCE" }, { "CHICKEN" }, { "TRAIN", true },
  { "JOKE", true }, { "FLIRT", true }, { "KISS" }, { "FLEX" }, { "ROAR" }, { "LAUGH" }, { "APPLAUD" },
  { "CHEER", true }, { "CRY" }, { "BEG" }, { "SHY" }, { "RUDE" }, { "RASP", true }, { "NOD", true },
  { "NO", true }, { "SIT" }, { "SLEEP" }, { "STAND" }, { "LEAN" }, { "EAT" }, { "TALK" }, { "POINT" },
  { "FOLLOW", true }, { "WAIT", true }, { "HELPME", true }, { "INCOMING", true }, { "CHARGE", true },
  { "FLEE", true }, { "ATTACKMYTARGET", true }, { "OOM", true }, { "HEALME", true }, { "OPENFIRE", true },
  { "FORTHEALLIANCE", true, horde = { "FORTHEHORDE", true } },
}

local WIDTH, MARGIN, TOP, ROW = 340, 14, -32, 18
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

-- Lua compares bytes: without this, "À l'aide" would come after everything else.
local function SortKey(emote)
  return (L["EMOTE_" .. emote[1]]:gsub("À", "A"):gsub("É", "E"):lower())
end

local function Build()
  local horde = Try(UnitFactionGroup, "player") == "Horde"
  local list = {}
  for i, emote in ipairs(Emotes.LIST) do list[i] = horde and emote.horde or emote end
  table.sort(list, function(a, b) return SortKey(a) < SortKey(b) end)

  local perColumn = math.ceil(#list / 2)
  window = ns.Window("GFS_ChatEmotes", L.EMOTES_TITLE, nil, WIDTH, perColumn * ROW - TOP + MARGIN)
  window.rows = {}
  for i, emote in ipairs(list) do
    local column, line = math.floor((i - 1) / perColumn), (i - 1) % perColumn
    window.rows[i] = Row(emote, MARGIN + column * COLUMN, TOP - line * ROW)
  end
  Emotes.window = window
end

function Emotes.Toggle()
  if not window then Build() end
  window:SetShown(not window:IsShown())
end
