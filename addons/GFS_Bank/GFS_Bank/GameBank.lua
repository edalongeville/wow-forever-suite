-- The game's bank window (BankFrame, BankPanel): hides its slots, puts our list in their place, and
-- follows what the game does with them. Nothing is ever written on the game's frames (a value written
-- by an addon would taint their protected actions): only widget methods and hooksecurefunc.
local _, ns = ...
local UI, Try = ns.UI, ns.Try

local GameBank = {}
ns.GameBank = GameBank

local hidden = CreateFrame("Frame") -- the game's slot buttons are parked under it
hidden:Hide()

-- Our list replaces the game's slots unless the player turned it off, the game shows a message
-- instead of the slots (no bank bag bought yet, bank locked), or a slot has no button of ours yet
-- and none can be made (combat).
local function Wanted()
  local panel = _G.BankPanel
  if not ns.db.enabled or not panel:IsShown() then return nil end
  for _, prompt in ipairs({ panel.PurchasePrompt or false, panel.LockPrompt or false }) do
    if prompt and prompt:IsShown() then return nil end
  end
  local bankType = Try(panel.GetActiveBankType, panel)
  if #ns.BankBags(bankType) == 0 or not UI.MakeButtons(bankType) then return nil end
  return bankType
end

-- Run each time the game has (re)made its slots, and when what Wanted() depends on changes.
function GameBank.Sync()
  local panel, bankType = _G.BankPanel, Wanted()
  local parent = bankType and hidden or panel
  Try(function()
    for button in panel:EnumerateValidItems() do
      if button:GetParent() ~= parent then button:SetParent(parent) end
    end
  end)
  if not bankType then
    UI:Close()
  elseif UI:IsShown() and UI.bankType == bankType then
    UI:RequestUpdate(true)
  else
    UI:Open(bankType)
  end
end

function GameBank.Hook()
  local panel, searchBox = _G.BankPanel, _G.BankItemSearchBox
  if not (panel and searchBox and type(panel.GenerateItemSlotsForSelectedTab) == "function") then return end
  UI:Create(panel, searchBox)
  GameBank.hooked = true
  hooksecurefunc(panel, "GenerateItemSlotsForSelectedTab", GameBank.Sync)
  for _, name in ipairs({ "ShowLockPrompt", "ShowPurchasePrompt" }) do
    if type(panel[name]) == "function" then hooksecurefunc(panel, name, GameBank.Sync) end
  end
  if type(panel.ToggleButtonGlowForItemsOfBankBag) == "function" then
    hooksecurefunc(panel, "ToggleButtonGlowForItemsOfBankBag", function(_, bag, on) UI:HighlightBag(bag, on) end)
  end
  panel:HookScript("OnHide", function() UI:Close() end)
  searchBox:HookScript("OnTextChanged", function() UI:SearchChanged() end)
end
