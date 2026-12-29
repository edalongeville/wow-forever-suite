-- Reading the bank through the game API: which bags the shown bank is made of, what each slot
-- holds, free slots.
local _, ns = ...
local Try = ns.Try

-- The bags of a bank (Enum.BankType): the bank's own slots, then the bank bags, in the game's order.
function ns.BankBags(bankType)
  if bankType == nil then return {} end
  return Try(C_Bank and C_Bank.FetchPurchasedBankTabIDs, bankType) or {}
end

function ns.NumSlots(bag)
  return Try(C_Container.GetContainerNumSlots, bag) or 0
end

-- The bag's item family: 0 for a normal bag, another number for a special one (herb bag, quiver...).
local function BagFamily(bag)
  return select(2, Try(C_Container.GetContainerNumFreeSlots, bag)) or 0
end

-- { iconFileID, stackCount, isLocked, quality, isReadable, hyperlink, itemID, isBound,
--   isFiltered } or nil for an empty slot.
function ns.ItemInfo(bag, slot)
  return Try(C_Container.GetContainerItemInfo, bag, slot)
end

-- isQuestItem, questID, isActive
function ns.QuestInfo(bag, slot)
  local q = Try(C_Container.GetContainerItemQuestInfo, bag, slot)
  if q then return q.isQuestItem, q.questID, q.isActive end
end

-- The item record Categories.Build sorts, and whether the client did not have the item's data
-- yet (GET_ITEM_INFO_RECEIVED will follow).
local function BuildItem(bag, slot, info)
  local link = info.hyperlink
  local id = info.itemID or ns.ItemIDFromLink(link)
  local _, _, subTypeName, equipLoc, _, classID, subclassID = Try(C_Item.GetItemInfoInstant, id or link)
  local name, _, quality, ilvl, _, _, _, _, _, _, sellPrice, _, _, _, _, _, isReagent =
    Try(C_Item.GetItemInfo, link or id)
  local isQuest, questID, questActive = ns.QuestInfo(bag, slot)
  local q = info.quality
  if q == nil or q < 0 then q = quality end
  local item = {
    itemID = id, link = link, count = info.stackCount or 1, quality = q,
    classID = classID, subclassID = subclassID, subTypeName = subTypeName, equipLoc = equipLoc,
    name = name, ilvl = ilvl, sellPrice = sellPrice or 0,
    -- the "Crafting Reagent" mark of the tooltip (a Light Feather is class Reagent, not Trade Goods)
    isCraftingReagent = isReagent and true or false,
    isBound = info.isBound and true or false,
    isQuest = (isQuest or questID) and true or false,
    -- starts a quest the character has not accepted yet (the "!" on the icon)
    startsQuest = (questID ~= nil and questID ~= 0 and not questActive) and true or false,
    -- has a "Use:" effect (the game gives the item a spell)
    usable = Try(C_Item.GetItemSpell, link or id) ~= nil,
  }
  -- reading a tooltip is not free: only for gear that could go to "Made by me"
  if not item.isBound and ns.Categories.IsGear(item) then
    item.craftedByMe = ns.CraftedByMe(bag, slot)
  end
  return item, name == nil
end

-- Reads every bag of the bank. Returns bags, slots (see Categories.Build) and whether some item
-- was not in the client's cache yet.
function ns.Collect(bankType)
  local bags, slots, pending = {}, {}, false
  for _, bag in ipairs(ns.BankBags(bankType)) do
    local size = ns.NumSlots(bag)
    if size > 0 then
      bags[#bags + 1] = { bag = bag, size = size, family = BagFamily(bag), name = Try(C_Container.GetBagName, bag) }
      for slot = 1, size do
        local info = ns.ItemInfo(bag, slot)
        local item
        if info and (info.itemID or info.hyperlink) then
          local missing
          item, missing = BuildItem(bag, slot, info)
          pending = pending or missing
        end
        slots[#slots + 1] = { bag = bag, slot = slot, item = item }
      end
    end
  end
  return bags, slots, pending
end

-- The first free slot: the normal bags first, then the special ones (the game refuses an item that
-- does not fit there). nil when the bank is full.
local function FirstFreeSlot(bankType)
  local special
  for _, bag in ipairs(ns.BankBags(bankType)) do
    local isSpecial = BagFamily(bag) ~= 0
    for slot = 1, ns.NumSlots(bag) do
      if not ns.ItemInfo(bag, slot) then
        if not isSpecial then return bag, slot end
        special = special or { bag, slot }
      end
    end
  end
  if special then return special[1], special[2] end
end

-- An item (not a spell, money...) is on the cursor.
function ns.HoldingItem()
  return GetCursorInfo ~= nil and GetCursorInfo() == "item"
end

-- The held item could still be refunded, and putting it in the account bank ends that: the game asks
-- first in its own bank window. Returns the item's location then.
function ns.HeldRefundable(bankType)
  if not (Enum.BankType and bankType == Enum.BankType.Account) then return nil end
  local held = Try(C_Cursor and C_Cursor.GetCursorItem)
  return held and Try(C_Item.CanBeRefunded, held) and held or nil
end

-- Puts the held item in a slot, with the game's own question about a refundable item.
function ns.PlaceCursorItemIn(bankType, bag, slot)
  local held = ns.HeldRefundable(bankType)
  if held then
    StaticPopup_Show("ACCOUNT_BANK_DEPOSIT_NO_REFUND_CONFIRM", nil, nil, {
      itemToDeposit = Item:CreateFromItemGUID(C_Item.GetItemGUID(held)),
      targetItemLocation = ItemLocation:CreateFromBagAndSlot(bag, slot),
    })
  else
    Try(C_Container.PickupContainerItem, bag, slot)
  end
end

-- Drop anywhere: puts the held item in the first free slot. Returns true when an item was on the
-- cursor (placed, or not possible: an error is shown and it stays on the cursor).
function ns.PlaceCursorItem(bankType)
  if not ns.HoldingItem() then return false end
  if ns.InCombat() then
    ns.ShowError(ns.L.NOT_IN_COMBAT)
    return true
  end
  local bag, slot = FirstFreeSlot(bankType)
  if bag then
    ns.PlaceCursorItemIn(bankType, bag, slot)
  else
    ns.ShowError(ns.L.NO_FREE_SLOT)
  end
  return true
end
