-- Pure logic (no WoW API): which category each bag slot goes to, and the order of the
-- categories and of the items inside them. Unit-tested in spec/categories_spec.lua.
local _, ns = ...
local L = ns.L

local C = {}
ns.Categories = C

-- Item class IDs (Enum.ItemClass), fixed numbers so this file runs without the game.
local CLASS = {
  Consumable = 0, Container = 1, Weapon = 2, Armor = 4, Reagent = 5, Projectile = 6,
  Tradegoods = 7, Recipe = 9, Quiver = 11, Questitem = 12, Key = 13, Miscellaneous = 15,
}
C.CLASS = CLASS

-- Item categories, in display order (each tab shows its own, in this order). Then the trash, the
-- special bags (free slots only) and the empty slots of the normal bags, always last.
C.ORDER = {
  "locked", "locked_materials", "locked_quests", "quest_usable", "quest_start", "quest",
  "gear_bound", "gear_crafted", "gear_tradable", "consumables", "materials", "ammo", "other", "keyring",
}

C.TITLES = {
  locked = L["Locked"],
  locked_materials = L["Locked"],
  locked_quests = L["Locked"],
  quest_usable = L["Usable quest items"],
  quest_start = L["Quest starters"],
  quest = L["Quest items"],
  gear_bound = L["Bound gear"],
  gear_crafted = L["Made by me"],
  gear_tradable = L["Tradable gear"],
  consumables = L["Consumables"],
  materials = L["Materials"],
  ammo = L["Ammunition"],
  other = L["Other"],
  trash = L["Trash"],
  empty = L["Empty slots"],
  keyring = L["Keyring"],
}

