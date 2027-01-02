-- Tests for GFS Roll (run from addons/GFS_Roll: busted --lua=lua5.1 spec).
local H = dofile("spec/helpers.lua")

local LINK = "|cff0070dd|Hitem:1234::|h[Épée]|h|r"

local function rollsByName(d)
  local t = {}
  for _, r in ipairs(d.rolls) do t[r.name] = r end
  return t
end

describe("format string compiler", function()
  local ns
  before_each(function() ns = H.load() end)

  it("matches a French loot line and returns arguments in order", function()
    local c = ns.Compile("%s a choisi Besoin pour : %s")
    local a = ns.Match(c, "Niwok Stormfury a choisi Besoin pour : " .. LINK)
    assert.are.equal("Niwok Stormfury", a[1])
    assert.are.equal(LINK, a[2])
  end)

  it("handles %d and positional arguments", function()
    local c = ns.Compile("Jet de Besoin - %d pour %s par %s")
    local a = ns.Match(c, "Jet de Besoin - 77 pour " .. LINK .. " par Zed")
    assert.are.same({ "77", LINK, "Zed" }, a)
    local p = ns.Match(ns.Compile("%2$s pour %1$s"), "B pour A")
    assert.are.equal("A", p[1])
    assert.are.equal("B", p[2])
  end)

  it("escapes magic characters and rejects other lines", function()
    local c = ns.Compile("Gagné (100%%) : %s.")
    assert.is_nil(ns.Match(c, "Autre chose"))
    assert.is_nil(ns.Match(ns.Compile("%s a passé pour : %s"), "Panda reçoit le butin : " .. LINK))
  end)
end)

