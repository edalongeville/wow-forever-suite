local H = dofile("spec/helpers.lua")

local GUILD = "|Hchannel:GUILD|h[Guild]|h |Hplayer:Thrall:33:GUILD:|h[Thrall]|h: "

describe("a message", function()
  it("gets a short channel name, its link kept, once asked for", function()
    H.load()
    assert.are.equal(GUILD .. "hi", H.say(1, "CHAT_MSG_GUILD", GUILD .. "hi", "hi").message)
    H.load({ db = { shortNames = true } })
    assert.are.equal("|Hchannel:GUILD|h[G]|h |Hplayer:Thrall:33:GUILD:|h[Thrall]|h: hi [Guild]",
      H.say(1, "CHAT_MSG_GUILD", GUILD .. "hi [Guild]", "hi [Guild]").message)
    local trade = "|Hchannel:channel:2|h[2. Trade - City]|h [Thrall]: hi" -- its whole name
    assert.are.equal(trade, H.say(1, "CHAT_MSG_CHANNEL", trade, "hi").message)
  end)

  it("gets clickable web links, the game's own links left alone", function()
    local ns = H.load()
    local line = H.say(1, "CHAT_MSG_SAY", "T: see https://a.io/x?b=1, |Hitem:1|h[www.b.com x]|h", "x").message
    local link = line:match("|H(addon:[^|]+)|h%[https://a%.io/x%?b=1%]|h|r,")
    assert.is_not_nil(link)
    assert.truthy(line:find("|Hitem:1|h[www.b.com x]|h", 1, true))
    _G.SetItemRef(link)
    assert.are.equal("https://a.io/x?b=1", _G.GFS_ChatCopy.box:GetText())
    assert.is_nil(ns.Text.LinkTarget("item:1"))
  end)

  it("hidden by the game is not touched, saved nor compared", function()
    local ns = H.load()
    local entry = H.say(1, "CHAT_MSG_PARTY", H.SECRET, H.SECRET, { sender = H.SECRET, line = H.SECRET })
    assert.is_true(rawequal(H.SECRET, entry.message))
    assert.is_nil(ns.char.history[1])
    assert.are.equal(1, ns.Lines.hidden)
    H.fire("CHAT_MSG_WHISPER", H.SECRET, H.SECRET)
    assert.are.same({}, ns.char.waiting)
    assert.are.equal("", ns.Copy.TextOf(_G.ChatFrame1))
  end)

  it("of the game or of an addon is left alone", function()
    local ns = H.load()
    _G.ChatFrame1:AddMessage("www.site.com", 1, 1, 1)
    assert.are.equal("www.site.com", _G.ChatFrame1._lines[1].message)
    assert.is_nil(ns.char.history[1])
  end)
end)

