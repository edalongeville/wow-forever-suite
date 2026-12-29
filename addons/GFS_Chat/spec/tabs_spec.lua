local H = dofile("spec/helpers.lua")

local function groupTab(w)
  w[5] = { name = "groupe", shown = false, docked = 3, groups = { "PARTY" }, channels = {} }
end

describe("creating the tabs", function()
  it("writes the three windows, then reloads", function()
    local ns = H.load()
    H.windows[4].channels, H.windows[4].groups = { "General", 1 }, { "LOOT" } -- left by a closed window
    assert.is_true(ns.Tabs.Create(true))
    assert.is_true(H.reloaded)
    local w = H.windows
    assert.are.same({ "Guild", "Whispers", "Group" }, { w[4].name, w[5].name, w[6].name })
    assert.are.same({ 3, 4, 5 }, { w[4].docked, w[5].docked, w[6].docked })
    assert.are.same({ "GUILD", "OFFICER", "GUILD_ACHIEVEMENT" }, w[4].groups)
    assert.are.same({}, w[4].channels)
    assert.are.same({ "SAY", "PARTY" }, w[1].groups) -- General lost the guild and the whispers only
    assert.are.same({ "Trade", 2 }, w[1].channels)
    assert.are.equal("inline", H.cvars.whisperMode)
    assert.are.equal(0, #ns.Tabs.Missing())
  end)

  it("leaves General alone when asked", function()
    H.load().Tabs.Create(false)
    assert.are.equal(6, #H.windows[1].groups)
  end)

  it("keeps a tab the player already has", function()
    local ns = H.load({ locale = "frFR", windows = groupTab })
    assert.are.equal(5, ns.Tabs.Find("group"))
    ns.Tabs.Create(true)
    assert.are.same({ "PARTY" }, H.windows[5].groups)
    assert.are.same({ "Guilde", "Privé", "" }, { H.windows[4].name, H.windows[6].name, H.windows[7].name })
  end)

  it("does nothing without room", function()
    local ns = H.load({ windows = function(w) for id = 4, 8 do w[id].docked = id end end })
    assert.is_false(ns.Tabs.Create(true))
    assert.is_false(H.reloaded)
    assert.are.equal(6, #H.windows[1].groups)
  end)
end)

describe("the group tab in instances", function()
  local function load(opts)
    opts = opts or {}
    opts.locale, opts.windows = "frFR", groupTab
    local ns = H.load(opts)
    for id = 1, 10 do _G["ChatFrame" .. id].isDocked = true end
    return ns
  end
  local function selected() return _G.GENERAL_CHAT_DOCK.selected:GetID() end

  it("shows on the way in, and gives the tab back on the way out", function()
    load()
    _G.GENERAL_CHAT_DOCK.selected = _G.ChatFrame4
    H.inside = true
    H.enter()
    assert.are.equal(5, selected())
    H.inside = false
    H.enter()
    assert.are.equal(4, selected())
  end)

  it("leaves the player's own choice alone", function()
    load()
    H.inside = true
    H.enter()
    _G.GENERAL_CHAT_DOCK.selected = _G.ChatFrame4
    H.enter() -- another floor
    assert.are.equal(4, selected())
    H.inside = false
    H.enter()
    assert.are.equal(4, selected())
  end)

  it("comes back after a reload inside, and still remembers the tab before", function()
    load({ char = { before = 4 } })
    H.inside = true
    H.enter(false, true)
    assert.are.equal(5, selected())
    H.inside = false
    H.enter()
    assert.are.equal(4, selected())
  end)

  it("can be turned off", function()
    load({ db = { autoGroup = false } })
    H.inside = true
    H.enter()
    assert.are.equal(1, selected())
  end)
end)
