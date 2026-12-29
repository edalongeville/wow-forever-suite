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
    assert.truthy(H.printed[#H.printed]:find("Westfall: 2 quests tracked", 1, true))
  end)

  it("leaves everything as it is when there is none here", function()
    H.load()
    H.log = { H.quest(2) }
    H.watched = { 2 }
    H.questMap[2] = 20
    H.slash("zone")
    assert.are.same({ 2 }, tracked())
    assert.truthy(H.printed[#H.printed]:find("no quest to do here", 1, true))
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

  it("ignores hidden quests and area tasks", function()
    local ns = H.load()
    H.log = { H.quest(1, { isHidden = true }), H.quest(2, { isTask = true }), H.quest(3) }
    assert.are.equal(3, ns.Tracking.Look()[1].id)
    assert.are.equal(1, #ns.Tracking.Look())
  end)
end)

-- QuestieDB, as its public API gives it
local function questie(fields)
  local function entity(name)
    return setmetatable({}, { __index = function(_, field)
      return function(id) return fields[name] and fields[name][field] and fields[name][field][id] end
    end })
  end
  local lib = { Quest = entity("Quest"), Npc = entity("Npc"), Item = entity("Item"), Object = entity("Object") }
  lib.Support = { Get = function() return { private = { areaIdToUiMapId = "return { [40] = 10, [41] = 20 }" } } end }
  lib.Enum = { raceMaskById = { [1] = 1, [2] = 2 } }
  rawset(lib.Quest, "GetAllIds", function() return fields.ids or {} end)
  return lib
end

describe("QuestieDB, when installed", function()
  local data = {
    Quest = {
      objectives = { [1] = { { { 100 } } }, [2] = { nil, nil, { { 500 } } } },
      finishedBy = { [1] = { { 101 } } },
    },
    Item = { npcDrops = { [500] = { 101 } } },
    Npc = { spawns = { [100] = { [40] = {} }, [101] = { [41] = {} } } },
  }

  it("says where a quest the game has no marker for takes place", function()
    local ns = H.load({ questie = questie(data) })
    H.log = { H.header("Duskwood"), H.quest(1), H.quest(2) }
    local quests = ns.Tracking.Look()
    assert.are.same({ true, "questie" }, { quests[1].here, quests[1].source })
    assert.is_false(quests[2].here) -- its item drops in the other zone
  end)

  it("looks for whoever takes back a finished quest", function()
    local ns = H.load({ questie = questie(data) })
    H.log = { H.quest(1, { ready = true }) }
    assert.is_false(ns.Tracking.Look()[1].here)
    H.map = 20
    assert.is_true(ns.Tracking.Look()[1].here)
  end)

  it("never overrules the game's own marker", function()
    local ns = H.load({ questie = questie(data) })
    H.log = { H.quest(1) }
    H.questMap[1] = 20
    assert.are.same({ false, "map" }, { ns.Tracking.Look()[1].here, ns.Tracking.Look()[1].source })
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

  it("is off by default", function()
    start(nil)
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

  it("says nothing about an item no quest is known for", function()
    H.load({ items = ITEMS })
    assert.are.equal(0, #H.hover(51)._lines)
  end)

  it("shouts about a quest item whose quest is turned in, and calms down after", function()
    local ns = H.load({ items = ITEMS })
    learn(50)
    H.log, H.done = {}, { [1] = true }
    local t = H.hover(50)
    assert.are.equal("Quest: Skulls", t._lines[1][1]) -- the name saved while the quest was in the log
    local first = _G.GameTooltipTextLeft1:GetText()
    assert.truthy(first:find("^|cffff1a1a" .. ns.L.ITEM_USELESS .. "|r\nKobold Skull$"))
    assert.are.same({ 1, 0.1, 0.1, 1 }, t._border)
    H.hover(51)
    assert.are.same({ 1, 1, 1, 1 }, t._border)
  end)

  it("does not when the quest was abandoned, or the item is not in the bags", function()
    H.load({ items = ITEMS })
    learn(50)
    H.log = {}
    assert.is_nil(H.hover(50)._border)
    assert.are.equal("not in your quest log", _G.GameTooltip._lines[1][2])
    H.done, H.bag = { [1] = true }, {}
    assert.is_nil(H.hover(50)._border)
  end)

  it("never calls a crafting material useless", function()
    H.load({ items = ITEMS })
    learn(51)
    H.log, H.done = {}, { [1] = true }
    assert.is_nil(H.hover(51)._border)
    assert.are.equal("turned in", _G.GameTooltip._lines[1][2])
  end)

  describe("with QuestieDB", function()
    local function data(quest)
      quest.requiredSourceItems = quest.requiredSourceItems or { [7] = { 52 }, [8] = { 52 } }
      quest.name = { [7] = "The Treasure", [8] = "The Treasure (Horde)" }
      return questie({ ids = { 7, 8 }, Quest = quest })
    end
    local function load(quest)
      H.load({ items = ITEMS, questie = data(quest) })
      H.fire("PLAYER_LOGIN")
      H.runTimers()
      H.bag = { 52 }
    end

    it("knows a key the quest's objectives do not name, for this character's faction only", function()
      load({ requiredRaces = { [8] = 2 } })
      assert.are.equal(1, #H.hover(52)._lines)
      assert.is_nil(_G.GameTooltip._border)
      H.done = { [7] = true }
      assert.are.same({ 1, 0.1, 0.1, 1 }, H.hover(52)._border)
    end)

    it("keeps an item another quest still needs", function()
      load({})
      H.done = { [7] = true }
      assert.is_nil(H.hover(52)._border)
    end)

    it("keeps the item of a repeatable quest", function()
      load({ requiredRaces = { [8] = 2 }, specialFlags = { [7] = 1 } })
      H.done = { [7] = true }
      assert.is_nil(H.hover(52)._border)
    end)
  end)
end)
