-- Consumables, one cast for several people, and the dead.
local H = dofile("spec/helpers.lua")

describe("consumables", function()
  local STEAK, ELIXIR, FLASK, TITANS, OIL, POTION = 10, 11, 12, 13, 14, 15
  local ns

  local function bags(...)
    H.bags = { ... }
    H.fire("BAG_UPDATE_DELAYED")
    H.wait(1)
  end
  local function use(spell)
    H.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", spell)
  end
  before_each(function()
    ns = H.load({ class = "ROGUE" })
    H.items = {
      [STEAK] = { name = "Steak", spell = 433 }, [ELIXIR] = { name = "Mongoose", spell = 17538 },
      [FLASK] = { name = "Supreme", spell = 17628 }, [TITANS] = { name = "Titans", spell = 17626 },
      [OIL] = { name = "Oil", spell = 25122 }, [POTION] = { name = "Potion", spell = 2379 },
      [1] = { class = 2, subclass = 7 }, [2] = { class = 2, subclass = 20 },
    }
    H.login()
  end)

  it("are suggested only once the player has used one, when its effect is gone", function()
    bags(ELIXIR)
    assert.is_nil(H.click())
    use(17538)
    H.auras("player", { H.aura(17538, "player", 3600, 3600) })
    H.wait(1)
    assert.is_nil(H.click())
    H.auras("player", {})
    H.wait(1)
    assert.are.same({ "/use [@player] item:11" }, { H.click() })
    bags()
    assert.is_nil(H.click())
  end)

  it("learn the last one of the bags too", function()
    bags(ELIXIR)
    H.bags = {}
    H.fire("BAG_UPDATE_DELAYED")
    use(17538)
    H.auras("player", { H.aura(17538, "player", 3600, 3600) })
    H.wait(1)
    assert.is_not_nil(ns.char.items["Elixir of the Mongoose"])
  end)

  it("know a meal by what it leaves, and do not suggest one on the move", function()
    bags(STEAK)
    use(433)
    H.auras("player", { H.aura(433, "player", 30, 30) })
    H.wait(10)
    H.auras("player", { H.aura(433, "player", 20, 30), H.aura(19705, "player", 900, 900) })
    H.wait(1)
    H.auras("player", {})
    H.wait(1)
    assert.are.equal("/use [@player] item:10", H.click())
    H.units.player.speed = 7
    H.wait(1)
    assert.is_nil(H.click())
  end)

  it("leave short buffs, and buffs from others, alone", function()
    bags(POTION)
    use(2379)
    H.auras("player", { H.aura(2379, "player", 15, 15), H.aura(1243, "party1", 1800, 1800) })
    H.wait(1)
    assert.are.same({}, ns.char.items)
  end)

  it("forget a flask whose place another took", function()
    bags(FLASK, TITANS)
    use(17628)
    H.auras("player", { H.aura(17628, "player", 7200, 7200) })
    H.wait(1)
    use(17626)
    H.auras("player", { H.aura(17626, "player", 7200, 7200) })
    H.wait(1)
    assert.is_nil(ns.char.items["Supreme Power"])
    assert.is_not_nil(ns.char.items["Flask of the Titans"])
  end)

  it("put oil on a weapon again, not on a fishing pole", function()
    H.weapon = 1
    bags(OIL)
    use(25122)
    H.enchanted = 2628
    H.wait(1)
    assert.is_nil(H.click())
    H.enchanted = false
    H.wait(1)
    assert.are.equal("/use item:14\n/use 16", H.click())
    H.weapon = 2
    H.wait(1)
    assert.is_nil(H.click())
  end)

  it("stop after three clicks without effect", function()
    ns.char.items["Elixir of the Mongoose"] = { spells = { 17538 } }
    bags(ELIXIR)
    for _ = 1, 3 do
      assert.is_not_nil(H.click())
      H.button()._scripts.PostClick(H.button(), "LeftButton")
      assert.is_nil(H.click())
      H.wait(11)
    end
    assert.is_nil(H.click())
  end)
end)

describe("one cast for several", function()
  local function group(opts)
    opts = opts or {}
    H.load({ class = "PRIEST", book = opts.book or { 1243, 21562 } })
    for i = 1, 3 do H.unit("party" .. i, { level = opts.level or 55 }) end
    H.units.player.level = 60
    H.units.player.auras = { H.aura(1243) }
    H.login()
  end

  it("replaces the single ones from three people who miss it", function()
    group()
    assert.are.same({ "Prayer of Fortitude", "party1" }, { H.click() })
    H.auras("party2", { H.aura(21562, "party3") })
    H.wait(1)
    assert.are.same({ "Power Word: Fortitude", "party1" }, { H.click() })
  end)

  it("needs its reagent, its level and the player's leave", function()
    group()
    H.unusable[21562] = true
    H.wait(1)
    assert.are.equal("Power Word: Fortitude", (H.click()))
    group({ level = 20 })
    assert.are.equal("Power Word: Fortitude", (H.click()))
    group()
    _G.GFS_BuffsDB.together = false
    H.wait(1)
    assert.are.equal("Power Word: Fortitude", (H.click()))
  end)

  it("goes by class for blessings, and never over one the player gave", function()
    H.load({ class = "PALADIN", book = { 19740, 25782 } })
    for i = 1, 4 do H.unit("party" .. i, { level = 60, class = i < 4 and "WARRIOR" or "ROGUE" }) end
    H.units.player.auras = { H.aura(19740) }
    H.login()
    assert.are.same({ "Greater Blessing of Might", "party1" }, { H.click() })
    H.unit("party5", { level = 60, class = "WARRIOR", auras = { H.aura(20217) } })
    H.wait(1)
    assert.are.same({ "Blessing of Might", "party1" }, { H.click() })
  end)
end)

describe("the dead", function()
  local function dead(fields)
    H.load({ class = "PRIEST", book = { 2006, 1243 } })
    fields = fields or {}
    fields.dead = true
    H.unit("party1", fields)
    H.login()
  end

  it("come first", function()
    dead()
    assert.are.same({ "Resurrection", "party1" }, { H.click() })
  end)

  it("are left alone when released, already being raised, feigning or too far", function()
    for _, field in ipairs({ "ghost", "rising", "feign" }) do
      dead({ [field] = true })
      assert.are.equal("player", select(2, H.click()), field)
    end
    dead()
    H.tooFar.party1 = true
    H.wait(1)
    assert.are.equal("player", select(2, H.click()))
  end)

  it("may be strangers, for a class without buffs for others too", function()
    H.load({ class = "SHAMAN", book = { 2008 } })
    H.unit("nameplate1", { name = "Bob", dead = true })
    H.login()
    assert.are.equal("/target Bob\n/cast [help] Ancestral Spirit\n/cleartarget", H.click())
    _G.GFS_BuffsDB.passers = false
    H.wait(5)
    assert.is_nil(H.click())
  end)
end)
