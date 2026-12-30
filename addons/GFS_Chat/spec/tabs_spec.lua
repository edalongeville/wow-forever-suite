local H = dofile("spec/helpers.lua")

local function groupTab(w)
  w[5] = { name = "groupe", shown = false, docked = 3, groups = { "PARTY" }, channels = {} }
end

describe("creating the tabs", function()
  it("writes the two windows, then reloads", function()
    local ns = H.load()
    H.windows[4].channels, H.windows[4].groups = { "General", 1 }, { "LOOT" } -- left by a closed window
    assert.is_true(ns.Tabs.Create())
    assert.is_true(H.reloaded)
    local w = H.windows
    assert.are.same({ "Group", "Guild" }, { w[4].name, w[5].name })
    assert.are.same({ 3, 4 }, { w[4].docked, w[5].docked })
    assert.are.same({ "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER", "RAID_WARNING", "INSTANCE_CHAT",
      "INSTANCE_CHAT_LEADER", "SAY", "EMOTE", "YELL" }, w[4].groups)
    assert.are.same({ "GUILD", "OFFICER", "GUILD_ACHIEVEMENT" }, w[5].groups)
    assert.are.same({}, w[4].channels)
    assert.are.equal(6, #w[1].groups) -- General is left as it was
    assert.are.same({ "Trade", 2 }, w[1].channels)
    assert.are.equal("popout", H.cvars.whisperMode) -- the player's own choice
    assert.are.equal(0, #ns.Tabs.Missing())
  end)

  it("keeps a tab the player already has", function()
    local ns = H.load({ locale = "frFR", windows = groupTab })
    assert.are.equal(5, ns.Tabs.Find("group"))
    ns.Tabs.Create()
    assert.are.same({ "PARTY" }, H.windows[5].groups)
    assert.are.same({ "Guilde", "" }, { H.windows[4].name, H.windows[6].name })
  end)

  it("does nothing without room", function()
    local ns = H.load({ windows = function(w) for id = 4, 9 do w[id].docked = id end end })
    assert.is_false(ns.Tabs.Create())
    assert.is_false(H.reloaded)
    assert.are.equal(6, #H.windows[1].groups)
  end)
end)

describe("the tabs by default", function()
  it("are written the first time, and come with the reload the player clicks", function()
    H.load()
    H.enter(true)
    assert.are.same({ "Group", "Guild" }, { H.windows[4].name, H.windows[5].name })
    assert.is_false(H.reloaded)
    assert.is_true(_G.GFS_ChatReload:IsShown())
    _G.GFS_ChatReload.reload._scripts.OnClick()
    assert.is_true(H.reloaded)
  end)

  it("stay closed once the player has closed them", function()
    H.load({ char = { made = 3 } })
    H.enter(true)
    assert.are.equal("", H.windows[4].name)
  end)
end)

describe("what earlier versions made", function()
  it("gets raid and instance chat in Group, and the guild back in General, once", function()
    local function windows(w)
      groupTab(w)
      w[1].groups = { "SAY" }
    end
    H.load({ locale = "frFR", windows = windows, char = { made = true, tabs = { group = 5, guild = 4 } } })
    H.enter(true)
    local function has(id) return table.concat(H.windows[id].groups, " ") end
    assert.are.equal("SAY GUILD OFFICER GUILD_ACHIEVEMENT", has(1))
    assert.truthy(has(5):find("RAID RAID_LEADER RAID_WARNING INSTANCE_CHAT", 1, true))
    assert.are.equal("", H.windows[4].name) -- a tab closed since is not made again
    assert.is_true(_G.GFS_ChatReload:IsShown())
    H.windows[1].groups = { "SAY" } -- the player's own choice, later
    H.enter(true)
    assert.are.equal("SAY", has(1))
  end)

  it("moves the whispers from Group to General, once", function()
    local ns = H.load({ char = { made = 2 }, windows = function(w)
      w[1].groups = { "SAY", "WHISPER" }
      w[5] = { name = "Group", docked = 3, groups = { "PARTY", "WHISPER", "YELL", "BN_WHISPER" }, channels = {} }
    end })
    H.enter(true)
    assert.are.same({ "PARTY", "YELL" }, H.windows[5].groups)
    assert.are.same({ "SAY", "WHISPER", "BN_WHISPER" }, H.windows[1].groups)
    assert.is_nil(ns.Tabs.Whispers())
    assert.is_true(_G.GFS_ChatReload:IsShown())
    H.windows[5].groups = { "PARTY", "WHISPER" } -- the player's own choice, later
    H.enter(true)
    assert.are.same({ "PARTY", "WHISPER" }, H.windows[5].groups)
  end)

  it("leaves General alone when the addon had not changed it", function()
    H.load({ locale = "frFR", windows = function(w) w[1].groups = { "SAY" } end, char = { made = true } })
    H.enter(true)
    assert.are.same({ "SAY" }, H.windows[1].groups)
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

  it("comes in a raid too", function()
    load()
    H.inside, H.place = true, "raid"
    H.enter()
    assert.are.equal(5, selected())
  end)

  it("can be turned off", function()
    load({ db = { autoGroup = false } })
    H.inside = true
    H.enter()
    assert.are.equal(1, selected())
  end)
end)
