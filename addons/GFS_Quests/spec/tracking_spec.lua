-- Which quests are tracked: the button, the automatic mode, and where a quest takes place.
local H = dofile("spec/helpers.lua")

local function tracked()
  local t = {}
  for i, id in ipairs(H.watched) do t[i] = id end
  table.sort(t)
  return t
end

describe("the zone's quests", function()
  it("are the only ones tracked, whether or not they were", function()
    H.load()
    H.log = { H.header("Westfall"), H.quest(1), H.quest(2), H.quest(3) }
    H.watched = { 2, 3 }
    H.markers[10] = { { questID = 1, mapID = 10 }, { questID = 3, mapID = 10 } }
    H.questMap[2] = 20
    H.slash("zone")
    assert.are.same({ 1, 3 }, tracked())
    assert.are.same({ {}, {} }, { H.printed, H.warned }) -- the list tells
  end)

  it("tracks nothing when there is none here, and says why", function()
    H.load()
    H.log = { H.quest(2) }
    H.watched = { 2 }
    H.questMap[2] = 20
    H.slash("zone")
    assert.are.same({}, tracked())
    assert.truthy(H.warned[1]:find("no quest to do here", 1, true))
    assert.are.equal(0, #H.printed)
  end)

  it("leaves out the markers of the maps around", function()
    local ns = H.load()
    H.log = { H.quest(1) }
    H.markers[10] = { { questID = 1, mapID = 20 } }
    H.questMap[1] = 20
    assert.is_false(ns.Tracking.Look()[1].here)
  end)

  it("counts a cave as its zone, and a dungeon's floors as one place apart from the zone", function()
    local ns = H.load()
    H.log = { H.quest(1), H.quest(2) }
    H.questMap = { [1] = 10, [2] = 31 }
    H.map = 11
    local quests = ns.Tracking.Look()
    assert.are.same({ true, false }, { quests[1].here, quests[2].here })
    H.map = 30
    quests = ns.Tracking.Look()
    assert.are.same({ false, true }, { quests[1].here, quests[2].here })
  end)

  it("goes by the quest log's heading when nothing says where the quest is", function()
    local ns = H.load()
    H.log = { H.header("Westfall"), H.quest(1), H.header("Duskwood"), H.quest(2) }
    local quests = ns.Tracking.Look()
    assert.are.same({ true, "log", false, "log" },
      { quests[1].here, quests[1].source, quests[2].here, quests[2].source })
  end)

  it("leave out dungeon and raid quests still to do, out of an instance", function()
    local ns = H.load()
    H.log = { H.quest(1, { tag = 81 }), H.quest(2, { tag = 62 }), H.quest(3, { tag = 81, ready = true }),
      H.quest(4, { tag = 1 }), H.quest(5) }
    for id = 1, 5 do H.questMap[id] = 10 end
    H.markers[10] = { { questID = 1, mapID = 10 } } -- at the entrance
    H.slash("zone")
    assert.are.same({ 3, 4, 5 }, tracked())
    assert.are.equal("dungeon", ns.Tracking.Look()[1].source)
  end)

  it("ignores hidden quests and area tasks", function()
    local ns = H.load()
    H.log = { H.quest(1, { isHidden = true }), H.quest(2, { isTask = true }), H.quest(3) }
    assert.are.equal(3, ns.Tracking.Look()[1].id)
    assert.are.equal(1, #ns.Tracking.Look())
  end)
end)

local function data(fields)
  return { quests = fields.quests or {}, items = fields.items or {}, starts = fields.starts or {},
    races = { [1] = 1, [2] = 2 }, instances = { [70] = 1337 } }
end

describe("a quest the game has no marker for", function()
  local DATA = data({ quests = { [1] = "10;10,99;20;0;0;0;", [2] = "10;20;20;0;0;0;" } })

  it("is where the addon's data puts its objectives", function()
    local ns = H.load({ data = DATA })
    H.log = { H.header("Duskwood"), H.quest(1), H.quest(2) }
    local quests = ns.Tracking.Look()
    assert.are.same({ true, "data" }, { quests[1].here, quests[1].source })
    assert.is_false(quests[2].here)
  end)

  it("is where it is taken back once finished", function()
    local ns = H.load({ data = DATA })
    H.log = { H.quest(1, { ready = true }) }
    assert.is_false(ns.Tracking.Look()[1].here)
    H.map = 20
    assert.is_true(ns.Tracking.Look()[1].here)
  end)

  it("is where it is taken back when it has no objective", function()
    local ns = H.load({ data = data({ quests = { [3] = "10;;20;0;0;0;" } }) })
    H.log = { H.quest(3) }
    H.map = 20
    assert.is_true(ns.Tracking.Look()[1].here)
  end)

  it("follows the game when it has a marker", function()
    local ns = H.load({ data = DATA })
    H.log = { H.quest(1) }
    H.questMap[1] = 20
    assert.are.same({ false, "map" }, { ns.Tracking.Look()[1].here, ns.Tracking.Look()[1].source })
  end)
end)

describe("in a dungeon", function()
  -- the log files 1 under the instance's name, 2 and 3 under its area's, 4 elsewhere
  local ns

  before_each(function()
    ns = H.load({ data = data({ quests = { [2] = "10;10;20;0;0;0;" } }) })
    H.map, H.instance = nil, { "Sunken Temple", "party", 70 }
    H.log = { H.header("Sunken Temple"), H.quest(1, { tag = 81 }),
      H.header("Area 1337"), H.quest(2), H.quest(3, { ready = true }),
      H.header("Duskwood"), H.quest(4) }
    H.questMap = { [1] = 10, [3] = 20, [4] = 20 } -- the game's markers are outside
  end)

  it("tracks all the quests the log files under it, those to turn in outside too", function()
    H.watched = { 2, 4 }
    H.slash("zone")
    assert.are.same({ 1, 2, 3 }, tracked())
    assert.are.same({}, H.warned)
    assert.are.equal("log", ns.Tracking.Look()[1].source)
  end)

  it("does the same when the game has a map of it", function()
    H.map = 30
    H.slash("zone")
    assert.are.same({ 1, 2, 3 }, tracked())
  end)

  it("names it when there is none", function()
    H.log = { H.header("Duskwood"), H.quest(4) }
    H.slash("zone")
    assert.truthy(H.warned[1]:find("Sunken Temple", 1, true))
  end)

  it("is a change of zone for the automatic mode, on the way in and out", function()
    H.map, H.instance = 20, nil
    H.fire("PLAYER_ENTERING_WORLD")
    H.runTimers()
    assert.are.same({ 3, 4 }, tracked())
    H.map, H.instance = nil, { "Sunken Temple", "party", 70 }
    H.fire("PLAYER_ENTERING_WORLD")
    H.runTimers()
    assert.are.same({ 1, 2, 3 }, tracked())
  end)

  it("is unknown out of an instance", function()
    H.instance = nil
    H.slash("zone")
    assert.truthy(H.warned[1]:find("does not say", 1, true))
  end)
end)

describe("automatic mode", function()
  local function start(auto)
    local ns = H.load({ db = { auto = auto } })
    H.log = { H.quest(1), H.quest(2) }
    H.questMap = { [1] = 10, [2] = 20 }
    H.fire("PLAYER_ENTERING_WORLD")
    H.runTimers()
    return ns
  end

  it("is on by default", function()
    start(nil)
    assert.are.same({ 1 }, tracked())
  end)

  it("does nothing when it is off", function()
    start(false)
    H.map = 20
    H.fire("ZONE_CHANGED_NEW_AREA")
    H.runTimers()
    assert.are.same({}, tracked())
  end)

  it("follows the zone, once per zone, without a word in the chat", function()
    start(true)
    assert.are.same({ 1 }, tracked())
    H.map = 20
    H.fire("ZONE_CHANGED_NEW_AREA")
    H.runTimers()
    assert.are.same({ 2 }, tracked())
    H.watched = { 1, 2 } -- the player's own choice is kept while in the zone
    H.fire("ZONE_CHANGED_NEW_AREA")
    H.runTimers()
    assert.are.same({ 1, 2 }, tracked())
    assert.are.equal(0, #H.printed)
  end)

  it("tracks nothing in a zone without quests, silently, then those of the next one", function()
    start(true)
    H.map = 30
    H.fire("ZONE_CHANGED_NEW_AREA")
    H.runTimers()
    assert.are.same({ {}, {} }, { tracked(), H.warned })
    H.map = 20
    H.fire("ZONE_CHANGED_NEW_AREA")
    H.runTimers()
    assert.are.same({ 2 }, tracked())
  end)

  it("waits for a quest log that is not there yet", function()
    start(true)
    local log = H.log
    H.map, H.log = 20, {}
    H.fire("ZONE_CHANGED_NEW_AREA")
    H.runTimers()
    assert.are.same({ 1 }, tracked())
    H.log = log
    H.fire("ZONE_CHANGED_NEW_AREA")
    H.runTimers()
    assert.are.same({ 2 }, tracked())
  end)

  it("turns on and off without a word", function()
    local ns = start(true)
    H.slash("auto")
    assert.is_false(ns.db.auto)
    H.slash("auto")
    assert.is_true(ns.db.auto)
    assert.are.same({ {}, {} }, { H.printed, H.warned })
  end)

  it("waits for the end of a flight", function()
    start(true)
    H.map, H.taxi = 20, true
    H.fire("ZONE_CHANGED_NEW_AREA")
    H.runTimers()
    assert.are.same({ 1 }, tracked())
    H.taxi = false
    H.fire("PLAYER_CONTROL_GAINED")
    H.runTimers()
    assert.are.same({ 2 }, tracked())
  end)
end)

describe("item tooltips", function()
  local ITEMS = {
    [50] = { "Kobold Skull", 12, 4 }, [51] = { "Linen Cloth", 7 }, [52] = { "Silver Key", 13 },
  }

  local function learn(id)
    H.log = { H.quest(1, { title = "Skulls", objectives = { { type = "item", text = "0/8 " .. ITEMS[id][1] } } }) }
    H.bag = { id }
    H.fire("BAG_UPDATE_DELAYED")
    H.runTimers()
  end

  it("reads the item's name in an objective, on both sides and in French", function()
    local name = H.load().Items.ObjectiveName
    assert.are.equal("Kobold Skull", name("3/8 Kobold Skull"))
    assert.are.equal("Kobold Skull", name("Kobold Skull: 3/8"))
    assert.are.equal("Crâne de kobold", name("Crâne de kobold\194\160: 3/8"))
    assert.is_nil(name("Speak to the king"))
  end)

  it("shows the quest, coloured by its level, and its status", function()
    H.load({ items = ITEMS })
    learn(50)
    local line = H.hover(50)._lines[1]
    assert.are.same({ "Quest: Skulls", "in progress", 0.1, 0.5, 0 }, { line[1], line[2], line[3], line[4], line[5] })
    H.log[1].ready = true
    assert.are.equal("ready to turn in", H.hover(50)._lines[1][2])
  end)

  -- does the item's tooltip end with the note that it may be useless?
  local function noted(id)
    local lines = H.hover(id)._lines
    return #lines > 0 and lines[#lines][1] == "This item may be useless."
  end

  it("says nothing about an item no quest is known for", function()
    H.load({ items = ITEMS })
    assert.are.equal(0, #H.hover(51)._lines)
  end)

  it("says that an item may be useless once its quest is turned in", function()
    H.load({ items = ITEMS })
    learn(50)
    H.log, H.done = {}, { [1] = true }
    local t = H.hover(50)
    assert.are.equal("Quest: Skulls", t._lines[1][1]) -- the name saved while the quest was in the log
    assert.are.equal("This item may be useless.", t._lines[2][1])
  end)

  it("does not when the quest was abandoned, or the item is not in the bags", function()
    H.load({ items = ITEMS })
    learn(50)
    H.log = {}
    assert.is_false(noted(50))
    assert.are.equal("not in your quest log", _G.GameTooltip._lines[1][2])
    H.done, H.bag = { [1] = true }, {}
    assert.is_false(noted(50))
  end)

  it("never calls a crafting material useless", function()
    H.load({ items = ITEMS })
    learn(51)
    H.log, H.done = {}, { [1] = true }
    assert.is_false(noted(51))
  end)

  it("only names the quests in the log for a material", function()
    H.load({ items = ITEMS, data = data({ items = { [51] = "1,2,3" } }) })
    assert.are.equal(0, #H.hover(51)._lines)
    H.log = { H.quest(2) }
    assert.are.equal(1, #H.hover(51)._lines)
  end)

  describe("a key no objective names", function()
    local function load(quests)
      H.load({ items = ITEMS, data = data({ items = { [52] = "7,8" }, quests = quests }) })
      H.bag = { 52 }
    end
    local FOR_ALL, HORDE = "10;;;0;0;0;", "10;;;2;0;0;"

    it("is useless once this character's quest is turned in, whatever the other faction's", function()
      load({ [7] = FOR_ALL, [8] = HORDE })
      assert.are.equal(1, #H.hover(52)._lines)
      assert.is_false(noted(52))
      H.done = { [7] = true }
      assert.is_true(noted(52))
    end)

    it("is kept while another quest needs it", function()
      load({ [7] = FOR_ALL, [8] = FOR_ALL })
      H.done = { [7] = true }
      assert.is_false(noted(52))
    end)

    it("is kept for a repeatable quest, not for the other choice of an either-or", function()
      load({ [7] = "10;;;0;0;1;", [8] = HORDE })
      H.done = { [7] = true }
      assert.is_false(noted(52))
      load({ [7] = FOR_ALL, [8] = "10;;;0;0;0;7" })
      H.done = { [7] = true }
      assert.is_true(noted(52))
    end)

    it("has its quest's name asked for before the mouse comes", function()
      load({ [7] = FOR_ALL, [8] = HORDE })
      H.fire("BAG_UPDATE_DELAYED")
      H.runTimers()
      assert.are.same({ 7 }, H.requested)
    end)
  end)
end)

describe("the addon's data", function()
  local ns = H.load({ realData = true })

  it("has every quest line in the format it is read in", function()
    local count = 0
    for id, line in pairs(ns.Data.quests) do
      count = count + 1
      if not line:match("^%d+;[%d,]*;[%d,]*;%d+;%d+;%d;[%d,]*$") then error("quest " .. id .. ": " .. line) end
    end
    assert.is_true(count > 5000)
  end)

  it("knows Cozzle's Key (Goblin Sponsorship) and Rackmore's keys", function()
    assert.are.same({ [1182] = true }, ns.QuestData.ItemQuests(5851))
    assert.are.same({ [6161] = true }, ns.QuestData.ItemQuests(15878))
    assert.are.equal(37, ns.QuestData.Level(1182))
  end)
end)
