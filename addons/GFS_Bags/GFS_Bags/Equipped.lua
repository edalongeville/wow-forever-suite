-- The equipped bags: their tab, with one button per bag slot of the character (the backpack, which
-- cannot be changed, left out), and the game's own bar of bags, put away since the tab replaces it.
--
-- The buttons are plain item buttons, not the game's bag slot buttons: those enter themselves in a list
-- of the game's, which would then be the addon's to answer for ("taint").
local _, ns = ...
local L, UI, K, TEX = ns.L, ns.UI, ns.K, ns.TEX
local Try = ns.Try

local Equipped = {}
ns.Equipped = Equipped

local buttons = {}

-- The bag's slot among what the character wears.
local function InventoryID(bag)
  return Try(ns.Container("ContainerIDToInventoryID"), bag)
end

local function Texture(bag)
  return Try(GetInventoryItemTexture, "player", InventoryID(bag))
end

-- "free / total" slots of the bag
local function Room(bag)
  return L["Free: %d/%d"]:format(ns.NumFreeSlots(bag), ns.NumSlots(bag))
end

------------------------------------------------------------------------------------------------
-- The buttons

-- Holding an item: the same call as the game's bar, so a bag is equipped and another item goes in the bag.
local function Drop(self)
  if not ns.HoldingItem() then return false end
  if ns.InCombat() then
    ns.ShowError(L["Not possible in combat."]) -- the item stays on the cursor
  else
    Try(PutItemInBag, InventoryID(self.fbBag))
  end
  return true
end

local function PickUp(self)
  if not Texture(self.fbBag) then return end
  if ns.InCombat() then return ns.ShowError(L["Not possible in combat."]) end
  Try(PickupBagFromSlot, InventoryID(self.fbBag))
end

local function Click(self)
  local link = Try(GetInventoryItemLink, "player", InventoryID(self.fbBag))
  if link and IsModifiedClick and IsModifiedClick() and HandleModifiedItemClick then
    HandleModifiedItemClick(link)
  elseif not Drop(self) then
    PickUp(self)
  end
end

local function ShowTooltip(self)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  if Texture(self.fbBag) then
    Try(GameTooltip.SetInventoryItem, GameTooltip, "player", InventoryID(self.fbBag))
    GameTooltip:AddLine(Room(self.fbBag), 1, 1, 1)
  else
    GameTooltip:SetText(self.fbBag == ns.REAGENT_BAG and EQUIP_CONTAINER_REAGENT or EQUIP_CONTAINER)
  end
  GameTooltip:Show()
end

-- Icon, quality, number of free slots; grey while the bag is held.
local function Refresh(self)
  local id, texture = InventoryID(self.fbBag), Texture(self.fbBag)
  Try(SetItemButtonTexture, self, texture or TEX.EMPTY_BAG)
  Try(SetItemButtonDesaturated, self, texture and Try(IsInventoryItemLocked, id) or false)
  Try(SetItemButtonQuality, self, texture and Try(GetInventoryItemQuality, "player", id),
    texture and Try(GetInventoryItemLink, "player", id))
  self.free:SetText(texture and tostring(ns.NumFreeSlots(self.fbBag)) or "")
end

function Equipped.Button(bag)
  local b = buttons[bag]
  if b then return b end
  local name, ok = "GFS_BagsEquipped" .. bag
  ok, b = pcall(CreateFrame, "ItemButton", name, UI.child)
  if not ok or not b then b = CreateFrame("Button", name, UI.child, "ItemButtonTemplate") end
  b.fbBag, b.fbRefresh = bag, Refresh
  b:SetSize(K.BASE, K.BASE)
  b.free = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
  b.free:SetPoint("BOTTOMRIGHT", -3, 2)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:RegisterForDrag("LeftButton")
  b:SetScript("OnClick", Click)
  b:SetScript("OnDragStart", PickUp)
  b:SetScript("OnReceiveDrag", Drop)
  b:SetScript("OnEnter", ShowTooltip)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  b:Hide() -- placed and shown by the layout
  buttons[bag] = b
  return b
end

function Equipped.Buttons() return buttons end

------------------------------------------------------------------------------------------------
-- The tab: one category, laid out like the others

function Equipped.Count()
  local n = 0
  for _, bag in ipairs(ns.BAGS) do
    if bag ~= 0 and Texture(bag) then n = n + 1 end
  end
  return n
end

function Equipped.Category()
  local slots = {}
  for _, bag in ipairs(ns.BAGS) do
    if bag ~= 0 then slots[#slots + 1] = { equipped = bag } end
  end
  return { key = "equipped", title = L["Equipped bags"], total = Equipped.Count(), slots = slots }
end

------------------------------------------------------------------------------------------------
-- The game's bar of bags. Made see-through and deaf to the mouse, never hidden: Hide would run the
-- game's layout code from the addon. The Edit Mode of the game shows it.

local BAR = { "MainMenuBarBackpackButton", "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot",
  "CharacterBag3Slot", "CharacterReagentBag0Slot", "KeyRingButton", "BagBarExpandToggle" }

local editing, away = false, false

function Equipped.UpdateBar()
  local bar = _G.BagsBar
  if not bar then return end
  local hide = ns.db.settings.hideBar and not editing
  if hide == away then return end
  away = hide
  bar:SetAlpha(hide and 0 or 1)
  for _, name in ipairs(BAR) do
    if _G[name] then Try(_G[name].EnableMouse, _G[name], not hide) end
  end
end

function Equipped.WatchBar()
  for event, on in pairs({ ["EditMode.Enter"] = true, ["EditMode.Exit"] = false }) do
    Try(function()
      EventRegistry:RegisterCallback(event, function()
        editing = on
        Equipped.UpdateBar()
      end, Equipped)
    end)
  end
  Equipped.UpdateBar()
end