describe("C_LootHistory source", function()
  local ns, env
  before_each(function()
    ns, env = H.load({
      rollLinks = { [7] = LINK },
      lootHistory = {
        GetSortedInfoForDrop = function()
          return {
            itemHyperlink = LINK,
            rollInfos = {
              { playerName = "Panda", playerClass = "MAGE", state = 3, roll = 40 },
              { playerName = "Niwok", playerClass = "WARRIOR", state = 0, roll = 91, isWinner = true },
              { playerName = "Zed", playerClass = "ROGUE", state = 4 },
            },
            winner = { playerName = "Niwok" },
          }
        end,
        GetInfoForEncounter = function() return { encounterName = "Boss" } end,
      },
    })
  end)

  it("ties the drop to the roll frame and reads every choice", function()
    H.fire("START_LOOT_ROLL", 7, 60)
    H.fire("LOOT_HISTORY_UPDATE_DROP", 100, 3)
    local d = ns.RC:DropForRoll(7)
    assert.is_truthy(d)
    assert.are.equal("Boss", d.encounterName)
    assert.are.equal("Niwok", d.winner)
    local r = rollsByName(d)
    assert.are.equal("greed", r.Panda.state)
    assert.are.equal(40, r.Panda.roll)
    assert.are.equal("need", r.Niwok.state)
    assert.is_true(r.Niwok.winner)
    assert.are.equal("pending", r.Zed.state)
    assert.are.equal(1, #env.GFS_RollDB.history)
  end)

  it("links a drop that arrived before its roll frame", function()
    local get = env.C_LootHistory.GetSortedInfoForDrop
    env.C_LootHistory.GetSortedInfoForDrop = function(...)
      local info = get(...)
      info.winner = nil -- the roll is still open
      info.rollInfos[2].isWinner = nil
      return info
    end
    H.fire("LOOT_HISTORY_UPDATE_DROP", 100, 3)
    H.fire("START_LOOT_ROLL", 7, 60)
    assert.is_truthy(ns.RC:DropForRoll(7))
  end)

  it("does not duplicate a drop on repeated updates", function()
    H.fire("LOOT_HISTORY_UPDATE_DROP", 100, 3)
    H.fire("LOOT_HISTORY_UPDATE_DROP", 100, 3)
    assert.are.equal(1, #env.GFS_RollDB.history)
    assert.are.equal(3, #env.GFS_RollDB.history[1].rolls)
  end)

  -- The game's loot history: { [lootListKey] = drop }, with the names of the client's documentation.
  local function loot(drops)
    env.C_LootHistory.GetSortedDropsForEncounter = function()
      local list = {}
      for key, drop in pairs(drops) do list[#list + 1] = { lootListKey = key, itemHyperlink = drop.itemHyperlink } end
      return list
    end
    env.C_LootHistory.GetSortedInfoForDrop = function(_, key) return drops[key] end
  end
  local function drop(id, winner)
    return { itemHyperlink = LINK:gsub("1234", id), rollInfos = {
      { playerName = "Zed", playerClass = "ROGUE", state = winner and 0 or 4, isWinner = winner ~= nil } },
      winner = winner and { playerName = winner } or nil }
  end

  it("reads every drop of a boss when the game says that its loot changed", function()
    loot({ [3] = drop(1234), [4] = drop(5678, "Zed") })
    H.fire("LOOT_HISTORY_UPDATE_ENCOUNTER", 100)
    local items = {}
    for _, d in ipairs(env.GFS_RollDB.history) do items[d.itemID] = d.winner or "open" end
    assert.are.same({ [1234] = "open", [5678] = "Zed" }, items)
    for _, d in ipairs(env.GFS_RollDB.history) do d.unread = nil end -- the player looked at the list
    H.fire("LOOT_HISTORY_UPDATE_ENCOUNTER", 100)
    assert.are.equal(2, #env.GFS_RollDB.history)
    for _, d in ipairs(env.GFS_RollDB.history) do assert.is_nil(d.unread) end -- nothing new: no badge
  end)

  it("keeps an old drop as it was when the game gives its key to another item", function()
    loot({ [3] = drop(1234, "Zed") })
    H.fire("LOOT_HISTORY_UPDATE_DROP", 100, 3)
    loot({ [3] = drop(5678) })
    H.fire("LOOT_HISTORY_UPDATE_DROP", 100, 3)
    local h = env.GFS_RollDB.history
    assert.are.equal(2, #h)
    assert.are.equal("Zed", h[1].winner)
    assert.are.equal(1234, h[1].itemID)
    assert.are.equal(5678, h[2].itemID)
    assert.is_nil(h[2].winner)
  end)

  it("takes the same item, open again, for another drop", function()
    loot({ [3] = drop(1234, "Zed") })
    H.fire("LOOT_HISTORY_UPDATE_DROP", 100, 3)
    H.fire("LOOT_HISTORY_UPDATE_DROP", 100, 3) -- told again, after a reload for one: the same
    assert.are.equal(1, #env.GFS_RollDB.history)
    loot({ [3] = drop(1234) })
    H.fire("LOOT_HISTORY_UPDATE_DROP", 100, 3)
    loot({ [3] = drop(1234, "Niwok") })
    H.fire("LOOT_HISTORY_UPDATE_DROP", 100, 3)
    local h = env.GFS_RollDB.history
    assert.are.equal(2, #h)
    assert.are.equal("Zed", h[1].winner)
    assert.are.equal("Niwok", h[2].winner)
  end)

  it("still knows the newer drop of a key once the older one is forgotten", function()
    loot({ [3] = drop(1234, "Zed") })
    H.fire("LOOT_HISTORY_UPDATE_DROP", 100, 3)
    loot({ [3] = drop(5678) })
    H.fire("LOOT_HISTORY_UPDATE_DROP", 100, 3)
    ns.SetMaxHistory(1)
    H.fire("LOOT_HISTORY_UPDATE_DROP", 100, 3)
    assert.are.equal(1, #env.GFS_RollDB.history)
    assert.are.equal(5678, env.GFS_RollDB.history[1].itemID)
  end)

  it("looks at the roll windows once for the events of one frame", function()
    H.runTimers()
    H.fire("START_LOOT_ROLL", 7, 60)
    H.fire("START_LOOT_ROLL", 8, 60)
    assert.are.equal(1, #H.timers)
    H.runTimers()
    H.fire("START_LOOT_ROLL", 9, 60)
    assert.are.equal(1, #H.timers)
  end)

  it("ignores loot chat while the API is the source", function()
    H.fire("CHAT_MSG_LOOT", "Zed a passé pour : " .. LINK)
    assert.are.equal(0, #env.GFS_RollDB.history)
  end)
end)

describe("chat source", function()
  local ns, env
  before_each(function()
    ns, env = H.load({ rollLinks = { [8] = LINK } }) -- no C_LootHistory: chat is used
  end)

  it("builds a drop from French loot messages", function()
    H.fire("START_LOOT_ROLL", 8, 60)
    for _, m in ipairs({
      "Vous avez choisi Besoin pour : " .. LINK,
      "Niwok Stormfury a choisi Cupidité pour : " .. LINK,
      "Zed a passé automatiquement pour : " .. LINK .. " car il ne peut pas ramasser cet objet.",
      "Jet de Besoin - 77 pour " .. LINK .. " par Panda",
    }) do
      H.fire("CHAT_MSG_LOOT", m)
    end
    H.fire("CANCEL_LOOT_ROLL", 8)
    H.fire("CHAT_MSG_LOOT", "Vous avez gagné : " .. LINK) -- arrives after the roll ended

    local d = ns.RC:DropForRoll(8)
    assert.are.equal(1, #env.GFS_RollDB.history)
    assert.are.equal("Panda", d.winner)
    local r = rollsByName(d)
    assert.are.equal("need", r.Panda.state)
    assert.are.equal(77, r.Panda.roll)
    assert.are.equal("MAGE", r.Panda.class)
    assert.are.equal("greed", r["Niwok Stormfury"].state)
    assert.are.equal("pass", r.Zed.state)
  end)

  it("keeps one drop for a roll going on while the history is cleared", function()
    local now = os.time()
    env.time = function() return now end
    H.fire("START_LOOT_ROLL", 8, 60)
    H.fire("CHAT_MSG_LOOT", "Zed a choisi Cupidité pour : " .. LINK)
    now = now + 1
    ns.ClearHistory()
    H.fire("CHAT_MSG_LOOT", "Vous avez choisi Besoin pour : " .. LINK)
    now = now + 1
    local d = ns.RC:DropForRoll(8)
    assert.is_truthy(d)
    H.fire("CHAT_MSG_LOOT", "Vous avez gagné : " .. LINK)
    assert.are.equal(d, ns.RC:DropForRoll(8))
    assert.are.equal("Panda", d.winner)
    assert.are.equal(1, #env.GFS_RollDB.history)
  end)

  it("marks everyone passed", function()
    H.fire("START_LOOT_ROLL", 8, 60)
    H.fire("CHAT_MSG_LOOT", "Tout le monde a passé pour : " .. LINK)
    assert.is_true(ns.RC:DropForRoll(8).allPassed)
  end)

  it("survives GetLootRollItemLink erroring", function()
    env.GetLootRollItemLink = function() error("attempt to call a nil value") end
    assert.has_no.errors(function() H.fire("START_LOOT_ROLL", 9, 60) end)
  end)

  it("ignores ordinary loot lines", function()
    H.fire("CHAT_MSG_LOOT", "Panda reçoit le butin : " .. LINK)
    assert.are.equal(0, #env.GFS_RollDB.history)
  end)
end)

describe("history and commands", function()
  local ns, env
  before_each(function() ns, env = H.load() end)

  it("keeps at most maxHistory drops", function()
    env.GFS_RollDB.settings.maxHistory = 3
    for i = 1, 5 do ns.RC:NewDrop("k" .. i, LINK) end
    assert.are.equal(3, #env.GFS_RollDB.history)
    assert.is_nil(ns.RC.index.k1)
    assert.is_truthy(ns.RC.index.k5)
  end)

  it("waits for your choice, then picks a winner", function()
    env.SlashCmdList.GFSROLL("test")
    H.runTimers() -- the other players choose
    local d = env.GFS_RollDB.history[1]
    local f = ns.testFrames[1]
    assert.is_true(d.test)
    assert.is_nil(d.winner) -- you have not chosen yet
    f.buttons[1]._scripts.OnClick(f.buttons[1]) -- Need
    local r = rollsByName(d)
    assert.are.equal("need", r.Panda.state)
    assert.is_nil(d.winner) -- the slow player has not chosen yet
    H.runTimers()
    assert.is_truthy(d.winner)
    assert.is_true(r[d.winner].winner)
    assert.are.equal("need", r[d.winner].state)
  end)

  it("keeps the roll going for a few seconds after your choice: the last player is slow", function()
    env.SlashCmdList.GFSROLL("test")
    H.runTimers()
    H.timers = {}
    ns.TestChoose(ns.testFrames[1], "greed")
    assert.are.equal(1, #H.timers)
    assert.are.equal(ns.TEST_LATE, H.timers[1][1])
    assert.are.equal("pending", rollsByName(ns.testFrames[1].drop).Dorn.state)
  end)

  it("ignores a second click", function()
    env.SlashCmdList.GFSROLL("test")
    local f = ns.testFrames[1]
    ns.TestChoose(f, "greed")
    ns.TestChoose(f, "need")
    assert.are.equal("greed", rollsByName(f.drop).Panda.state)
  end)

  it("passes for you when the timer runs out", function()
    env.SlashCmdList.GFSROLL("test")
    H.runTimers()
    local f = ns.testFrames[1]
    f.deadline = env.GetTime() - 1
    f._scripts.OnUpdate(f)
    local d = f.drop
    assert.are.equal("pass", rollsByName(d).Panda.state)
    assert.are.equal("Célia", d.winner) -- the only need on the first test roll
  end)

  it("runs several test rolls at once", function()
    env.SlashCmdList.GFSROLL("test 5")
    H.runTimers()
    for i = 1, 5 do ns.TestTimeout(ns.testFrames[i]) end
    local h = env.GFS_RollDB.history
    assert.are.equal(5, #h)
    local items = {}
    for _, d in ipairs(h) do
      assert.is_true(d.test)
      assert.is_true(d.winner ~= nil or d.allPassed == true)
      items[d.itemID] = true
    end
    local n = 0
    for _ in pairs(items) do n = n + 1 end
    assert.are.equal(5, n) -- a different item on each roll
    assert.is_true(h[3].allPassed)
    assert.are.equal("greed", rollsByName(h[2])[h[2].winner].state)
  end)

  it("hides the finished test rolls after a while", function()
    env.SlashCmdList.GFSROLL("test")
    local f = ns.testFrames[1]
    ns.TestChoose(f, "pass")
    H.runTimers() -- others choose, then the linger timer
    H.runTimers()
    assert.is_false(f:IsShown())
  end)

  it("clamps the number of test rolls", function()
    env.SlashCmdList.GFSROLL("test 50")
    assert.are.equal(10, #env.GFS_RollDB.history)
    env.SlashCmdList.GFSROLL("clear")
    env.SlashCmdList.GFSROLL("test abc")
    assert.are.equal(1, #env.GFS_RollDB.history)
  end)

  it("runs the test roll when GetItemInfo errors (Forever client)", function()
    env.GetItemInfo = function() error("attempt to call a nil value") end
    assert.has_no.errors(function() env.SlashCmdList.GFSROLL("test") end)
    assert.matches("|Hitem:%d+:", env.GFS_RollDB.history[1].link)
  end)

  it("uses C_Item.GetItemInfo when present", function()
    local real = "|cffffffff|Hitem:6948:real|h[Pierre de foyer]|h|r"
    env.C_Item = { GetItemInfo = function() return "Pierre de foyer", real end }
    env.SlashCmdList.GFSROLL("test")
    assert.are.equal(real, env.GFS_RollDB.history[1].link)
  end)

  it("opens the history window and renders lines", function()
    ns.RC:NewDrop("k", LINK)
    env.SlashCmdList.GFSROLL("history")
    assert.is_true(env.GFS_RollHistoryFrame:IsShown())
    assert.has_no.errors(function() ns.RenderHistory() end)
  end)

  it("switches source and clears", function()
    env.SlashCmdList.GFSROLL("source chat")
    assert.are.equal("chat", env.GFS_RollDB.settings.source)
    ns.RC:NewDrop("k", LINK)
    env.SlashCmdList.GFSROLL("clear")
    assert.are.equal(0, #env.GFS_RollDB.history)
    assert.has_no.errors(function() env.SlashCmdList.GFSROLL("status") end)
    assert.has_no.errors(function() env.SlashCmdList.GFSROLL("help") end)
  end)
end)

describe("moving the roll frames", function()
  local ns, env
  before_each(function() ns, env = H.load() end)

  local function dragAnchorTo(x, y)
    local a = env.GFS_RollRollAnchor
    a:ClearAllPoints()
    a:SetPoint("CENTER", env.UIParent, "CENTER", x, y)
    a._scripts.OnDragStop(a)
  end

  it("puts the roll windows well above the action bars until moved", function()
    ns.RefreshRollFrames()
    local _, rel = env.GroupLootContainer:GetPoint(1)
    assert.are.equal(env.GFS_RollRollAnchor, rel)
    local _, _, _, _, y = env.GFS_RollRollAnchor:GetPoint(1)
    assert.are.equal(300, y)
    assert.is_nil(env.GFS_RollDB.settings.rollPos) -- the default is not saved as a choice
  end)

  it("saves the dragged position and pins the container to the anchor", function()
    env.SlashCmdList.GFSROLL("move")
    assert.is_true(env.GFS_RollRollAnchor:IsShown())
    dragAnchorTo(120, -80)
    assert.are.same({ "CENTER", "CENTER", 120, -80 }, env.GFS_RollDB.settings.rollPos)
    local point, rel = env.GroupLootContainer:GetPoint(1)
    assert.are.equal("BOTTOM", point)
    assert.are.equal(env.GFS_RollRollAnchor, rel)
    env.SlashCmdList.GFSROLL("move")
    assert.is_false(env.GFS_RollRollAnchor:IsShown())
  end)

  it("puts the container back when the game moves it", function()
    env.SlashCmdList.GFSROLL("move")
    dragAnchorTo(0, 0)
    env.GroupLootContainer:ClearAllPoints()
    env.GroupLootContainer:SetPoint("BOTTOM", env.UIParent, "BOTTOM", 0, 152)
    local _, rel = env.GroupLootContainer:GetPoint(1)
    assert.are.equal(env.GFS_RollRollAnchor, rel)
    assert.are.equal(1, #env.GroupLootContainer._points)
  end)

  it("moves the first roll frame on clients without a container", function()
    ns, env = H.load({ noContainer = true })
    env.GroupLootFrame1 = env.CreateFrame("Frame", "GroupLootFrame1")
    env.SlashCmdList.GFSROLL("move")
    dragAnchorTo(10, 10)
    local _, rel = env.GroupLootFrame1:GetPoint(1)
    assert.are.equal(env.GFS_RollRollAnchor, rel)
  end)

  it("centers the roll windows horizontally at the same height", function()
    env.SlashCmdList.GFSROLL("move")
    local a = env.GFS_RollRollAnchor
    a:ClearAllPoints()
    a:SetPoint("BOTTOM", env.UIParent, "BOTTOM", -250, 340)
    a.center._scripts.OnClick(a.center)
    assert.are.same({ "BOTTOM", "BOTTOM", 0, 340 }, env.GFS_RollDB.settings.rollPos)
    local _, rel = env.GroupLootContainer:GetPoint(1)
    assert.are.equal(a, rel)
  end)

  it("forgets the position on reset", function()
    env.SlashCmdList.GFSROLL("move")
    dragAnchorTo(0, 0)
    env.SlashCmdList.GFSROLL("reset")
    assert.is_nil(env.GFS_RollDB.settings.rollPos)
  end)
end)

describe("moving the \"you won\" notification", function()
  local ns, env
  before_each(function() ns, env = H.load() end)

  local function dragAlertTo(x, y)
    local a = env.GFS_RollAlertAnchor
    a:ClearAllPoints()
    a:SetPoint("CENTER", env.UIParent, "CENTER", x, y)
    a._scripts.OnDragStop(a)
  end

  it("leaves the notifications where the game puts them until moved", function()
    local _, rel, _, _, y = env.AlertFrame:GetPoint(1)
    assert.is_nil(rel)
    assert.are.equal(128, y)
    assert.is_nil(env.GFS_RollDB.settings.alertPos)
  end)

  it("shows a blue box at the game's place with the green one, and hides both on lock", function()
    env.SlashCmdList.GFSROLL("move")
    assert.is_true(env.GFS_RollAlertAnchor:IsShown())
    local point, _, relPoint, _, y = env.GFS_RollAlertAnchor:GetPoint(1)
    assert.are.same({ "BOTTOM", "BOTTOM", 128 }, { point, relPoint, y })
    env.SlashCmdList.GFSROLL("move")
    assert.is_false(env.GFS_RollAlertAnchor:IsShown())
    assert.is_false(env.GFS_RollRollAnchor:IsShown())
  end)

  it("saves the dragged place, pins the notifications to it and keeps them there", function()
    env.SlashCmdList.GFSROLL("move")
    dragAlertTo(300, 150)
    assert.are.same({ "CENTER", "CENTER", 300, 150 }, env.GFS_RollDB.settings.alertPos)
    local point, rel = env.AlertFrame:GetPoint(1)
    assert.are.same({ "BOTTOM", env.GFS_RollAlertAnchor }, { point, rel })
    -- the game moves it again
    env.AlertFrame:ClearAllPoints()
    env.AlertFrame:SetPoint("BOTTOM", env.UIParent, "BOTTOM", 0, 128)
    local _, again = env.AlertFrame:GetPoint(1)
    assert.are.equal(env.GFS_RollAlertAnchor, again)
    assert.are.equal(1, #env.AlertFrame._points)
    -- the roll windows did not move
    assert.is_nil(env.GFS_RollDB.settings.rollPos)
  end)

  it("centers the notification horizontally at the same height", function()
    env.SlashCmdList.GFSROLL("move")
    local a = env.GFS_RollAlertAnchor
    a:ClearAllPoints()
    a:SetPoint("BOTTOM", env.UIParent, "BOTTOM", 410, 520)
    a.center._scripts.OnClick(a.center)
    assert.are.same({ "BOTTOM", "BOTTOM", 0, 520 }, env.GFS_RollDB.settings.alertPos)
    local _, rel = env.AlertFrame:GetPoint(1)
    assert.are.equal(a, rel)
  end)

  it("pins the notifications again after a reload", function()
    env.SlashCmdList.GFSROLL("move")
    dragAlertTo(300, 150)
    local saved = env.GFS_RollDB.settings.alertPos
    ns, env = H.load()
    env.GFS_RollDB.settings.alertPos = saved
    ns.ApplyAlertPosition()
    local _, rel = env.AlertFrame:GetPoint(1)
    assert.are.equal(env.GFS_RollAlertAnchor, rel)
  end)

  it("gives the notifications back to the game on reset, without a reload", function()
    env.SlashCmdList.GFSROLL("move")
    dragAlertTo(300, 150)
    env.SlashCmdList.GFSROLL("reset")
    assert.is_nil(env.GFS_RollDB.settings.alertPos)
    local _, rel, _, _, y = env.AlertFrame:GetPoint(1)
    assert.is_nil(rel)
    assert.are.equal(128, y)
    -- and the game may move them again freely
    env.AlertFrame:ClearAllPoints()
    env.AlertFrame:SetPoint("BOTTOM", env.UIParent, "BOTTOM", 0, 200)
    local _, moved = env.AlertFrame:GetPoint(1)
    assert.are.equal(env.UIParent, moved)
  end)

  it("still moves the roll windows on clients without the notification holder", function()
    ns, env = H.load({ noAlertFrame = true })
    assert.has_no.errors(function() env.SlashCmdList.GFSROLL("move") end)
    assert.is_true(env.GFS_RollRollAnchor:IsShown())
    assert.has_no.errors(function() env.SlashCmdList.GFSROLL("reset") end)
  end)
end)

describe("options panel", function()
  local ns, env
  before_each(function() ns, env = H.load() end)

  -- checkboxes in creation order: attach, auto, api, chat, debug
  local function boxes() return H.widgets("UICheckButtonTemplate") end
  local function click(cb, checked)
    cb:SetChecked(checked)
    cb._scripts.OnClick(cb)
  end

  it("registers a GFS Roll category and opens it from the add-on menu", function()
    assert.are.equal("GFS Roll", H.category.name)
    env.GFS_Roll_OnAddonCompartmentClick("GFS_Roll", "LeftButton")
    assert.are.equal(42, H.opened)
  end)

  -- CHARTER.md §3: name and version, separator, what the addon does, separator, the settings
  it("starts with the suite's header", function()
    local panel = H.category.panel
    local title, intro = panel._fontStrings[1], panel._fontStrings[2]
    assert.are.equal("GameFontNormalLarge", title._template)
    assert.are.equal("GFS Roll 9.9.9", title._text)
    assert.are.equal(ns.L.OPT_INTRO, intro._text)
    local diamonds = {}
    for _, t in ipairs(panel._textures) do
      if t._rotation then diamonds[#diamonds + 1] = t end
    end
    assert.are.equal(2, #diamonds)
    -- top to bottom (y grows negative): title, diamond, intro, diamond
    local function y(r) return r._points[1][5] end
    assert.is_true(y(title) > y(diamonds[1]))
    assert.is_true(y(diamonds[1]) > y(intro))
    assert.is_true(y(intro) > y(diamonds[2]))
  end)

  it("opens the history on a right click in the add-on menu", function()
    env.GFS_Roll_OnAddonCompartmentClick("GFS_Roll", "RightButton")
    assert.is_nil(H.opened)
    assert.is_true(env.GFS_RollHistoryFrame:IsShown())
  end)

  it("says on screen that the options cannot open in combat, where the game blocks its panel", function()
    H.combat = true
    env.GFS_Roll_OnAddonCompartmentClick("GFS_Roll", "LeftButton")
    assert.is_nil(H.opened)
    assert.are.same({ ns.L.OPT_COMBAT }, H.warned)
    assert.are.same({}, H.printed)
    H.combat = false
    env.SlashCmdList.GFSROLL("")
    assert.are.equal(42, H.opened)
  end)

  it("/gfsroll opens the options", function()
    env.SlashCmdList.GFSROLL("")
    assert.are.equal(42, H.opened)
  end)

  it("shows the saved settings when opened", function()
    env.GFS_RollDB.settings.attach = false
    env.GFS_RollDB.settings.source = "chat"
    ns.OpenOptions()
    local b = boxes()
    -- 6 on the main page, 4 on the recommendation page (toggle + 3 specs), 1 on the recent rolls page
    assert.are.equal(11, #b)
    assert.is_false(b[1]:GetChecked())
    assert.is_true(b[2]:GetChecked()) -- the list beside the bar is always shown by default
    assert.is_false(b[3]:GetChecked())
    assert.is_true(b[5]:GetChecked())
  end)

  it("changes settings from the checkboxes", function()
    ns.OpenOptions()
    local b = boxes()
    click(b[1], false)
    assert.is_false(env.GFS_RollDB.settings.attach)
    click(b[2], false)
    assert.is_false(env.GFS_RollDB.settings.listAlways)
    click(b[4], true)
    assert.are.equal("api", env.GFS_RollDB.settings.source)
    assert.is_false(b[3]:GetChecked()) -- radio behaviour
    click(b[6], true)
    assert.is_true(env.GFS_RollDB.settings.debug)
  end)

  it("trims the history from the slider", function()
    for i = 1, 120 do ns.RC:NewDrop("k" .. i, LINK) end
    ns.OpenOptions()
    local slider = H.widgets("OptionsSliderTemplate")[1] -- the history
    slider:SetValue(52) -- snapped to 50
    assert.are.equal(50, env.GFS_RollDB.settings.maxHistory)
    assert.are.equal(50, #env.GFS_RollDB.history)
  end)

  it("saves the recent rolls' sizes from their page's sliders", function()
    ns.OpenOptions()
    local sliders = H.widgets("OptionsSliderTemplate")
    local size, visible = sliders[2], sliders[3] -- after the history slider of the main page
    size:SetValue(23) -- snapped to 25
    assert.are.equal(25, env.GFS_RollDB.settings.feedSize)
    visible:SetValue(3.4) -- snapped to 3
    assert.are.equal(3, env.GFS_RollDB.settings.feedVisible)
    -- Showing the page again puts the saved values back without saving anything.
    env.GFS_RollDB.settings.feedSize = 40
    local page = H.subcategories[2]
    page.panel._scripts.OnShow(page.panel)
    assert.are.equal(40, size:GetValue())
    assert.are.equal(40, env.GFS_RollDB.settings.feedSize)
  end)

  it("no longer has a setting for how long the result stays", function()
    ns.OpenOptions()
    for _, slider in ipairs(H.widgets("OptionsSliderTemplate")) do
      slider:SetValue(25)
    end
    assert.is_nil(env.GFS_RollDB.settings.resultTime)
  end)

  it("move button unlocks then locks the anchor", function()
    ns.OpenOptions()
    local move = H.widgets("UIPanelButtonTemplate")[1]
    move._scripts.OnClick(move)
    assert.is_true(ns.IsMoving())
    move._scripts.OnClick(move)
    assert.is_false(ns.IsMoving())
  end)

  it("test buttons play one and five rolls", function()
    ns.OpenOptions()
    -- buttons in creation order: move, reset position, test, test x5, history, clear
    local b = H.widgets("UIPanelButtonTemplate")
    assert.are.equal("Jet de test x5", b[4]:GetText())
    b[3]._scripts.OnClick(b[3])
    assert.are.equal(1, #env.GFS_RollDB.history)
    b[4]._scripts.OnClick(b[4])
    assert.are.equal(6, #env.GFS_RollDB.history)
  end)

  it("says so when the client has no Settings panel", function()
    ns, env = H.load({ noSettings = true })
    env.SlashCmdList.GFSROLL("")
    assert.is_nil(H.opened)
    assert.are.same({ ns.L.OPT_UNAVAILABLE }, H.warned)
  end)
end)

describe("test roll window", function()
  it("slides the windows above down into the slots freed below", function()
    local ns, env = H.load()
    env.SlashCmdList.GFSROLL("test 5")
    local f = ns.testFrames
    local y2, y3 = f[2].y, f[3].y
    f[2]:Hide()
    f[3]:Hide()
    assert.are.equal(y2, f[4].targetY)
    assert.are.equal(y3, f[5].targetY)
    assert.are.equal(f[1].y, f[1].targetY) -- the one below stays put
    for _ = 1, 100 do
      f[4]._scripts.OnUpdate(f[4], 0.05)
      f[5]._scripts.OnUpdate(f[5], 0.05)
    end
    assert.are.equal(y2, f[4].y)
    assert.are.equal(y3, select(5, f[5]:GetPoint(1)))
  end)

  it("test 5 picks five different items at random, a different set each time", function()
    local ns, env = H.load()
    local seen = {}
    for _ = 1, 12 do
      env.SlashCmdList.GFSROLL("test 5")
      local ids, distinct = {}, 0
      for i = 1, 5 do
        local id = ns.testFrames[i].link:match("item:(%d+)")
        if not ids[id] then distinct = distinct + 1 end
        ids[id] = true
      end
      assert.are.equal(5, distinct)
      local key = {}
      for id in pairs(ids) do key[#key + 1] = id end
      table.sort(key)
      seen[table.concat(key, ",")] = true
    end
    local n = 0
    for _ in pairs(seen) do n = n + 1 end
    assert.is_true(n > 1)
  end)

  it("is drawn at the game's roll window size, with playable Need / Greed / Pass buttons", function()
    local ns, env = H.load()
    env.SlashCmdList.GFSROLL("test")
    local f = ns.testFrames[1]
    local w, h = f:GetSize()
    assert.are.same({ 277, 67 }, { w, h })
    assert.are.equal(3, #f.buttons)
    H.runTimers()
    local need = f.buttons[1]
    assert.has_no.errors(function() need._scripts.OnClick(need) end) -- no real roll
    assert.are.equal("need", rollsByName(f.drop).Panda.state)
    H.runTimers() -- the slow player chooses
    assert.is_truthy(f.drop.winner)
    assert.matches("gagne", ns.bars[f].text:GetText(), 1, true)
  end)
end)

describe("bar under each roll", function()
  local ns, env
  before_each(function() ns, env = H.load() end)

  local function bar(i) return ns.bars[ns.testFrames[i or 1]] end

  it("says how many players are choosing when the roll appears", function()
    env.SlashCmdList.GFSROLL("test")
    assert.are.equal("5 joueurs choisissent", bar().text:GetText())
    local _, rel, relPoint = bar():GetPoint(1)
    assert.are.equal(ns.testFrames[1], rel)
    assert.are.equal("BOTTOMLEFT", relPoint)
  end)

  it("uses the group size before any data arrived", function()
    env.GetNumGroupMembers = function() return 3 end
    local f = env.CreateFrame("Frame")
    ns.UpdateRollFrame(f, nil)
    assert.are.equal("3 joueurs choisissent", ns.bars[f].text:GetText())
    env.GetNumGroupMembers = function() return 0 end
    ns.UpdateRollFrame(f, nil)
    assert.are.equal("1 joueur choisit", ns.bars[f].text:GetText())
  end)

  it("counts the choices with the roll icons", function()
    env.SlashCmdList.GFSROLL("test")
    H.runTimers() -- roll 1: Arwyn pass, Brogar pass, Célia need (Dorn waits for you)
    local text = bar().text:GetText()
    assert.matches(ns.STATE_ICON.need .. " 1", text, 1, true)
    assert.matches(ns.STATE_ICON.greed .. " 0", text, 1, true)
    assert.matches(ns.STATE_ICON.pass .. " 2", text, 1, true)
    ns.TestChoose(ns.testFrames[1], "pass")
    H.runTimers() -- Dorn: greed
    text = bar().text:GetText()
    assert.matches("Célia", text, 1, true) -- decided
  end)

  it("shows the winner, their roll and their choice", function()
    env.SlashCmdList.GFSROLL("test")
    H.runTimers()
    ns.TestChoose(ns.testFrames[1], "pass")
    H.runTimers()
    local d = ns.testFrames[1].drop
    local text = bar().text:GetText()
    assert.matches("Célia", text, 1, true)
    assert.matches("gagne " .. rollsByName(d)["Célia"].roll, text, 1, true)
    assert.matches(ns.STATE_ICON.need, text, 1, true)
  end)

  it("says when everyone passed", function()
    env.SlashCmdList.GFSROLL("test 3")
    H.runTimers()
    ns.TestChoose(ns.testFrames[3], "pass")
    H.runTimers()
    assert.matches("Tout le monde a passé", bar(3).text:GetText(), 1, true)
  end)

  it("leaves with the roll frame when the list of recent rolls is on", function()
    env.SlashCmdList.GFSROLL("test")
    local f = ns.testFrames[1]
    assert.is_true(bar():IsShown())
    f:Hide() -- the game hides the roll frame when everyone has chosen
    assert.is_false(bar():IsShown())
    assert.is_false(bar().list:IsShown())
  end)

  it("leaves with the roll frame with the list of recent rolls turned off too", function()
    ns.SetFeed(false)
    env.SlashCmdList.GFSROLL("test")
    ns.testFrames[1]:Hide()
    assert.is_false(bar():IsShown())
  end)

  it("goes away 10 s after the result when the roll frame stays up", function()
    env.SlashCmdList.GFSROLL("test")
    local f = ns.testFrames[1]
    H.runTimers()
    H.timers = {}
    ns.TestChoose(f, "pass")
    ns.TestTimeout(f) -- decided now, the frame still up
    local delays = {}
    for _, t in ipairs(H.timers) do delays[t[1]] = true end
    assert.is_true(delays[10])
    assert.is_true(bar():IsShown())
    H.runTimers()
    assert.is_false(bar():IsShown())
  end)

  it("shows who chose what from the start, and a click hides it, a second shows it again", function()
    env.SlashCmdList.GFSROLL("test")
    H.runTimers()
    local b = bar()
    assert.is_true(b.list:IsShown())
    assert.are.equal(4, b.list.shownEntries) -- 3 players + "still choosing: 2" (you and the slow one)
    b._scripts.OnClick(b)
    assert.is_false(b.list:IsShown())
    b._scripts.OnClick(b)
    assert.is_true(b.list:IsShown())
  end)

  it("keeps the list closed until a click when it is not always shown", function()
    env.GFS_RollDB.settings.listAlways = false
    env.SlashCmdList.GFSROLL("test")
    local b = bar()
    assert.is_false(b.list:IsShown())
    b._scripts.OnClick(b)
    assert.is_true(b.list:IsShown())
  end)

  it("opens and closes every list when the setting changes", function()
    env.SlashCmdList.GFSROLL("test")
    local b = bar()
    ns.SetListAlways(false)
    assert.is_false(b.list:IsShown())
    ns.SetListAlways(true)
    assert.is_true(b.list:IsShown())
  end)

  it("keeps the detail list up to date while open", function()
    env.SlashCmdList.GFSROLL("test")
    local b = bar()
    assert.are.equal(1, b.list.shownEntries) -- everyone still choosing
    H.runTimers()
    assert.are.equal(4, b.list.shownEntries)
  end)

  it("leaves room for the bar between stacked test rolls", function()
    env.SlashCmdList.GFSROLL("test 2")
    local y1 = select(5, ns.testFrames[1]:GetPoint(1))
    local y2 = select(5, ns.testFrames[2]:GetPoint(1))
    local _, h = ns.testFrames[1]:GetSize()
    assert.is_true(y2 - y1 >= h + 22) -- frame + bar, no overlap
    assert.are.equal(100, y2 - y1) -- the game's own slot height
  end)

  it("goes away when turned off", function()
    env.SlashCmdList.GFSROLL("test")
    env.SlashCmdList.GFSROLL("attach")
    assert.is_false(bar():IsShown())
  end)

  it("shows under the game's roll frames", function()
    local frame = env.CreateFrame("Frame", "GroupLootFrame1")
    frame.rollID = 7
    env.GetLootRollItemLink = function() return LINK end
    env.GFS_RollDB.settings.source = "chat"
    H.fire("START_LOOT_ROLL", 7, 60)
    ns.RefreshRollFrames()
    H.fire("CHAT_MSG_LOOT", "Zed a passé pour : " .. LINK)
    assert.matches(ns.STATE_ICON.pass .. " 1", ns.bars[frame].text:GetText(), 1, true)
  end)

  it("shows under Forever's roll windows (GroupLootContainer.rollFrames)", function()
    local frame = env.CreateFrame("Frame")
    frame.rollID = 8
    env.GroupLootContainer.rollFrames = { frame }
    env.GroupLootContainer_Update = function() end
    env.GetLootRollItemLink = function() return LINK end
    env.GFS_RollDB.settings.source = "chat"
    H.fire("START_LOOT_ROLL", 8, 60)
    ns.RefreshRollFrames()
    assert.is_function(H.globalHooks.GroupLootContainer_Update)
    H.fire("CHAT_MSG_LOOT", "Zed a passé pour : " .. LINK)
    assert.matches(ns.STATE_ICON.pass .. " 1", ns.bars[frame].text:GetText(), 1, true)
  end)
end)

describe("recommendation", function()
  local ns, env
  -- items: link -> { info (as C_Item.GetItemInfo returns it), stats }
  local ITEMS
  local worn
  local ITEMS_ROBE
  local function item(id, quality, minLevel, equipLoc, classID, subclassID, stats)
    local link = ("|cff1eff00|Hitem:%d::::::::|h[Item %d]|h|r"):format(id, id)
    ITEMS[link] = { { "Item " .. id, link, quality, 20, minLevel, "", "", 1, equipLoc, 0, 0, classID, subclassID }, stats or {} }
    return link
  end

  before_each(function()
    ns, env = H.load()
    ITEMS, worn = {}, {}
    env.UnitLevel = function() return 30 end
    env.C_Item = {
      GetItemInfo = function(link) local i = ITEMS[link]; if i then return unpack(i[1]) end end,
      GetItemStats = function(link) return ITEMS[link] and ITEMS[link][2] end,
    }
    env.GetInventoryItemLink = function(_, slot) return worn[slot] end
    env.GetProfessions = function() return 1, 2 end
    env.GetProfessionInfo = function(i) return "x", nil, 1, 1, 1, 1, ({ 197, 333 })[i] end
  end)

  it("needs an upgrade for the chosen spec", function()
    worn[5] = item(1, 2, 20, "INVTYPE_ROBE", 4, 1, { ITEM_MOD_INTELLECT_SHORT = 5 })
    local robe = item(2, 2, 25, "INVTYPE_ROBE", 4, 1, { ITEM_MOD_INTELLECT_SHORT = 8, ITEM_MOD_STAMINA_SHORT = 4 })
    local a = ns.Advise(robe)
    assert.are.equal("need", a.choice)
    assert.matches("Amélioration", a.reason, 1, true)
  end)

  it("greeds a worse item", function()
    worn[5] = item(1, 2, 20, "INVTYPE_ROBE", 4, 1, { ITEM_MOD_INTELLECT_SHORT = 12 })
    local robe = item(2, 2, 25, "INVTYPE_ROBE", 4, 1, { ITEM_MOD_INTELLECT_SHORT = 6 })
    assert.are.equal("greed", ns.Advise(robe).choice)
  end)

  it("greeds armour and weapons the class can't use, and gear above its level", function()
    assert.matches("ne peut pas", ns.Advise(item(3, 2, 20, "INVTYPE_CHEST", 4, 3, { ITEM_MOD_INTELLECT_SHORT = 9 })).reason)
    assert.are.equal("greed", ns.Advise(item(4, 3, 20, "INVTYPE_2HWEAPON", 2, 8, { ITEM_MOD_INTELLECT_SHORT = 9 })).choice)
  end)

  it("needs an upgrade above your level too, saying from which level", function()
    local a = ns.Advise(item(5, 2, 40, "INVTYPE_HEAD", 4, 1, { ITEM_MOD_INTELLECT_SHORT = 9 }))
    assert.are.equal("need", a.choice)
    assert.matches("niveau 40 requis", a.reason, 1, true)
    assert.is_true(a.later)
  end)

  it("judges armour for later at the level it can be worn (mail at 40)", function()
    env.UnitClass = function() return "Chasseur", "HUNTER" end
    env.UnitLevel = function() return 38 end
    worn[5] = item(1, 2, 30, "INVTYPE_CHEST", 4, 2, { ITEM_MOD_AGILITY_SHORT = 5 })
    assert.are.equal("need", ns.Advise(item(11, 2, 40, "INVTYPE_CHEST", 4, 3, { ITEM_MOD_AGILITY_SHORT = 12 })).choice)
  end)

  it("greeds lighter armour than the class wears", function()
    env.UnitClass = function() return "Paladin", "PALADIN" end
    assert.matches("plus légère", ns.Advise(item(6, 2, 20, "INVTYPE_CHEST", 4, 2, { ITEM_MOD_STRENGTH_SHORT = 9 })).reason)
  end)

  it("needs into an empty slot when the item helps", function()
    assert.are.equal("need", ns.Advise(item(7, 2, 20, "INVTYPE_FINGER", 4, 0, { ITEM_MOD_INTELLECT_SHORT = 3 })).choice)
  end)

  it("needs recipes and materials for your professions, greeds the others", function()
    assert.are.equal("need", ns.Advise(item(8, 2, 0, "", 9, 2)).choice) -- tailoring recipe
    assert.are.equal("greed", ns.Advise(item(9, 2, 0, "", 9, 1)).choice) -- leatherworking recipe
    local cloth = ns.Advise(item(10, 1, 0, "", 7, 5))
    assert.are.equal("need", cloth.choice) -- tailoring
    assert.matches("Couture", cloth.reason, 1, true)
    assert.are.equal("greed", ns.Advise(item(12, 1, 0, "", 7, 9)).choice) -- herb, no alchemy
  end)

  it("uses the spec chosen for this character", function()
    env.UnitClass = function() return "Paladin", "PALADIN" end
    worn[5] = item(1, 2, 20, "INVTYPE_CHEST", 4, 3, { ITEM_MOD_STRENGTH_SHORT = 10 })
    local caster = item(2, 2, 20, "INVTYPE_CHEST", 4, 3, { ITEM_MOD_INTELLECT_SHORT = 12 })
    env.SlashCmdList.GFSROLL("spec 3") -- Vindicte
    assert.are.equal("greed", ns.Advise(caster).choice)
    env.SlashCmdList.GFSROLL("spec 1") -- Sacré
    assert.are.equal("need", ns.Advise(caster).choice)
    assert.are.equal(1, env.GFS_RollDB.specs["Panda-"] or env.GFS_RollDB.specs["Panda-" .. (env.GetRealmName and env.GetRealmName() or "")])
  end)

  it("flags a Greed item that is an upgrade for another spec of the class", function()
    env.UnitClass = function() return "Paladin", "PALADIN" end
    worn[16] = item(1, 2, 18, "INVTYPE_WEAPON", 2, 4, { ITEM_MOD_STAMINA_SHORT = 4, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 15 })
    local mace = item(2, 2, 28, "INVTYPE_WEAPON", 2, 4, { ITEM_MOD_STRENGTH_SHORT = 2, ITEM_MOD_AGILITY_SHORT = 2,
      ITEM_MOD_STAMINA_SHORT = 4, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 17 })
    env.SlashCmdList.GFSROLL("spec 1") -- Holy: strength and weapon damage don't count
    local a = ns.Advise(mace)
    assert.are.equal("greed", a.choice)
    assert.is_truthy(a.other) -- Protection or Retribution, whichever gains most
    local win = env.CreateFrame("Frame")
    win:SetSize(277, 67)
    ns.ShowAdvice(win, mace)
    assert.are.same({ 0.3, 0.7, 1 }, ns.adviceTags[win].tex._color)
    env.SlashCmdList.GFSROLL("spec 3") -- Retribution: a plain upgrade
    assert.are.equal("need", ns.Advise(mace).choice)
  end)

  it("glows on the recommended button of the test rolls, and not when turned off", function()
    env.C_Item.GetItemInfo = function()
      return "Pierre de foyer", "|cffffffff|Hitem:6948::::::::|h[Pierre de foyer]|h|r", 1, 1, 0, "", "", 1, "", 0, 0, 15, 0
    end
    env.SlashCmdList.GFSROLL("test")
    local f = ns.testFrames[1]
    local glow = ns.adviceTags[f]
    assert.is_truthy(glow)
    assert.is_true(glow:IsShown())
    assert.are.equal("greed", glow.advice.choice) -- a hearthstone is not gear
    local _, rel = glow:GetPoint(1)
    assert.are.equal(f.buttons[2], rel) -- the Greed button
    env.GFS_RollDB.settings.advice = false
    ns.RefreshAdvice()
    assert.is_false(glow:IsShown())
  end)

  it("finds the Need and Greed buttons of a window by name, else estimates their place", function()
    local win = env.CreateFrame("Frame")
    win:SetSize(277, 67)
    local need = env.CreateFrame("Button")
    win.NeedButton = need
    ITEMS_ROBE = item(2, 2, 25, "INVTYPE_ROBE", 4, 1, { ITEM_MOD_INTELLECT_SHORT = 8 })
    ns.ShowAdvice(win, ITEMS_ROBE)
    local _, rel = ns.adviceTags[win]:GetPoint(1)
    assert.are.equal(need, rel)
    local bare = env.CreateFrame("Frame")
    bare:SetSize(277, 67)
    ns.ShowAdvice(bare, ITEMS_ROBE)
    local _, rel2 = ns.adviceTags[bare]:GetPoint(1)
    assert.are.equal(bare, rel2)
  end)

  it("has an options page with the class's specs", function()
    env.SlashCmdList.GFSROLL("")
    assert.are.equal("Recommandation", H.subcategory.name)
  end)

  it("explains an item in the chat, keeping the link's case", function()
    local robe = item(2, 2, 25, "INVTYPE_ROBE", 4, 1, { ITEM_MOD_INTELLECT_SHORT = 8 })
    env.SlashCmdList.GFSROLL("advice " .. robe)
    assert.matches("Besoin", table.concat(H.printed, "\n"), 1, true)
  end)
end)

describe("windows diagnostic", function()
  it("lists the roll windows it can see, including loose children of the container", function()
    local ns, env = H.load()
    local frame = env.CreateFrame("Frame")
    frame.rollID = 3
    env.GroupLootContainer.GetChildren = function() return frame end
    env.SlashCmdList.GFSROLL("windows")
    local out = table.concat(H.printed, "\n")
    assert.matches("1 roll window", out, 1, true)
    assert.matches("rollID=3", out, 1, true)
    assert.is_truthy(ns)
  end)
end)

describe("list of recent rolls", function()
  local ns, env
  before_each(function()
    ns, env = H.load()
    env.UIParent._width, env.UIParent._height = 1600, 1000
    ns.SetSpec(1) -- no "choose your spec" box (tested on its own)
  end)

  local function btn() return ns.feedButton() end
  -- the button (36 px) centred on x, y
  local function at(x, y)
    local b = btn()
    b.GetLeft, b.GetRight = function() return x - 18 end, function() return x + 18 end
    b.GetBottom, b.GetTop = function() return y - 18 end, function() return y + 18 end
  end
  -- plays test roll i to its end: the others choose, you pass
  local function finish(i)
    H.runTimers()
    ns.TestChoose(ns.testFrames[i or 1], "pass")
    H.runTimers() -- the slow player chooses after you
  end

  it("puts a closed button on screen, without a badge", function()
    assert.is_true(btn():IsShown())
    assert.is_false(btn().badge:IsShown())
    assert.is_nil(ns.feedList())
  end)

  it("counts the results that came in while closed, until the list is opened", function()
    env.SlashCmdList.GFSROLL("test 2")
    finish(1)
    assert.are.equal(1, ns.UnreadCount())
    assert.are.equal("1", btn().badge.text:GetText())
    ns.TestChoose(ns.testFrames[2], "pass")
    H.runTimers()
    assert.are.equal("2", btn().badge.text:GetText())
    btn()._scripts.OnClick(btn())
    assert.is_true(ns.feedList():IsShown())
    assert.are.equal(0, ns.UnreadCount())
    assert.is_false(btn().badge:IsShown())
  end)

  it("does not count a result that comes in while the list is open", function()
    ns.SetFeedOpen(true)
    env.SlashCmdList.GFSROLL("test")
    finish()
    assert.are.equal(0, ns.UnreadCount())
  end)

  it("shows 99+ past 99", function()
    for i = 1, 120 do
      local d = ns.RC:NewDrop("k" .. i, LINK)
      d.winner = "Zed"
      ns.FeedOnDropChanged(d)
    end
    assert.are.equal("99+", btn().badge.text:GetText())
  end)

  it("shows one box per item: the winner, then one line per player with their choice's icon", function()
    env.SlashCmdList.GFSROLL("test")
    finish() -- Arwyn pass, Brogar pass, Célia need, Dorn greed, you pass
    ns.SetFeedOpen(true)
    local e = ns.feedEntries[1]
    assert.are.equal(ns.testFrames[1].drop, e.drop)
    assert.matches("Célia", e.result:GetText(), 1, true)
    assert.are.equal(5, e.lineCount) -- one per player
    local first = e.groups[1].name:GetText() -- the winner first
    assert.are.equal(1, first:find(ns.STATE_ICON.need, 1, true))
    assert.matches("Célia", first, 1, true)
    assert.are.equal(tostring(rollsByName(e.drop)["Célia"].roll), e.groups[1].roll:GetText())
    assert.are.equal(1, e.groups[2].name:GetText():find(ns.STATE_ICON.greed, 1, true))
    assert.matches("Dorn", e.groups[2].name:GetText(), 1, true)
    for k = 3, 5 do assert.are.equal(1, e.groups[k].name:GetText():find(ns.STATE_ICON.pass, 1, true)) end
  end)

  it("says a roll is in progress and how many are still choosing", function()
    env.SlashCmdList.GFSROLL("test")
    local result = ns.FeedLines(ns.testFrames[1].drop)
    assert.matches("En cours", result, 1, true)
    assert.matches("5 en attente", result, 1, true)
  end)

  it("puts the newest roll on top, whichever way the list opens", function()
    for i = 1, 3 do ns.RC:NewDrop("k" .. i, LINK) end
    local h = env.GFS_RollDB.history
    at(1500, 900) -- top right
    ns.SetFeedOpen(true)
    assert.are.same({ "down", "left" }, { ns.FeedDirections() })
    assert.are.equal(h[3], ns.feedList().shownDrops[1])
    at(100, 100) -- bottom left
    ns.FeedRefresh()
    assert.are.same({ "up", "right" }, { ns.FeedDirections() })
    assert.are.equal(h[3], ns.feedList().shownDrops[1])
    local point, rel, relPoint = ns.feedList():GetPoint(1)
    assert.are.same({ "BOTTOMLEFT", btn(), "TOPLEFT" }, { point, rel, relPoint })
  end)

  it("opens the way set in the options, wherever the button is (when there is room)", function()
    at(100, 400) -- lower left: automatic would be up and right
    assert.are.equal("up", ns.CycleFeedDirection("feedV"))
    assert.are.equal("down", ns.CycleFeedDirection("feedV"))
    assert.are.equal("left", ns.CycleFeedDirection("feedH"))
    assert.are.same({ "down", "left" }, { ns.FeedDirections() })
    assert.are.equal("right", ns.CycleFeedDirection("feedH"))
    assert.are.equal("auto", ns.CycleFeedDirection("feedH"))
  end)

  it("keeps the last rolls only, as many as set", function()
    for i = 1, 30 do ns.RC:NewDrop("k" .. i, LINK) end
    assert.are.equal(20, #ns.FeedDrops())
    ns.SetFeedSize(5)
    assert.are.equal(5, #ns.FeedDrops())
    assert.are.equal(env.GFS_RollDB.history[30], ns.FeedDrops()[1])
  end)

  it("Clear empties the list and closes it, but keeps the history", function()
    for i = 1, 3 do ns.RC:NewDrop("k" .. i, LINK) end
    ns.SetFeedOpen(true)
    local clear = ns.feedList().clear
    clear._scripts.OnClick(clear)
    assert.is_false(ns.feedList():IsShown())
    assert.is_false(env.GFS_RollDB.settings.feedOpen)
    assert.are.equal(0, #ns.FeedDrops())
    assert.are.equal(3, #env.GFS_RollDB.history)
    ns.SetFeedOpen(true)
    assert.are.equal(0, #ns.feedList().shownDrops)
    assert.is_true(ns.feedList().empty:IsShown())
    ns.RC:NewDrop("k4", LINK)
    assert.are.equal(1, #ns.FeedDrops())
  end)

  it("moves with shift + drag only, saves the place, and the drag is not a click", function()
    local b = btn()
    b._scripts.OnMouseDown(b)
    b._scripts.OnDragStart(b) -- no shift
    b._scripts.OnDragStop(b)
    assert.is_nil(env.GFS_RollDB.settings.feedPos)
    b._scripts.OnClick(b)
    assert.is_true(ns.feedList():IsShown()) -- a plain click toggles
    env.IsShiftKeyDown = function() return true end
    b._scripts.OnMouseDown(b)
    b._scripts.OnDragStart(b)
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", env.UIParent, "TOPLEFT", 40, -60)
    b._scripts.OnDragStop(b)
    b._scripts.OnClick(b) -- the button released at the end of the drag
    assert.are.same({ "TOPLEFT", "TOPLEFT", 40, -60 }, env.GFS_RollDB.settings.feedPos)
    assert.is_true(ns.feedList():IsShown()) -- still open
    ns.ResetFeedPosition()
    assert.is_nil(env.GFS_RollDB.settings.feedPos)
  end)

  it("goes in the bar beside the chat, without GFS Chat too, and stays there", function()
    ns, env = H.load({ chat = true })
    local b = btn()
    env.GFS_RollDB.settings.feedPos = { "BOTTOM", "BOTTOM", 416, 233 } -- moved before
    ns.PlaceFeedButton()
    local function inBar()
      local point, frame, relPoint = b:GetPoint(1)
      assert.are.same({ "TOP", "TOP" }, { point, relPoint })
      assert.are.equal(env.GFS_ChatBar:Frame(), frame)
      assert.are.equal(22, (b:GetSize()))
    end
    inBar()
    env.IsShiftKeyDown = function() return true end
    b._scripts.OnMouseDown(b)
    b._scripts.OnDragStart(b)
    b._scripts.OnDragStop(b)
    b._scripts.OnClick(b) -- only a click
    inBar()
    assert.is_true(ns.feedList():IsShown())
    ns.SetFeed(false)
    assert.is_false(b:IsShown())
    ns.SetFeed(true)
    assert.is_true(b:IsShown())
    -- the game hides its bar (gamepad, another chat addon): its own place again
    env.ChatFrame1.buttonFrame:Hide()
    ns.PlaceFeedButton()
    assert.are.same({ "BOTTOM", env.UIParent, "BOTTOM", 416, 233 }, { b:GetPoint(1) })
    assert.are.equal(36, (b:GetSize()))
    assert.is_true(b:IsShown())
  end)

  it("opens above the chat's tabs from the bar beside the chat", function()
    ns, env = H.load({ chat = true })
    env.UIParent._width, env.UIParent._height = 1600, 1000
    ns.SetSpec(1)
    local dock = env.CreateFrame("Frame")
    env.GENERAL_CHAT_DOCK = dock
    local top = 400
    dock.GetTop, dock.GetLeft = function() return top end, function() return 40 end
    at(20, 150)
    ns.SetFeedOpen(true)
    local point, rel, relPoint = ns.feedList():GetPoint(1)
    assert.are.same({ "BOTTOMLEFT", "TOPLEFT" }, { point, relPoint })
    assert.are.equal(dock, rel)
    top = 990 -- a chat at the top of the screen: under the button
    at(20, 800)
    ns.FeedRefresh()
    assert.are.equal(btn(), (select(2, ns.feedList():GetPoint(1))))
  end)

  it("says what it is on hover in the bar beside the chat", function()
    ns, env = H.load({ chat = true })
    local b = btn()
    local title
    env.GameTooltip.SetText = function(_, text) title = text end
    b._scripts.OnEnter(b)
    assert.is_true(b.tooltipShown)
    assert.are.equal("Derniers jets", title)
    b._scripts.OnLeave(b)
    assert.is_false(b.tooltipShown)
  end)

  it("hovering does nothing, unless a roll goes on after your choice: then a watch and a tooltip", function()
    local b = btn()
    env.SlashCmdList.GFSROLL("test")
    b._scripts.OnEnter(b)
    assert.is_falsy(b.tooltipShown) -- you have not chosen yet
    assert.is_false(b.watch:IsShown())
    ns.TestChoose(ns.testFrames[1], "need") -- the test window stays, the others still choose
    assert.is_true(b.watch:IsShown())
    b._scripts.OnEnter(b)
    assert.is_true(b.tooltipShown)
    b._scripts.OnLeave(b)
    ns.testFrames[1]:Hide() -- the window gone: still shown
    assert.is_true(b.watch:IsShown())
    b._scripts.OnEnter(b)
    assert.is_true(b.tooltipShown)
    b._scripts.OnLeave(b)
    H.runTimers() -- the slow player chooses 4 s after you: the roll is over
    assert.is_truthy(ns.testFrames[1].drop.winner or ns.testFrames[1].drop.allPassed)
    assert.is_false(b.watch:IsShown())
    b._scripts.OnEnter(b)
    assert.is_false(b.tooltipShown)
  end)

  it("/gfsroll feed opens and closes the list", function()
    env.SlashCmdList.GFSROLL("feed")
    assert.is_true(ns.feedList():IsShown())
    assert.is_true(env.GFS_RollDB.settings.feedOpen)
    env.SlashCmdList.GFSROLL("feed")
    assert.is_false(ns.feedList():IsShown())
  end)

  it("is turned off and on from its options page", function()
    ns.OpenOptions()
    local page = H.subcategories[2]
    assert.are.equal("Derniers jets", page.name)
    page.panel._scripts.OnShow(page.panel)
    local cb = H.widgets("UICheckButtonTemplate")[11]
    assert.is_true(cb:GetChecked())
    cb:SetChecked(false)
    cb._scripts.OnClick(cb)
    assert.is_false(btn():IsShown())
    assert.is_false(env.GFS_RollDB.settings.feed)
    cb:SetChecked(true)
    cb._scripts.OnClick(cb)
    assert.is_true(btn():IsShown())
  end)
end)

describe("list of recent rolls: layout", function()
  local ns, env
  before_each(function()
    ns, env = H.load()
    env.UIParent._width, env.UIParent._height = 1600, 1000
    ns.SetSpec(1) -- no "choose your spec" box (tested on its own)
  end)

  local function btn() return ns.feedButton() end
  local function at(x, y)
    local b = btn()
    b.GetLeft, b.GetRight = function() return x - 18 end, function() return x + 18 end
    b.GetBottom, b.GetTop = function() return y - 18 end, function() return y + 18 end
  end
  local function drops(n) -- n rolls of a group of five
    for i = 1, n do
      local d = ns.RC:NewDrop("k" .. i, LINK)
      for p = 1, 5 do ns.RC:SetRoll(d, "P" .. p, "MAGE", "pass") end
    end
  end

  it("sits right of the loot roll windows until moved", function()
    local point, rel, relPoint = btn():GetPoint(1)
    assert.are.same({ "BOTTOMLEFT", env.GFS_RollRollAnchor, "BOTTOMRIGHT" }, { point, rel, relPoint })
  end)

  it("gives every box as many lines as the biggest group, 10 at most, then +N", function()
    local small = ns.RC:NewDrop("a", LINK)
    ns.RC:SetRoll(small, "Zed", "WARRIOR", "need", 50)
    local big = ns.RC:NewDrop("b", LINK)
    for i = 1, 4 do ns.RC:SetRoll(big, "P" .. i, "MAGE", "greed", i) end
    ns.SetFeedOpen(true)
    local e = ns.feedEntries
    assert.are.equal(e[1]:GetHeight(), e[2]:GetHeight()) -- 1 player and 4 players: same height
    assert.are.equal(1, e[2].lineCount)
    for i = 5, 25 do ns.RC:SetRoll(big, "P" .. i, "MAGE", "pass") end -- a raid
    ns.FeedRefresh()
    assert.are.equal(10, e[1].lineCount)
    assert.matches("+16 autres", e[1].groups[10].name:GetText(), 1, true)
  end)

  it("shows 5 at once and keeps its height while scrolling, with a scroll bar", function()
    drops(12)
    at(800, 300)
    ns.SetFeedOpen(true)
    local l = ns.feedList()
    assert.are.equal(5, #l.shownDrops)
    local h = l:GetHeight()
    assert.is_true(l.scroll:IsShown())
    local hist = env.GFS_RollDB.history
    for _ = 1, 3 do l._scripts.OnMouseWheel(l, -1) end -- wheel down: older rolls, even opening up
    assert.are.equal(h, l:GetHeight())
    assert.are.equal(hist[12 - 3], l.shownDrops[1]) -- 3 newer ones scrolled past
    l._scripts.OnMouseWheel(l, 1)
    assert.are.equal(hist[12 - 2], l.shownDrops[1])
    l.scroll:SetValue(7) -- bottom of the bar: the oldest
    assert.are.equal(hist[5], l.shownDrops[1])
    assert.are.equal(hist[1], l.shownDrops[5])
    l.scroll:SetValue(0) -- top: the newest
    assert.are.equal(hist[12], l.shownDrops[1])
    assert.are.equal(h, l:GetHeight())
  end)

  it("has no scroll bar when everything fits", function()
    drops(3)
    ns.SetFeedOpen(true)
    assert.are.equal(3, #ns.feedList().shownDrops)
    assert.is_false(ns.feedList().scroll:IsShown())
  end)

  it("shows as many at once as set", function()
    drops(12)
    ns.SetFeedVisible(2)
    ns.SetFeedOpen(true)
    assert.are.equal(2, #ns.feedList().shownDrops)
  end)

  it("never covers the button near the top of the screen: opens down, or shows fewer boxes", function()
    drops(12)
    env.GFS_RollDB.settings.feedV = "up" -- forced up, but only 56 px above the button: down instead
    at(800, 922)
    ns.SetFeedOpen(true)
    local l = ns.feedList()
    assert.are.equal("down", (ns.FeedDirections()))
    assert.are.equal(5, #l.shownDrops)
    at(800, 300) -- forced down, 278 px below: two boxes of five players fit
    env.GFS_RollDB.settings.feedV = "down"
    ns.FeedRefresh()
    assert.are.equal("down", (ns.FeedDirections()))
    assert.are.equal(2, #l.shownDrops)
    assert.is_true(l:GetHeight() <= 278)
    env.GFS_RollDB.settings.feedV = "auto"
    at(800, 450) -- lower half, but not enough room below for 5 boxes
    ns.FeedRefresh()
    assert.are.equal("up", (ns.FeedDirections()))
    at(800, 200) -- room above
    ns.FeedRefresh()
    assert.are.equal("up", (ns.FeedDirections()))
    assert.are.equal(5, #l.shownDrops)
  end)

  it("extends to the left only when it would not fit on the right", function()
    at(1200, 500)
    assert.are.equal("right", select(2, ns.FeedDirections()))
    at(1500, 500)
    assert.are.equal("left", select(2, ns.FeedDirections()))
  end)
end)

describe("choosing the spec from the list of recent rolls", function()
  local ns, env
  before_each(function()
    ns, env = H.load()
    env.UIParent._width, env.UIParent._height = 1600, 1000
    env.GFS_RollDB.settings.advice = false
  end)

  local function btn() return ns.feedButton() end

  it("asks for the spec while none is chosen: on the badge, then a box with one button per spec", function()
    assert.is_true(ns.SpecPrompt())
    assert.are.equal("1", btn().badge.text:GetText())
    ns.SetFeedOpen(true)
    assert.is_false(btn().badge:IsShown()) -- seen
    local box = ns.feedList().prompt
    assert.is_true(box:IsShown())
    assert.are.equal(3, #box.buttons) -- mage: arcane, fire, frost
    assert.are.equal("Givre", box.buttons[3]:GetText())
  end)

  it("choosing a spec in the box sets it, turns the recommendation on and removes the box", function()
    ns.SetFeedOpen(true)
    local l = ns.feedList()
    local h = l:GetHeight()
    local b = l.prompt.buttons[2]
    b._scripts.OnClick(b)
    assert.are.same({ 2, true }, { ns.GetSpec() })
    assert.is_true(env.GFS_RollDB.settings.advice)
    assert.is_false(ns.SpecPrompt())
    assert.is_false(l.prompt:IsShown())
    assert.is_true(l:GetHeight() < h)
    assert.are.same({}, H.printed) -- nothing in the chat
  end)

  it("goes away when the spec is chosen in the options too", function()
    ns.SetFeedOpen(true)
    ns.SetSpec(3)
    assert.is_false(ns.feedList().prompt:IsShown())
  end)

  it("has a small class icon in the header that opens the spec menu", function()
    ns.SetSpec(1)
    ns.SetFeedOpen(true)
    local icon = ns.feedList().spec
    assert.is_true(icon:IsShown())
    icon._scripts.OnClick(icon)
    local menu = ns.feedList().specMenu
    assert.is_true(menu:IsShown())
    assert.are.equal(3, #menu.buttons)
    assert.matches("UI-CheckBox-Check", menu.buttons[1]:GetText(), 1, true) -- the current one
    local frost = menu.buttons[3]
    frost._scripts.OnClick(frost)
    assert.is_false(menu:IsShown())
    assert.are.same({ 3, true }, { ns.GetSpec() })
    assert.is_true(env.GFS_RollDB.settings.advice)
    icon._scripts.OnClick(icon)
    assert.matches("UI-CheckBox-Check", menu.buttons[3]:GetText(), 1, true)
    icon._scripts.OnClick(icon) -- a second click closes it
    assert.is_false(menu:IsShown())
  end)
end)

describe("options filled in on the first visit", function()
  it("ticks the boxes as saved when the page is built, before any OnShow", function()
    local _, env = H.load() -- the options are never opened: no OnShow
    local b = H.widgets("UICheckButtonTemplate")
    assert.is_true(b[1]:GetChecked()) -- bar under each roll
    assert.is_true(b[2]:GetChecked()) -- list always shown
    assert.is_true(b[11]:GetChecked()) -- recent rolls button
    assert.is_true(env.GFS_RollDB ~= nil)
  end)

  it("fills the pages in again each time the Settings panel opens", function()
    local _, env = H.load({ settingsPanel = true })
    local b = H.widgets("UICheckButtonTemplate")
    env.GFS_RollDB.settings.attach = false
    env.SettingsPanel._scripts.OnShow(env.SettingsPanel)
    assert.is_false(b[1]:GetChecked())
  end)
end)

describe("what goes to the chat", function()
  it("writes nothing in the chat when a setting changes, only to answer a command", function()
    local ns, env = H.load()
    ns.SetAttach(false)
    ns.SetSource("chat")
    ns.SetDebug(true)
    ns.SetDebug(false)
    ns.ClearHistory()
    ns.ToggleMove()
    ns.ToggleMove()
    ns.ResetRollPosition()
    assert.are.same({}, H.printed)
    assert.are.same({ ns.L.MOVE_RESET }, H.warned)
    env.SlashCmdList.GFSROLL("attach")
    assert.are.equal(1, #H.printed)
    assert.is_true(env.GFS_RollDB.settings.attach)
  end)

  it("prints where the loot rolls and the button are", function()
    local _, env = H.load()
    env.GFS_RollDB.settings.rollPos = { "BOTTOM", "BOTTOM", 12.4, 287.6 }
    env.SlashCmdList.GFSROLL("positions")
    local line = H.printed[#H.printed]
    assert.matches('{ "BOTTOM", "BOTTOM", 12, 288 }', line, 1, true)
    assert.matches("par défaut", line, 1, true)
  end)
end)

describe("locales", function()
  it("has the same keys in every language as in English", function()
    local ns = H.load()
    local en = ns.Locales.enUS
    for lang, t in pairs(ns.Locales) do
      for k in pairs(en) do assert.is_not_nil(t[k], lang .. " misses " .. k) end
      for k in pairs(t) do assert.is_not_nil(en[k], lang .. " has " .. k .. ", English does not") end
    end
  end)
end)