describe("alerts", function()
  local function alerted(said, more) return H.say(1, "CHAT_MSG_GUILD", "T: x", said, more).g == 0.55 end

  it("colour a message that names the player, as a whole word, and ring once", function()
    H.load()
    assert.is_true(alerted("hey GARZAK!", { line = 5 }))
    H.say(4, "CHAT_MSG_GUILD", "T: x", "hey garzak!", { line = 5 }) -- the same, in another tab
    assert.are.equal(1, #H.sounds)
    assert.is_false(alerted("garzakette"))
    assert.is_false(alerted("i am garzak", { guid = "me" }))
  end)

  it("follow the player's words", function()
    H.load({ db = { words = "tank, clé" } })
    assert.is_true(alerted("need a tank"))
    assert.is_true(alerted("ma clé ?"))
    assert.is_false(alerted("clés"))
    assert.is_false(alerted("nothing"))
  end)

  it("can be turned off", function()
    H.load({ db = { alerts = false } })
    assert.is_false(alerted("garzak"))
  end)
end)

describe("a reload", function()
  local FRIEND = { battleTag = "Bob#1234", accountName = "|Kq9|k", bnetAccountID = 9 }
  local function reload(seconds)
    local char = _G.GFS_ChatCharDB
    local ns = H.load({ char = char, now = H.now + seconds, windows = function(w)
      w[5] = { name = "Whispers", docked = 3, groups = { "WHISPER" }, channels = {} }
    end })
    H.friendList = { FRIEND }
    _G.ChatFrame5._shown = false
    H.enter(false, true)
    return ns
  end

  it("brings the messages back in order, behind the new ones", function()
    H.load()
    H.say(1, "CHAT_MSG_GUILD", GUILD .. "one", "one")
    H.say(1, "CHAT_MSG_GUILD", GUILD .. "two", "two")
    reload(5)
    local lines = _G.ChatFrame1._lines
    assert.are.equal("------ before the reload ------", lines[1].message)
    assert.are.equal("|cff80808012:34|r |Hchannel:GUILD|h[Guild]|h |Hplayer:Thrall:0:GUILD:|h[Thrall]|h: two",
      lines[2].message)
    assert.truthy(lines[3].message:find("one$"))
  end)

  it("brings a Battle.net friend's message back with a link that still answers, and says it waits", function()
    H.load({ windows = function(w)
      w[5] = { name = "Whispers", docked = 3, groups = { "WHISPER" }, channels = {} }
    end })
    H.friends[5] = { battleTag = "Bob#1234" }
    H.say(5, "CHAT_MSG_BN_WHISPER", "|HBNplayer:|Kq2|k:5:3:BN_WHISPER:|Kq2|k|h[|Kq2|k]|h: you there?", "you there?",
      { sender = "|Kq2|k", friend = 5 })
    H.fire("CHAT_MSG_BN_WHISPER", "you there?", "|Kq2|k", "", "", "", "", 0, 0, "", 0, 1, "", 5)
    assert.is_nil(_G.GFS_ChatCharDB.history[5][1].text:find("Kq2", 1, true))
    reload(5)
    local link = "|HBNplayer:|Kq9|k:9:0:BN_WHISPER:|Kq9|k|h[|Kq9|k]|h"
    assert.truthy(_G.ChatFrame5._lines[2].message:find(link .. ": you there?", 1, true))
    assert.truthy(H.printed[#H.printed]:find(link .. " wrote to you", 1, true))
    assert.is_true(_G.ChatFrame5Tab._textures[1]:IsShown())
    _G.FCF_SelectDockFrame(_G.ChatFrame5)
    assert.is_false(_G.ChatFrame5Tab._textures[1]:IsShown())
  end)

  it("says nothing of a message answered, or older", function()
    H.load()
    H.fire("CHAT_MSG_WHISPER", "hi", "Bob-Realm")
    H.fire("CHAT_MSG_WHISPER_INFORM", "yo", "Bob-Realm")
    reload(5)
    assert.are.equal(0, #H.printed)
    H.fire("CHAT_MSG_WHISPER", "hi", "Bob-Realm")
    reload(600)
    assert.are.equal(0, #H.printed)
  end)

  it("keeps the messages of a conversation window that will not come back", function()
    local ns = H.load()
    local temp = _G.ChatFrame9
    temp.isTemporary, temp.chatType = true, "WHISPER"
    H.say(9, "CHAT_MSG_WHISPER", "T: hi", "hi")
    assert.are.equal(1, #ns.char.history[1])
    H.cvars.whisperMode = "inline" -- then it is in a normal window too
    H.say(9, "CHAT_MSG_WHISPER", "T: hi", "hi")
    assert.are.equal(1, #ns.char.history[1])
  end)

  it("keeps 128 messages, and nothing at the next login", function()
    local ns = H.load()
    for i = 1, 200 do H.say(1, "CHAT_MSG_SAY", "T: " .. i, "x") end
    assert.are.equal(128, #ns.char.history[1])
    H.enter(true, false)
    assert.are.same({}, ns.char.history)
  end)
end)

describe("copying", function()
  it("gives the text of the current tab without codes, oldest first", function()
    H.load()
    H.say(1, "CHAT_MSG_GUILD", GUILD .. "|cffff0000red|r |TInterface\\x:0|t", "red")
    H.say(1, "CHAT_MSG_SAY", "T: www.a.com", "www.a.com")
    H.slash("copy")
    assert.are.equal("[Guild] [Thrall]: red \nT: [www.a.com]", _G.GFS_ChatCopy.box:GetText())
  end)
end)

describe("the copy button", function()
  it("closes the window when it is open, and opens it again on the current text", function()
    H.load()
    local function click() _G.GFS_ChatCopyButton._scripts.OnClick() end
    click()
    assert.is_true(_G.GFS_ChatCopy:IsShown())
    click()
    assert.is_false(_G.GFS_ChatCopy:IsShown())
    H.say(1, "CHAT_MSG_SAY", "T: new", "new")
    click()
    assert.is_true(_G.GFS_ChatCopy:IsShown())
    assert.are.equal("T: new", _G.GFS_ChatCopy.box:GetText())
  end)
end)

describe("the bar of buttons", function()
  local ALL = { "ChatFrameMenuButton", "ChatFrameChannelButton", "GFS_ChatEmotesButton", "GFS_ChatCopyButton",
    "GFS_ChatLogButton", "GFS_ChatGameMenuButton" }

  it("stays when the General tab is not on the screen", function()
    H.load()
    _G.ChatFrame1:Hide()
    for _, name in ipairs(ALL) do assert.is_true(_G[name]:IsVisible(), name) end
  end)

  it("leaves the game's buttons where they are with a gamepad", function()
    H.load({ gamepad = true })
    assert.are.equal(_G.ChatFrame1.buttonFrame, _G.ChatFrameMenuButton:GetParent())
  end)
end)

describe("typing", function()
  it("recalls what was typed with the arrows, without Alt", function()
    H.load()
    assert.is_false(_G.ChatFrame1._alt)
  end)
end)

describe("emotes", function()
  local function rows(ns) return ns.Emotes.window.rows end

  it("are all on one page, and a click does the emote", function()
    local ns = H.load()
    _G.GFS_ChatEmotesButton._scripts.OnClick()
    assert.are.equal(45, #rows(ns))
    assert.are.equal("Applaud", rows(ns)[1].label:GetText())
    rows(ns)[1]._scripts.OnClick(rows(ns)[1])
    assert.are.same({ "APPLAUD" }, H.emotes)
  end)

  it("close the window, unless the padlock is on", function()
    local ns = H.load()
    ns.Emotes.Toggle()
    local window = ns.Emotes.window
    window.lock._scripts.OnClick()
    rows(ns)[1]._scripts.OnClick(rows(ns)[1])
    assert.is_true(window:IsShown())
    assert.is_true(_G.GFS_ChatDB.emotesLocked)
    window.lock._scripts.OnClick()
    rows(ns)[1]._scripts.OnClick(rows(ns)[1])
    assert.is_false(window:IsShown())
  end)

  it("open where the player left the window, after a reload too", function()
    local ns = H.load()
    ns.Emotes.Toggle()
    local window = ns.Emotes.window
    window:ClearAllPoints()
    window:SetPoint("TOPLEFT", nil, "TOPLEFT", 40, -60) -- the drag
    window._scripts.OnDragStop(window)
    ns = H.load({ db = _G.GFS_ChatDB })
    ns.Emotes.Toggle()
    assert.are.same({ "TOPLEFT", _G.UIParent, "TOPLEFT", 40, -60 }, ns.Emotes.window._points[1])
  end)

  it("are in alphabetical order, accents or not", function()
    local ns = H.load({ locale = "frFR" })
    ns.Emotes.Toggle()
    local names = {}
    for i, row in ipairs(rows(ns)) do names[i] = row.label:GetText() end
    assert.are.same({ "À l'aide", "Acclamer", "Applaudir", "Attaquez ma cible" }, { unpack(names, 1, 4) })
    assert.are.equal("Timide", names[45])
  end)

  it("stay inside the window, in two columns", function()
    local ns = H.load()
    ns.Emotes.Toggle()
    local window, columns = ns.Emotes.window, {}
    for _, row in ipairs(rows(ns)) do
      local _, _, _, x, y = unpack(row._points[1])
      columns[x] = true
      assert.is_true(x + row._w <= window._w and y - row._h >= -window._h)
    end
    local n = 0
    for _ in pairs(columns) do n = n + 1 end
    assert.are.equal(2, n)
  end)

  it("are each there once, and named", function()
    local ns = H.load({ faction = "Horde" })
    local seen = {}
    for _, emote in ipairs(ns.Emotes.LIST) do
      assert.is_nil(seen[emote[1]])
      seen[emote[1]] = true
      assert.is_not_nil(ns.Locales.enUS["EMOTE_" .. emote[1]])
    end
    ns.Emotes.Toggle()
    local names = {}
    for _, row in ipairs(rows(ns)) do names[row.label:GetText()] = true end
    assert.is_true(names["For the Horde"])
    assert.is_nil(names["For the Alliance"])
  end)
end)

describe("settings", function()
  it("creates the tabs from its button, and saves the words", function()
    local ns = H.load()
    ns.Options.words:SetText("tank")
    ns.Options.words._scripts.OnTextChanged(ns.Options.words, true)
    assert.are.equal("tank", _G.GFS_ChatDB.words)
    ns.Options.create._scripts.OnClick()
    assert.is_true(H.reloaded)
  end)
end)
