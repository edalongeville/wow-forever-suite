-- The item buttons: one per real bank slot (bag, slot), made from the game's own bag item button so
-- clicking, dragging, tooltips, linking and splitting behave as in the game. Placed by View.lua.
local _, ns = ...
local UI, K, TEX, Try = ns.UI, ns.K, ns.TEX, ns.Try

local buttons, holders = {}, {}

-- The game's button finds its bag from its parent's ID: each bag has a holder frame with that ID.
local function Holder(bag)
  local h = holders[bag]
  if not h then
    h = CreateFrame("Frame", nil, UI.child)
    h:SetID(bag)
    h:SetSize(1, 1)
    h:SetPoint("TOPLEFT")
    holders[bag] = h
  end
  return h
end

local function NewButton(bag, slot)
  local b = CreateFrame("ItemButton", nil, Holder(bag), "ContainerFrameItemButtonTemplate")
  b:SetID(slot)
  -- Never set b.bagID: the game's button returns it from GetBagID(), and a value written by an
  -- addon taints the protected C_Container.UseContainerItem call of a right-click (the click is
  -- then refused). Without it, the button takes its bag from the holder's ID. Ours: gfsBag.
  b.gfsBag = bag
  b:SetSize(K.BASE, K.BASE)

  -- shown only while a refundable item is held over the account bank: the click must go through the
  -- game's question, which its bag button does not ask here
  local shield = CreateFrame("Button", nil, b)
  shield:SetAllPoints(b)
  shield:SetFrameLevel(b:GetFrameLevel() + 10)
  shield:RegisterForClicks("LeftButtonUp")
  shield:SetHighlightTexture(TEX.HIGHLIGHT, "ADD")
  local function place() ns.PlaceCursorItemIn(UI.bankType, bag, slot) end
  shield:SetScript("OnClick", place)
  shield:SetScript("OnReceiveDrag", place)
  shield:Hide()
  b.gfsShield = shield
  b:Hide() -- placed and shown by the layout
  return b
end

local function Key(bag, slot) return bag * 1000 + slot end

function UI.Button(bag, slot)
  return buttons[Key(bag, slot)]
end

-- Makes the button of every slot of the bank. A button made during combat is not initialised
-- properly by the game (its right-click then fails with "action blocked"), so none is made then.
-- Returns whether every slot has its button.
function UI.MakeButtons(bankType)
  for _, bag in ipairs(ns.BankBags(bankType)) do
    for slot = 1, ns.NumSlots(bag) do
      local key = Key(bag, slot)
      if not buttons[key] then
        if ns.InCombat() then return false end
        buttons[key] = NewButton(bag, slot)
      end
    end
  end
  return true
end

-- Every button made so far (shown or not).
function UI.Buttons() return buttons end

-- The parts of the game's button that glow on an item it marks "new": not shown here.
local NEW_ITEM_PARTS = { "NewItemTexture", "BattlepayItemTexture" }
local NEW_ITEM_ANIMS = { "newitemglowAnim", "flashAnim" }
local function HideNewItemGlow(b)
  for _, key in ipairs(NEW_ITEM_PARTS) do
    if b[key] then b[key]:Hide() end
  end
  for _, key in ipairs(NEW_ITEM_ANIMS) do
    if b[key] then b[key]:Stop() end
  end
end

-- Shows what the slot holds now: icon, count, quality, quest mark, cooldown, search marks. shield:
-- a refundable item is held over the account bank.
function UI.UpdateButton(b, shield)
  local bag, slot = b.gfsBag, b:GetID()
  local info = ns.ItemInfo(bag, slot)
  b.gfsShield:SetShown(shield)
  Try(SetItemButtonTexture, b, info and info.iconFileID or TEX.EMPTY_SLOT)
  Try(SetItemButtonCount, b, info and info.stackCount or 0)
  Try(SetItemButtonDesaturated, b, info and info.isLocked)
  Try(SetItemButtonQuality, b, info and info.quality, info and info.hyperlink)
  Try(b.SetMatchesSearch, b, not (info and info.isFiltered))

  local quest = b.IconQuestTexture
  if quest then
    local isQuest, questID, active
    if info then isQuest, questID, active = ns.QuestInfo(bag, slot) end
    if questID and not active then
      quest:SetTexture(TEXTURE_ITEM_QUEST_BANG or TEX.QUEST_BANG)
    else
      quest:SetTexture(TEXTURE_ITEM_QUEST_BORDER or TEX.QUEST_BORDER)
    end
    quest:SetShown((isQuest or questID) and true or false)
  end

  HideNewItemGlow(b)

  if b.Cooldown then
    if info then
      local start, duration, enable = Try(C_Container.GetContainerItemCooldown, bag, slot)
      Try(CooldownFrame_Set, b.Cooldown, start or 0, duration or 0, enable)
    else
      b.Cooldown:Hide()
    end
  end
end

-- The mouse is over a bank bag at the bottom of the window: its slots glow, as in the game's list.
function UI:HighlightBag(bag, on)
  for _, b in pairs(buttons) do
    if b.BagIndicator then b.BagIndicator:SetShown((on and b.gfsBag == bag) and true or false) end
  end
end
