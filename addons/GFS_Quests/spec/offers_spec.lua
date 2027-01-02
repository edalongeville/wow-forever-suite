local H = dofile("spec/helpers.lua")

local function data(offers, quests)
  return { quests = quests or {}, items = {}, starts = {}, races = { [1] = 1, [2] = 2 }, offers = offers }
end

-- The quests to take on map 10, as "1 2 5".
local function offered(ns, grey)
  local ids = {}
  for _, place in ipairs(ns.Offers.Look(10, grey)) do
    for _, quest in ipairs(place.quests) do ids[#ids + 1] = quest.id end
  end
  table.sort(ids)
  return table.concat(ids, " ")
end

local AT = "10:5000:2500 "

describe("the quests to take", function()
  it("follow the level, faction, race and class", function()
    local ns = H.load({ data = data({
      [1] = AT .. "l10", [2] = AT .. "l11", [3] = AT .. "l1 m9", [4] = AT .. "l1 fA", [5] = AT .. "l1 fH",
      [6] = AT .. "l1", [7] = AT .. "l1",
    }, { [6] = "10;;;2;0;0;", [7] = "10;;;0;1;0;" }) })
    assert.are.equal("1 4", offered(ns))
  end)

  it("follow the quests done and in progress", function()
    local ns = H.load({ data = data({
      [1] = AT .. "l1 s50,51", [2] = AT .. "l1 s51", [3] = AT .. "l1 g50,52", [4] = AT .. "l1 g50,51",
      [5] = AT .. "l1 p60", [6] = AT .. "l1 n60", [7] = AT .. "l1 b50", [8] = AT .. "l1 u50", [9] = AT .. "l1 w60",
      [10] = AT .. "l1 d60", [11] = AT .. "l1", [12] = AT .. "l1", [60] = AT .. "l1", [50] = AT .. "l1",
    }, { [52] = "10;;;0;0;0;53", [11] = "10;;;0;0;0;60" }) })
    H.done = { [50] = true, [53] = true } -- 53 closed 52, the other choice
    H.log = { H.quest(60) }
    assert.are.equal("1 3 5 9 12", offered(ns))
  end)

  it("follow professions, reputation and spells", function()
    local ns = H.load({ data = data({
      [1] = AT .. "l1 k393,50", [2] = AT .. "l1 k393,51", [3] = AT .. "l1 k185,1",
      [4] = AT .. "l1 r72,3000", [5] = AT .. "l1 r72,3001", [6] = AT .. "l1 x21,-6000", [7] = AT .. "l1 x72,9000",
      [8] = AT .. "l1 t33388", [9] = AT .. "l1 t-33388", [10] = AT .. "l1 t-5",
    }) })
    assert.are.equal("1 4 7 8 10", offered(ns))
  end)

  it("leave out the grey ones unless asked, and those the game shows", function()
    local ns = H.load({ data = data({ [1] = AT .. "l1", [2] = AT .. "l1", [3] = AT .. "l1" },
      { [1] = "4;;;0;0;0;", [2] = "5;;;0;0;0;", [3] = "10;;;0;0;0;" }) })
    H.offered = { { questID = 3 } }
    assert.are.equal("2", offered(ns))
    assert.are.equal("1 2", offered(ns, true))
  end)

  it("are together when they are taken at the same place, on the right map", function()
    local ns = H.load({ data = data({ [1] = "10:5000:2500,20:100:100 l1", [2] = "10:5000:2500 l1",
      [3] = "110:1:1 l1" }) })
    local places = ns.Offers.Look(10)
    assert.are.equal(1, #places)
    assert.are.same({ 50, 25, 2 }, { places[1].x, places[1].y, #places[1].quests })
    assert.are.equal(1, #ns.Offers.Look(20))
  end)
end)

describe("the world map", function()
  local ONE = { [1] = AT .. "l1" }
  local function open(map)
    H.shownMap = map
    _G.WorldMapFrame:OnMapChanged()
  end

  local function load(opts)
    opts = opts or {}
    opts.data = data(ONE, { [1] = "10;;;0;0;0;" })
    local ns = H.load(opts)
    H.fire("PLAYER_ENTERING_WORLD")
    return ns
  end

  it("shows the quests by default", function()
    load()
    open(10)
    assert.are.equal(1, #H.pins)
  end)

  it("shows and hides them with its button, and remembers it", function()
    local ns = load({ db = { offers = false } })
    open(10)
    assert.are.equal(0, #H.pins)
    local button = ns.MapQuests.button
    assert.is_true(button:IsShown())
    assert.is_true(button.icon._grey)
    button._scripts.OnClick(button)
    assert.is_false(button.icon._grey)
    assert.are.same({ ns.L.OFFERS_HIDE, "GFS Quests" },
      { _G.GameTooltip._lines[1][1], _G.GameTooltip._lines[2][1] })
    assert.are.same({ 10, 0.5, 0.25 }, { H.pins[1].map, H.pins[1].x, H.pins[1].y })
    assert.are.equal("PIN_FRAME_LEVEL_VEHICLE_BELOW_GROUP_MEMBER", H.pins[1].level) -- over the game's quests
    assert.is_true(_G.GFS_QuestsDB.offers)
    button._scripts.OnClick(button)
    assert.are.equal(0, #H.pins)
  end)

  it("shows those of a continent's regions small and faint, and lets clicks through", function()
    local ns = load({ db = { offers = true } })
    open(1)
    assert.is_true(ns.MapQuests.button:IsShown())
    local pin = H.pins[1]
    assert.are.same({ 1, 10, 2 }, { #H.pins, pin.map, pin.flag })
    assert.are.same({ 12, 0.5, false }, { pin.icon._w, pin.icon._alpha, pin.icon._clicks })
    assert.are.same({}, H.requested) -- the names only under the mouse
    pin.icon._scripts.OnEnter(pin.icon)
    assert.are.same({ 1 }, H.requested)
    open(10) -- the same icon, as before on a region
    pin = H.pins[1]
    assert.is_nil(pin.flag)
    assert.are.same({ 20, 1, true }, { pin.icon._w, pin.icon._alpha, pin.icon._clicks })
  end)

  it("asks which maps a continent holds once", function()
    local ns = load()
    local ask, asked = _G.C_Map.GetMapInfo, 0
    _G.C_Map.GetMapInfo = function(id)
      asked = asked + 1
      return ask(id)
    end
    assert.are.equal(1, #ns.Offers.LookContinent(1))
    assert.is_true(asked > 0)
    asked = 0
    assert.are.equal(1, #ns.Offers.LookContinent(1))
    assert.are.equal(0, asked)
    assert.are.same({}, ns.Offers.LookContinent(20)) -- a region holds none
  end)

  it("has no quest nor button on the map of Azeroth, nor those of another continent", function()
    local ns = load({ db = { offers = true } })
    H.MAPS[947] = { name = "Azeroth", mapType = 1, parentMapID = 0 }
    H.MAPS[2] = { name = "Other", mapType = 2, parentMapID = 947 }
    open(947)
    assert.are.equal(0, #H.pins)
    assert.is_false(ns.MapQuests.button:IsShown())
    open(2)
    assert.are.equal(0, #H.pins)
    H.MAPS[947], H.MAPS[2] = nil, nil
  end)

  it("follows the quest log while it is open", function()
    load({ db = { offers = true } })
    open(10)
    assert.are.equal(1, #H.pins)
    H.runTimers()
    H.log = { H.quest(1) }
    H.fire("QUEST_LOG_UPDATE")
    H.runTimers()
    assert.are.equal(0, #H.pins)
  end)

  it("names the quests, once the game has sent the name", function()
    load({ db = { offers = true } })
    open(10)
    assert.are.same({ 1 }, H.requested)
    local icon = H.pins[1].icon
    icon._scripts.OnEnter(icon)
    assert.are.equal("[10] Loading its name...", _G.GameTooltip._lines[2][1])
    _G.C_QuestLog.GetTitleForQuestID = function() return "Wolves" end
    H.fire("QUEST_DATA_LOAD_RESULT", 1, true)
    assert.are.equal("[10] Wolves", _G.GameTooltip._lines[2][1])
  end)
end)

describe("the column of buttons", function()
  local function def(id, order, visible)
    return { id = id, order = order, icon = "x", iconSize = 1, title = "", hide = "", show = "",
      IsOn = function() return true end, Toggle = H.noop, Visible = function() return visible ~= false end }
  end
  local function y(button) return button._points[1][5] end

  it("keeps the order whichever addon loads first, without holes", function()
    H.load()
    H.shownMap = 10
    local bar = _G.GFS_MapBar
    H.fire("PLAYER_ENTERING_WORLD") -- the quests' button first
    local places, flights = def("places", 10), def("flights", 20, false)
    local second = bar:Add(flights)
    local first = bar:Add(places)
    local quests = bar.buttons[3]
    assert.are.equal("GFS_Quests.offers", quests.def.id)
    assert.are.same({ -32, -64 }, { y(first), y(quests) })
    assert.is_false(second:IsShown())
    flights.Visible = function() return true end
    bar:Update()
    assert.are.same({ -32, -64, -96 }, { y(first), y(second), y(quests) })
    assert.are.equal(first, bar:Add(def("places", 10)))
  end)

  it("is the same one for every copy, unless a newer one is there", function()
    local newer = { version = 99, buttons = {}, Add = H.noop, Update = H.noop }
    H.load({ bar = newer })
    assert.are.equal(newer, _G.GFS_MapBar)
    assert.are.equal(H.noop, newer.Add)
    local older = { version = 0, buttons = {} }
    H.load({ bar = older })
    assert.are.equal(older, _G.GFS_MapBar)
    assert.is_function(older.Update)
  end)
end)

describe("the addon's data", function()
  it("has every line of a quest to take in the format it is read in", function()
    local ns = H.load({ realData = true })
    local count = 0
    for id, line in pairs(ns.Data.offers) do
      count = count + 1
      local rest = line:match("^[%d:,]+ (l%d+.*)$")
      if not rest or (" " .. rest):gsub(" [lmpnbuwd]%d+", ""):gsub(" f[AH]", ""):gsub(" [sg][%d,]+", "")
        :gsub(" [krx]%d+,%-?%d+", ""):gsub(" t%-?%d+", "") ~= "" then
        error("quest " .. id .. ": " .. line)
      end
    end
    assert.is_true(count > 4000)
    assert.is_true(#ns.Offers.Look(1429) > 0) -- Elwynn Forest, for a new human
  end)
end)