-- Tabs (fixed): quest items, materials (with the special bags' free slots), and everything else.
-- Locked items go to the tab of their own category, in a Locked category shown first there.
-- Categories whose title line shows the total vendor sell price: what can be sold. Not the locked
-- items (kept on purpose), the quest items, the keyring, the special bags' free slots, nor the
-- empty slots.
C.VALUED = {
  gear_bound = true, gear_crafted = true, gear_tradable = true, consumables = true, materials = true, ammo = true,
  other = true, trash = true,
}

C.TABS = { "bags", "materials", "quests", "keyring" }
local TAB_OF = {
  quest_usable = "quests", quest_start = "quests", quest = "quests", locked_quests = "quests",
  materials = "materials", locked_materials = "materials",
  keyring = "keyring",
}
function C.TabOf(cat)
  if cat.special then return "materials" end
  if cat.key and cat.key:find("^materials:") then return "materials" end -- a material subcategory
  return TAB_OF[cat.key] or "bags"
end

-- Equip locations that do not make an item gear.
local NOT_WORN = {
  [""] = true, INVTYPE_NON_EQUIP = true, INVTYPE_NON_EQUIP_IGNORE = true,
  INVTYPE_BAG = true, INVTYPE_QUIVER = true, INVTYPE_AMMO = true,
}

-- Gear: a weapon or armour, or anything worn in an equipment slot. The second test matters: the
-- game does not give every trinket the Armor class.
function C.IsGear(item)
  if item.classID == CLASS.Weapon or item.classID == CLASS.Armor then return true end
  return item.equipLoc ~= nil and not NOT_WORN[item.equipLoc]
end

-- The category of an item, whatever bag it is in. First match wins:
-- locked (in the Locked category of the tab its own category belongs to) > usable quest item (has
-- a "Use:" effect, never gear) > quest starter (starts a quest not taken yet) > quest > trash (grey, gear
-- included) > ammo > gear (bound, made by the character, tradable) > materials > consumables > other.
-- ignoreLock: the category the item would have if it were not locked.
function C.Classify(item, ignoreLock)
  local class = item.classID
  if item.locked and not ignoreLock then
    -- locked items are grouped first in the tab their own category belongs to
    local tab = C.TabOf({ key = C.Classify(item, true) })
    return tab == "bags" and "locked" or ("locked_" .. tab)
  end
  -- Weapons and armour stay gear even with a "Use:" effect or the game's quest mark; only one
  -- that starts a quest not taken yet goes with the quest starters.
  local gear = C.IsGear(item)
  local questItem = not gear and (item.isQuest or class == CLASS.Questitem)
  if questItem and item.usable then return "quest_usable" end
  if item.startsQuest then return "quest_start" end
  if questItem then return "quest" end
  if item.quality == 0 then return "trash" end
  if class == CLASS.Projectile then return "ammo" end
  if gear then
    if item.isBound then return "gear_bound" end
    return item.craftedByMe and "gear_crafted" or "gear_tradable"
  end
  if class == CLASS.Tradegoods or item.isCraftingReagent then return "materials" end
  if class == CLASS.Consumable or class == CLASS.Reagent then return "consumables" end
  return "other"
end

-- The items every player wants at the start of a category, whatever their quality: the
-- hearthstone, the sleeping bag, the fishing poles, then the profession tools. Item IDs, except the
-- fishing poles, known by their weapon subclass.
local FISHING_POLE = 20 -- Enum.ItemWeaponSubclass.Fishingpole
local RANK_BY_ID = {
  [6948] = 1, -- Hearthstone
  [211527] = 2, -- Cozy Sleeping Bag
}
for _, id in ipairs({
  2901, -- Mining Pick
  5956, -- Blacksmith Hammer
  7005, -- Skinning Knife
  4471, -- Flint and Tinder
  6219, -- Arclight Spanner
  10498, -- Gyromatic Micro-Adjustor
  6218, 6339, 11130, 11145, 16207, -- runed enchanting rods
  9149, -- Philosopher's Stone
  15846, -- Salt Shaker
}) do
  RANK_BY_ID[id] = 4
end

-- 1 hearthstone, 2 sleeping bag, 3 fishing pole, 4 profession tool, 5 the rest.
function C.Rank(item)
  local rank = item.itemID and RANK_BY_ID[item.itemID]
  if rank then return rank end
  if item.classID == CLASS.Weapon and item.subclassID == FISHING_POLE then return 3 end
  return 5
end

-- Item order inside a category: priority items (C.Rank), then quality (best first), type (class, subclass), item level
-- (highest first), name, stack size (biggest first), then the bag and slot so the order is stable.
function C.Compare(a, b)
  local ia, ib = a.item, b.item
  if ia and not ib then return true end -- items before empty slots (special bags)
  if ib and not ia then return false end
  if ia then
    local ra, rb = C.Rank(ia), C.Rank(ib)
    if ra ~= rb then return ra < rb end
    local qa, qb = ia.quality or -1, ib.quality or -1
    if qa ~= qb then return qa > qb end
    local ca, cb = ia.classID or 99, ib.classID or 99
    if ca ~= cb then return ca < cb end
    local sa, sb = ia.subclassID or 99, ib.subclassID or 99
    if sa ~= sb then return sa < sb end
    local la, lb = ia.ilvl or 0, ib.ilvl or 0
    if la ~= lb then return la > lb end
    local na, nb = ia.name or "", ib.name or ""
    if na ~= nb then return na < nb end
    local ka, kb = ia.count or 1, ib.count or 1
    if ka ~= kb then return ka > kb end
  end
  if a.bag ~= b.bag then return a.bag < b.bag end
  return a.slot < b.slot
end

-- The materials tab is sorted by name: materials are looked up by name, not by quality.
C.BY_NAME = { materials = true, locked_materials = true }

function C.CompareByName(a, b)
  local ia, ib = a.item, b.item
  if ia and not ib then return true end
  if ib and not ia then return false end
  if ia then
    local ra, rb = C.Rank(ia), C.Rank(ib)
    if ra ~= rb then return ra < rb end
    local na, nb = (ia.name or ""):lower(), (ib.name or ""):lower()
    if na ~= nb then return na < nb end
    local ka, kb = ia.count or 1, ib.count or 1
    if ka ~= kb then return ka > kb end
  end
  if a.bag ~= b.bag then return a.bag < b.bag end
  return a.slot < b.slot
end

-- A quiver (family bit 1, arrows) or an ammo pouch (bit 2, bullets): its free slots are shown in
-- the Ammunition category, after the ammo, so a hunter sees how many slots to refill.
function C.IsAmmoBag(family)
  family = family or 0
  return family > 0 and family % 4 ~= 0
end

-- The subcategory of a material: one per item class and subclass (Meat, Leather, Herb, Cloth...),
-- titled with the game's own name for the subclass, read at run time so it is in the client's
-- language. An item whose subclass or its name is not known goes to the plain "materials" group.
-- Returns key, title (title nil for the plain group).
function C.MaterialGroup(item)
  local name = item.subTypeName
  if type(name) == "string" and name ~= "" and item.classID and item.subclassID then
    return "materials:" .. item.classID .. ":" .. item.subclassID, name
  end
  return "materials", nil
end

-- Builds the categories to show.
--   bags:  ordered list of { bag = id, size = n, family = 0 for a normal bag, name = "..." }
--   slots: list of { bag = id, slot = n, item = nil (empty) or {
--            itemID, link, count, quality, classID, subclassID, subTypeName, ilvl, name, sellPrice,
--            isBound, craftedByMe, isQuest, startsQuest, usable, locked } }
-- Returns the ordered list of { key, title, special, slots = { slot records }, total, value }.
-- Every item goes to its category, whatever bag it is in. The materials are split by item subclass
-- (see C.MaterialGroup): a subclass holding a single slot is merged into the plain Materials
-- category, titled "Other" when at least one subclass category exists. A special bag (family ~= 0: herb bag,
-- quiver, reagent bag…) gets a category holding only its free slots, titled with its total
-- number of slots (`total`, free or not); special bags of the same name share one category.
-- Categories without a slot are left out, a full special bag's included.
-- `value` is the total vendor sell price (stacks counted) of the categories in C.VALUED.
function C.Build(bags, slots)
  local special, specialOf, keyBag, ammoBag = {}, {}, nil, {}
  for _, b in ipairs(bags) do
    if b.keyring then
      keyBag = b.bag -- the keyring is its own category: its items and its free slots
    elseif C.IsAmmoBag(b.family) then
      ammoBag[b.bag] = true
    elseif (b.family or 0) ~= 0 then
      local name = b.name or L["Special bag"]
      local key = "bag:" .. name
      local g = specialOf[key]
      if not g then
        g = { key = key, title = name, special = true, slots = {}, total = 0 }
        specialOf[key] = g
        special[#special + 1] = g
      end
      g.total = g.total + (b.size or 0)
      specialOf[b.bag] = g
    end
  end

  local groups = {}
  local function add(key, title, rec)
    local g = groups[key]
    if not g then
      g = { key = key, title = title, special = false, slots = {} }
      groups[key] = g
    end
    g.slots[#g.slots + 1] = rec
  end
  local function isSub(key) return key:find("^materials:") ~= nil end

  for _, rec in ipairs(slots) do
    if rec.bag == keyBag then
      if rec.item then add("keyring", C.TITLES.keyring, rec) end -- its free slots are not shown
    elseif rec.item then
      local key = C.Classify(rec.item)
      if key == "materials" then
        local sub, subTitle = C.MaterialGroup(rec.item)
        if subTitle then
          add(sub, subTitle, rec)
          groups[sub].sub = true
        else
          add(key, C.TITLES[key], rec)
        end
      else
        add(key, C.TITLES[key], rec)
      end
    elseif ammoBag[rec.bag] then
      add("ammo", C.TITLES.ammo, rec)
    elseif specialOf[rec.bag] then
      local g = specialOf[rec.bag]
      g.slots[#g.slots + 1] = rec
    else
      add("empty", C.TITLES.empty, rec)
    end
  end

  -- Material subclasses with a single slot go back to the plain Materials category. Moved after the
  -- loop: a table that gets a new key while pairs() walks it can give a group twice, or never.
  local subs, singles = {}, {}
  for key, g in pairs(groups) do
    if isSub(key) then
      local list = #g.slots == 1 and singles or subs
      list[#list + 1] = g
    end
  end
  for _, g in ipairs(singles) do
    add("materials", C.TITLES.materials, g.slots[1])
    groups[g.key] = nil
  end
  table.sort(subs, function(a, b)
    local ta, tb = a.title:lower(), b.title:lower()
    if ta ~= tb then return ta < tb end
    return a.key < b.key
  end)
  if #subs > 0 and groups.materials then groups.materials.title = L["Other"] end

  local out = {}
  local function emit(g)
    if not g then return end
    table.sort(g.slots, (C.BY_NAME[g.key] or g.sub) and C.CompareByName or C.Compare)
    if C.VALUED[g.key] or g.sub then
      local value = 0
      for _, rec in ipairs(g.slots) do
        if rec.item then value = value + (rec.item.sellPrice or 0) * (rec.item.count or 1) end
      end
      g.value = value
    end
    out[#out + 1] = g
  end
  for _, key in ipairs(C.ORDER) do
    if key == "materials" then
      for _, g in ipairs(subs) do emit(g) end
    end
    emit(groups[key])
  end
  emit(groups.trash)
  for _, g in ipairs(special) do
    if #g.slots > 0 then emit(g) end -- a full special bag is not shown
  end
  emit(groups.empty)
  return out
end

-- The categories of one tab, in display order.
function C.InTab(cats, tab)
  local out = {}
  for _, cat in ipairs(cats) do
    if C.TabOf(cat) == tab then out[#out + 1] = cat end
  end
  return out
end

-- Number of items (not empty slots) in a tab.
function C.TabCount(cats, tab)
  local n = 0
  for _, cat in ipairs(C.InTab(cats, tab)) do
    for _, rec in ipairs(cat.slots) do
      if rec.item then n = n + 1 end
    end
  end
  return n
end

-- "Title (n)": n is the number of slots of the category, or for a special bag its total number
-- of slots, free or not.
function C.Title(cat)
  return string.format("%s (%d)", cat.title or cat.key, cat.total or #cat.slots)
end
