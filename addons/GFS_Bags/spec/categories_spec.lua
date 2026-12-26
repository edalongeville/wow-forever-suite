local function load()
  _G.GetLocale = function() return "enUS" end
  local ns = {}
  assert(loadfile("GFS_Bags/Locales.lua"))("GFS_Bags", ns)
  assert(loadfile("GFS_Bags/Categories.lua"))("GFS_Bags", ns)
  return ns.Categories
end

describe("Categories.Classify", function()
  local C = load()
  local CL = C.CLASS

  it("puts quest starters before the other quest items, and locked items before both", function()
    assert.equal("quest_start", C.Classify({ classID = CL.Miscellaneous, isQuest = true, startsQuest = true, quality = 1 }))
    assert.equal("quest_start", C.Classify({ classID = CL.Questitem, startsQuest = true, quality = 0 }))
    assert.equal("locked_quests", C.Classify({ classID = CL.Questitem, startsQuest = true, locked = true }))
    assert.equal("locked_materials", C.Classify({ classID = CL.Tradegoods, quality = 1, locked = true }))
    assert.equal("locked", C.Classify({ classID = CL.Weapon, quality = 2, locked = true }))
  end)

  it("puts usable quest items in their own category, after locked items only", function()
    assert.equal("quest_usable", C.Classify({ classID = CL.Questitem, usable = true, quality = 1 }))
    assert.equal("quest_usable", C.Classify({ classID = CL.Miscellaneous, isQuest = true, usable = true, startsQuest = true }))
    assert.equal("consumables", C.Classify({ classID = CL.Consumable, usable = true, quality = 1 })) -- not a quest item
    assert.equal("quest", C.Classify({ classID = CL.Questitem, usable = false, quality = 1 }))
    assert.equal("locked_quests", C.Classify({ classID = CL.Questitem, usable = true, locked = true }))
  end)

  it("keeps weapons and armour as gear, whatever the quest mark or Use: effect", function()
    assert.equal("gear_bound", C.Classify({ classID = CL.Armor, isQuest = true, usable = true, isBound = true, quality = 2 }))
    assert.equal("gear_tradable", C.Classify({ classID = CL.Weapon, isQuest = true, quality = 1 }))
    assert.equal("locked", C.Classify({ classID = CL.Armor, isQuest = true, usable = true, locked = true, quality = 2 }))
    assert.equal("quest_start", C.Classify({ classID = CL.Weapon, isQuest = true, startsQuest = true, quality = 2 }))
  end)

  it("treats anything worn in an equipment slot as gear, whatever its item class", function()
    local ring = { classID = CL.Questitem, equipLoc = "INVTYPE_TRINKET", isQuest = true, usable = true, isBound = true, quality = 2 }
    assert.equal("gear_bound", C.Classify(ring))
    assert.equal("quest_usable", C.Classify({ classID = CL.Questitem, equipLoc = "INVTYPE_NON_EQUIP_IGNORE", usable = true, quality = 1 }))
    assert.equal("quest", C.Classify({ classID = CL.Questitem, equipLoc = "", quality = 1 }))
  end)

  it("puts quest items first, even grey ones", function()
    assert.equal("quest", C.Classify({ classID = CL.Questitem, quality = 1 }))
    assert.equal("quest", C.Classify({ classID = CL.Miscellaneous, isQuest = true, quality = 0 }))
  end)

  it("treats every grey item as trash, gear included", function()
    assert.equal("trash", C.Classify({ classID = CL.Armor, quality = 0, isBound = true }))
    assert.equal("trash", C.Classify({ classID = CL.Miscellaneous, quality = 0 }))
  end)

  it("splits gear by soulbound state (an unbound BoE is tradable)", function()
    assert.equal("gear_bound", C.Classify({ classID = CL.Weapon, quality = 2, isBound = true }))
    assert.equal("gear_tradable", C.Classify({ classID = CL.Armor, quality = 2, isBound = false }))
  end)

  it("sorts the other classes", function()
    assert.equal("ammo", C.Classify({ classID = CL.Projectile, quality = 1 }))
    assert.equal("materials", C.Classify({ classID = CL.Tradegoods, quality = 1 }))
    assert.equal("consumables", C.Classify({ classID = CL.Consumable, quality = 1 }))
    assert.equal("consumables", C.Classify({ classID = CL.Reagent, quality = 1 }))
    -- a reagent of class Reagent that the tooltip calls a crafting reagent (Light Feather)
    assert.equal("materials", C.Classify({ classID = CL.Reagent, quality = 1, isCraftingReagent = true }))
    assert.equal("other", C.Classify({ classID = CL.Recipe, quality = 1 }))
    assert.equal("other", C.Classify({ quality = 1 })) -- not cached yet
  end)
end)

describe("Categories.Build", function()
  local C = load()
  local CL = C.CLASS
  local function item(t) return t end

  local bags = {
    { bag = 0, size = 4, family = 0 },
    { bag = 1, size = 3, family = 32, name = "Herb Bag" },
    { bag = 2, size = 2, family = 32, name = "Herb Bag" },
    { bag = 3, size = 2, family = 0, name = "Bag" },
  }
  local slots = {
    { bag = 0, slot = 1, item = item({ classID = CL.Armor, quality = 0, sellPrice = 15, count = 1 }) },
    { bag = 0, slot = 2, item = item({ classID = CL.Miscellaneous, quality = 0, sellPrice = 5, count = 3 }) },
    { bag = 0, slot = 3 },
    { bag = 0, slot = 4, item = item({ classID = CL.Weapon, quality = 3, isBound = true }) },
    { bag = 1, slot = 1 },
    { bag = 1, slot = 2, item = item({ classID = CL.Tradegoods, quality = 1, name = "Peacebloom" }) },
    { bag = 1, slot = 3 },
    { bag = 2, slot = 1 },
    { bag = 2, slot = 2 },
    { bag = 3, slot = 1 },
    { bag = 3, slot = 2, item = item({ classID = CL.Consumable, quality = 1 }) },
  }

  local cats = C.Build(bags, slots)
  local keys = {}
  for i, c in ipairs(cats) do keys[i] = c.key end

  it("orders categories: items, trash, special bags, then the empty slots", function()
    assert.same({ "gear_bound", "consumables", "materials", "trash", "bag:Herb Bag", "empty" }, keys)
  end)

  it("puts items of a special bag in their own category", function()
    assert.equal("Peacebloom", cats[3].slots[1].item.name)
    assert.equal(1, cats[3].slots[1].bag)
  end)

  it("gives a special bag only its free slots, titled with its total slots (same-name bags merged)", function()
    local herb = cats[5]
    assert.equal("Herb Bag", herb.title)
    assert.equal(4, #herb.slots)
    for _, rec in ipairs(herb.slots) do assert.is_nil(rec.item) end
    assert.equal(5, herb.total)
    assert.equal("Herb Bag (5)", C.Title(herb))
  end)

  it("shows the sell value of the sellable categories only", function()
    local cs = C.Build({ { bag = 0, size = 4, family = 0 } }, {
      { bag = 0, slot = 1, item = { itemID = 1, quality = 1, classID = 7, count = 4, sellPrice = 10 } }, -- materials
      { bag = 0, slot = 2, item = { itemID = 2, quality = 2, classID = 2, isBound = false, count = 1, sellPrice = 50 } }, -- gear
      { bag = 0, slot = 3, item = { itemID = 3, quality = 1, isQuest = true, count = 1, sellPrice = 99 } }, -- quest
      { bag = 0, slot = 4 },
    })
    local byKey = {}
    for _, c in ipairs(cs) do byKey[c.key] = c end
    assert.equal(40, byKey.materials.value)
    assert.equal(50, byKey.gear_tradable.value)
    assert.is_nil(byKey.quest.value)
    assert.is_nil(byKey.empty.value)
  end)

  it("sums the trash sell value, stacks counted", function()
    assert.equal(15 + 5 * 3, cats[4].value)
    assert.equal("Trash (2)", C.Title(cats[4]))
  end)

  it("puts the normal bags' empty slots in the last category", function()
    assert.equal(2, #cats[6].slots)
  end)

  it("leaves out a full special bag", function()
    local full = C.Build({ { bag = 0, size = 1, family = 0 }, { bag = 1, size = 1, family = 8, name = "Quiver" } }, {
      { bag = 0, slot = 1, item = { classID = CL.Consumable, quality = 1 } },
      { bag = 1, slot = 1, item = { classID = CL.Projectile, quality = 1 } },
    })
    local k = {}
    for i, c in ipairs(full) do k[i] = c.key end
    assert.same({ "consumables", "ammo" }, k)
  end)

  it("puts the free slots of a quiver or ammo pouch in Ammunition, after the ammo", function()
    local ac = C.Build({
      { bag = 0, size = 2, family = 0 },
      { bag = 1, size = 3, family = 1, name = "Quiver" },
      { bag = 2, size = 1, family = 2, name = "Ammo Pouch" },
    }, {
      { bag = 0, slot = 1, item = { classID = CL.Projectile, quality = 1, count = 200, sellPrice = 1 } },
      { bag = 0, slot = 2 },
      { bag = 1, slot = 1 },
      { bag = 1, slot = 2, item = { classID = CL.Projectile, quality = 1, count = 200, sellPrice = 1 } },
      { bag = 1, slot = 3 },
      { bag = 2, slot = 1 },
    })
    local k = {}
    for i, c in ipairs(ac) do k[i] = c.key end
    assert.same({ "ammo", "empty" }, k) -- no Quiver / Ammo Pouch category
    local ammo = ac[1]
    assert.equal("Ammunition (5)", C.Title(ammo))
    assert.is_truthy(ammo.slots[1].item)
    assert.is_truthy(ammo.slots[2].item)
    assert.is_nil(ammo.slots[3].item)
    assert.equal(400, ammo.value)
    assert.equal(1, #ac[2].slots) -- the normal bag's free slot stays in Empty slots
    assert.is_false(C.IsAmmoBag(-1)) -- the reagent bag
    assert.is_false(C.IsAmmoBag(32))
  end)

  it("sorts the materials tab by name", function()
    local mc = C.Build({ { bag = 0, size = 3, family = 0 } }, {
      { bag = 0, slot = 1, item = { classID = CL.Tradegoods, quality = 2, name = "Silk Cloth" } },
      { bag = 0, slot = 2, item = { classID = CL.Tradegoods, quality = 1, name = "copper Bar" } },
      { bag = 0, slot = 3, item = { classID = CL.Tradegoods, quality = 3, name = "Light Feather" } },
    })
    local names = {}
    for i, rec in ipairs(mc[1].slots) do names[i] = rec.item.name end
    assert.same({ "copper Bar", "Light Feather", "Silk Cloth" }, names)
  end)

  describe("material subcategories", function()
    local function mat(name, sub, subName, extra)
      local it = { classID = CL.Tradegoods, subclassID = sub, subTypeName = subName, quality = 1, name = name,
                   sellPrice = 10, count = 1 }
      for k, v in pairs(extra or {}) do it[k] = v end
      return it
    end
    local function build(items)
      local recs = {}
      for i, it in ipairs(items) do recs[i] = { bag = 0, slot = i, item = it } end
      return C.Build({ { bag = 0, size = #items, family = 0 } }, recs)
    end
    local function keysOf(list)
      local out = {}
      for i, c in ipairs(list) do out[i] = c.key end
      return out
    end

    it("splits the materials by subclass, titled with the game's name, ordered by title", function()
      local res = build({
        mat("Light Leather", 6, "Leather"), mat("Ruined Leather Scraps", 6, "Leather"),
        mat("Raw Bass", 8, "Meat"), mat("Tough Jerky", 8, "Meat"), mat("Silk Cloth", 5, "Cloth"),
        mat("Wool Cloth", 5, "Cloth"),
      })
      assert.same({ "materials:7:5", "materials:7:6", "materials:7:8" }, keysOf(res))
      assert.same({ "Cloth (2)", "Leather (2)", "Meat (2)" }, { C.Title(res[1]), C.Title(res[2]), C.Title(res[3]) })
    end)

    it("merges a one-slot subclass into Other, shown last", function()
      local res = build({
        mat("Raw Bass", 8, "Meat"), mat("Tough Jerky", 8, "Meat"), mat("Rough Stone", 7, "Metal & Stone"),
      })
      assert.same({ "materials:7:8", "materials" }, keysOf(res))
      assert.equal("Other (1)", C.Title(res[2]))
      assert.equal("Rough Stone", res[2].slots[1].item.name)
    end)

    it("keeps the title Materials when nothing is split", function()
      local res = build({ mat("Raw Bass", 8, "Meat"), mat("Rough Stone", 7, "Metal & Stone") })
      assert.same({ "materials" }, keysOf(res))
      assert.equal("Materials (2)", C.Title(res[1]))
    end)

    it("puts an item with an unknown subclass name in the plain category", function()
      local res = build({
        mat("Raw Bass", 8, "Meat"), mat("Tough Jerky", 8, "Meat"),
        mat("Mystery", 3, nil), mat("Mystery 2", 3, ""),
      })
      assert.same({ "materials:7:8", "materials" }, keysOf(res))
      assert.equal("Other (2)", C.Title(res[2]))
    end)

    it("groups a crafting reagent of another class by its own class and subclass", function()
      local feather = { classID = CL.Reagent, subclassID = 0, subTypeName = "Reagent", quality = 1,
                        isCraftingReagent = true, name = "Light Feather", count = 1 }
      local res = build({ feather, { classID = CL.Reagent, subclassID = 0, subTypeName = "Reagent", quality = 1,
                                      isCraftingReagent = true, name = "Ashwood", count = 1 } })
      assert.same({ "materials:5:0" }, keysOf(res))
    end)

    it("shows the sell value and sorts by name inside a subcategory", function()
      local res = build({
        mat("Raw Bass", 8, "Meat", { sellPrice = 5, count = 4, quality = 3 }),
        mat("Tough Jerky", 8, "Meat", { sellPrice = 7, count = 2, quality = 1 }),
        mat("Bear Meat", 8, "Meat", { sellPrice = 1, count = 1, quality = 2 }),
      })
      assert.equal(20 + 14 + 1, res[1].value)
      local names = {}
      for i, rec in ipairs(res[1].slots) do names[i] = rec.item.name end
      assert.same({ "Bear Meat", "Raw Bass", "Tough Jerky" }, names)
    end)

    it("keeps locked materials together and puts the subcategories in the Materials tab", function()
      local res = build({
        mat("Raw Bass", 8, "Meat", { locked = true }), mat("Tough Jerky", 8, "Meat", { locked = true }),
        mat("Wool Cloth", 5, "Cloth"), mat("Silk Cloth", 5, "Cloth"),
      })
      assert.same({ "locked_materials", "materials:7:5" }, keysOf(res))
      for _, c in ipairs(res) do assert.equal("materials", C.TabOf(c)) end
    end)

    it("leaves the special bags' free slots after the subcategories", function()
      local twoBags = { { bag = 0, size = 2, family = 0 }, { bag = 1, size = 1, family = 32, name = "Herb Bag" } }
      local res = C.Build(twoBags, {
        { bag = 0, slot = 1, item = mat("Wool Cloth", 5, "Cloth") },
        { bag = 0, slot = 2, item = mat("Silk Cloth", 5, "Cloth") },
        { bag = 1, slot = 1 },
      })
      assert.same({ "materials:7:5", "bag:Herb Bag" }, keysOf(res))
    end)
  end)
end)

describe("Categories.Compare", function()
  local C = load()
  it("sorts by quality, class, item level, name, then stack and position", function()
    local recs = {
      { bag = 0, slot = 1, item = { quality = 1, classID = 4, ilvl = 10, name = "B" } },
      { bag = 0, slot = 2, item = { quality = 3, classID = 4, ilvl = 5, name = "Z" } },
      { bag = 0, slot = 3, item = { quality = 1, classID = 2, ilvl = 1, name = "C" } },
      { bag = 0, slot = 4, item = { quality = 1, classID = 4, ilvl = 20, name = "A" } },
      { bag = 0, slot = 5, item = { quality = 1, classID = 4, ilvl = 10, name = "A" } },
    }
    table.sort(recs, C.Compare)
    local order = {}
    for i, r in ipairs(recs) do order[i] = r.slot end
    assert.same({ 2, 3, 4, 5, 1 }, order)
  end)
end)

describe("priority items", function()
  local C = load()
  local recs = {
    { bag = 0, slot = 1, item = { itemID = 1, quality = 4, classID = 4, name = "A" } },
    { bag = 0, slot = 2, item = { itemID = 2901, quality = 1, classID = 2, subclassID = 14, name = "Pick" } },
    { bag = 0, slot = 3, item = { itemID = 6256, quality = 1, classID = 2, subclassID = 20, name = "Pole" } },
    { bag = 0, slot = 4, item = { itemID = 211527, quality = 1, classID = 15, name = "Bag" } },
    { bag = 0, slot = 5, item = { itemID = 6948, quality = 1, classID = 15, name = "Stone" } },
  }

  it("come first in their order, whatever their quality, sorted by quality or by name", function()
    for _, compare in ipairs({ C.Compare, C.CompareByName }) do
      local list = { recs[1], recs[2], recs[3], recs[4], recs[5] }
      table.sort(list, compare)
      local order = {}
      for i, r in ipairs(list) do order[i] = r.slot end
      assert.same({ 5, 4, 3, 2, 1 }, order)
    end
  end)
end)

describe("made by me", function()
  local C = load()
  local CL = C.CLASS

  it("takes the unbound gear the character made, but not bound, grey or locked items", function()
    local item = { classID = CL.Armor, quality = 2, isBound = false, craftedByMe = true }
    assert.equal("gear_crafted", C.Classify(item))
    item.isBound = true
    assert.equal("gear_bound", C.Classify(item))
    item.isBound, item.quality = false, 0
    assert.equal("trash", C.Classify(item))
    item.quality, item.locked = 2, true
    assert.equal("locked", C.Classify(item))
  end)

  it("recognises the creator line of the tooltip, colours apart", function()
    _G.GetLocale = function() return "enUS" end
    local ns = {}
    assert(loadfile("GFS_Bags/CraftedBy.lua"))("GFS_Bags", ns)
    local format = "|cff00ff00<Made by %s>|r"
    assert.is_true(ns.HasCreatorLine({ "Chain Vest", "<Made by Garzak>" }, format, "Garzak"))
    assert.is_true(ns.HasCreatorLine({ "|cff00ff00<Made by Garzak>|r" }, format, "Garzak"))
    assert.is_false(ns.HasCreatorLine({ "<Made by Someone>" }, format, "Garzak"))
    assert.is_false(ns.HasCreatorLine({ "<Made by Garzakk>" }, format, "Garzak"))
    local frFR = "<Artisan : %s>"
    assert.is_true(ns.HasCreatorLine({ "<Artisan : Garzak Barbecuivre>" }, frFR, "Garzak"))
    assert.is_true(ns.HasCreatorLine({ "<Artisan : Garzak Barbecuivre>" }, frFR, "Garzak Barbecuivre"))
    assert.is_false(ns.HasCreatorLine({ "<Made by Garzak>" }, nil, "Garzak"))
  end)
end)

describe("Categories.Build with any mix of materials", function()
  local C = load()

  it("puts every slot in exactly one category, whatever the mix of materials", function()
    -- each of the 8 kinds of material absent, alone or twice (3^8 mixes), next to other items
    local wrong = 0
    for mix = 0, 3 ^ 8 - 1 do
      local slots, rest = { { bag = 0, slot = 1, item = { itemID = 1, classID = 0, quality = 1, name = "x" } } }, mix
      for sub = 1, 8 do
        for _ = 1, rest % 3 do
          slots[#slots + 1] = { bag = 0, slot = #slots + 1,
            item = { itemID = sub, classID = 7, subclassID = sub + 3, subTypeName = "Kind " .. sub, quality = 1, name = "m" } }
        end
        rest = math.floor(rest / 3)
      end
      slots[#slots + 1] = { bag = 0, slot = #slots + 1 }
      local seen, n = {}, 0
      for _, cat in ipairs(C.Build({ { bag = 0, size = #slots, family = 0 } }, slots)) do
        for _, rec in ipairs(cat.slots) do seen[rec] = true; n = n + 1 end
      end
      local distinct = 0
      for _ in pairs(seen) do distinct = distinct + 1 end
      if n ~= #slots or distinct ~= #slots then wrong = wrong + 1 end
    end
    assert.equal(0, wrong)
  end)
end)
