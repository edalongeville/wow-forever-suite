local H = dofile("spec/helpers.lua")

local function tabs(w)
  w[4] = { name = "Group", docked = 3, groups = { "PARTY" }, channels = {} }
  w[5] = { name = "Guild", docked = 4, groups = { "GUILD" }, channels = {} }
end

local function load(opts)
  opts = opts or {}
  opts.windows = tabs
  local ns = H.load(opts)
  for id = 1, 5 do if id ~= 3 then _G["ChatFrame" .. id].isDocked = 1 end end
  _G.FCFDock_UpdateTabs(_G.GENERAL_CHAT_DOCK)
  ns.Channel.Refresh() -- as on entering the world, once the game has docked its windows
  return ns
end
local function selected() return _G.GENERAL_CHAT_DOCK.selected:GetID() end

describe("the row of tabs", function()
  it("shows Group and Guild in the colours of their channels", function()
    load()
    assert.are.same({ 0.67, 0.67, 1 }, _G.ChatFrame4Tab.Text._textColor)
    assert.are.same({ 0.25, 1, 0.25 }, _G.ChatFrame5Tab.Text._textColor)
    assert.are.same({ 0.25, 1, 0.25 }, _G.ChatFrame5Tab.ActiveLeft._vertex)
    assert.are.same({ 1, 0.82, 0 }, _G.ChatFrame1Tab.Text._textColor)
  end)

  it("stays readable when the game fades it", function()
    load()
    local open, other = _G.ChatFrame1Tab, _G.ChatFrame5Tab
    open:SetAlpha(0.4)
    other:SetAlpha(0.2)
    assert.are.equal(1, open._alpha)
    assert.are.equal(0.75, other._alpha)
    other:SetAlpha(1) -- someone wrote there
    assert.are.equal(1, other._alpha)
    _G.FCF_SelectDockFrame(_G.ChatFrame5)
    open:SetAlpha(0.2)
    other:SetAlpha(0.4)
    assert.are.equal(0.75, open._alpha)
    assert.are.equal(1, other._alpha)
  end)

  it("hides the combat log until its button is clicked", function()
    load()
    local tab, click = _G.ChatFrame2Tab, _G.GFS_ChatLogButton._scripts.OnClick
    assert.is_false(tab:IsShown())
    _G.FCF_FadeInChatFrame(_G.ChatFrame2) -- the mouse comes over the chat
    assert.is_false(tab:IsShown())
    _G.FCF_SelectDockFrame(_G.ChatFrame5)
    click()
    assert.is_true(tab:IsShown())
    assert.are.equal(90, tab._w)
    assert.are.equal(2, selected())
    _G.FCF_SelectDockFrame(_G.ChatFrame1) -- it stays while the player looks at another tab
    assert.is_true(tab:IsShown())
    _G.FCF_SelectDockFrame(_G.ChatFrame2)
    click()
    assert.is_false(tab:IsShown())
    assert.are.equal(5, selected())
  end)

  it("leaves a combat log the player put aside, until the button is used", function()
    local ns = load()
    _G.ChatFrame2.isDocked = nil
    _G.ChatFrame2Tab:Show()
    ns.TabRow.Refresh()
    assert.is_true(_G.ChatFrame2:IsShown())
    _G.GFS_ChatLogButton._scripts.OnClick()
    assert.is_false(_G.ChatFrame2:IsShown())
    _G.GFS_ChatLogButton._scripts.OnClick()
    assert.is_true(_G.ChatFrame2:IsShown())
  end)
end)

describe("the channel by the input box", function()
  local function box() return _G.ChatFrame1.editBox end
  local function is(ns, text, color)
    assert.is_true(ns.Channel.frame:IsShown())
    assert.are.equal(text, ns.Channel.label:GetText())
    local c = _G.ChatTypeInfo[color]
    assert.are.same({ c.r, c.g, c.b }, ns.Channel.label._textColor)
  end

  it("says where Enter writes, in the channel's colour", function()
    local ns = load()
    is(ns, "Say: ", "SAY")
    H.write(box(), "CHANNEL", 2)
    is(ns, "[2. Trade]: ", "CHANNEL2")
    H.group = true
    H.write(box(), "PARTY")
    is(ns, "Party: ", "PARTY")
    H.group = false -- the game goes back to /say
    H.fire("GROUP_ROSTER_UPDATE")
    is(ns, "Say: ", "SAY")
  end)

  it("shows a name the game hides without reading it", function()
    local ns = load({ db = { tabChannel = false } })
    H.write(box(), "WHISPER", H.SECRET)
    assert.is_true(ns.Channel.frame:IsShown())
    assert.is_true(rawequal(H.SECRET, ns.Channel.label._args[1]))
  end)

  it("leaves the place to the game's words while the player types", function()
    local ns = load()
    box()._focus = true
    box():Show()
    H.callbacks["ChatFrame.OnEditBoxShow"]()
    H.runTimers()
    assert.is_false(ns.Channel.frame:IsShown())
    box()._focus = false
    box():Hide()
    H.callbacks["ChatFrame.OnEditBoxHide"]()
    H.runTimers()
    assert.is_true(ns.Channel.frame:IsShown())
  end)

  it("can be turned off", function()
    assert.is_false(load({ db = { channel = false } }).Channel.frame:IsShown())
  end)

  -- a script hook runs inside the game's handling of the box and taints what it writes next
  it("puts no script hook on the game's chat", function()
    load()
    for id = 1, 10 do
      assert.are.same({}, _G["ChatFrame" .. id].editBox._hooks)
      assert.are.same({}, _G["ChatFrame" .. id]._hooks)
      assert.are.same({}, _G["ChatFrame" .. id .. "Tab"]._hooks)
    end
  end)
end)

describe("the channel of each tab", function()
  local GENERAL, COMBAT_LOG, GROUP_TAB, GUILD_TAB = 1, 2, 4, 5
  local style
  local function start(opts)
    local ns = load(opts)
    style = "one box"
    _G.ChatFrameUtil.ChooseBoxForSend = function()
      return style == "one box" and _G.ChatFrame1.editBox or _G.GENERAL_CHAT_DOCK.selected.editBox
    end
    return ns
  end
  local function box() return _G.ChatFrameUtil.ChooseBoxForSend() end
  local function open(id)
    _G.FCF_SelectDockFrame(_G["ChatFrame" .. id])
    H.runTimers()
  end
  local function kind()
    assert.are.equal(box():GetAttribute("stickyType"), box():GetAttribute("chatType"))
    return box():GetAttribute("chatType")
  end

  for _, s in ipairs({ "one box", "a box per tab" }) do
    it("is the group in Group and the guild in Guild, with " .. s, function()
      start()
      style, H.group = s, true
      open(GROUP_TAB)
      assert.are.equal("PARTY", kind())
      open(GUILD_TAB)
      assert.are.equal("GUILD", kind())
      open(GENERAL)
      assert.are.equal("SAY", kind())
    end)

    it("becomes the last one used there, but never a whisper, with " .. s, function()
      start()
      style, H.group = s, true
      open(GUILD_TAB)
      H.write(box(), "WHISPER", "Coconutz")
      assert.are.equal("GUILD", kind())
      open(GROUP_TAB)
      H.write(box(), "YELL")
      assert.are.equal("YELL", kind())
      open(GUILD_TAB)
      assert.are.equal("GUILD", kind())
      open(GROUP_TAB)
      assert.are.equal("YELL", kind())
      assert.are.same({ group = "YELL" }, _G.GFS_ChatCharDB.channels)
    end)
  end

  it("is remembered at the next login, a channel by its name", function()
    start({ char = { made = 2, channels = { group = "CHANNEL:Trade", guild = "CHANNEL:Gone" } } })
    open(GROUP_TAB)
    assert.are.equal("CHANNEL", kind())
    assert.are.equal(2, box():GetAttribute("channelTarget"))
    open(GUILD_TAB)
    assert.are.equal("GUILD", kind())
  end)

  it("follows the group into a raid, and forgets nothing alone", function()
    start()
    H.group = true
    open(GROUP_TAB)
    H.raid = true
    H.fire("GROUP_ROSTER_UPDATE")
    assert.are.equal("RAID", kind())
    H.write(box(), "PARTY") -- the player's subgroup, on purpose
    assert.are.equal("PARTY", kind())
    H.write(box(), "RAID")
    H.group, H.raid = false, false
    H.fire("GROUP_ROSTER_UPDATE")
    H.write(box(), "SAY") -- alone, the game writes in /say
    H.group = true
    H.fire("GROUP_ROSTER_UPDATE")
    assert.are.equal("PARTY", kind())
  end)

  for _, s in ipairs({ "one box", "a box per tab" }) do
    it("is the last one used in General, never a whisper, with " .. s, function()
      start()
      style = s
      H.write(box(), "WHISPER", H.SECRET)
      assert.are.equal("SAY", kind())
      H.write(box(), "GUILD")
      H.write(box(), "WHISPER", "Coconutz")
      assert.are.equal("GUILD", kind())
      open(GROUP_TAB)
      open(GENERAL)
      assert.are.equal("GUILD", kind())
      H.write(box(), "SAY") -- alone, but on purpose
      assert.are.equal("SAY", kind())
      assert.are.equal("SAY", _G.GFS_ChatCharDB.channels.general)
    end)
  end

  it("goes back to the group in General when there is one again", function()
    start()
    H.group = true
    H.write(box(), "PARTY")
    H.group = false
    H.write(box(), "SAY") -- the game's own fallback
    assert.are.equal("SAY", kind())
    H.group = true
    H.fire("GROUP_ROSTER_UPDATE")
    assert.are.equal("PARTY", kind())
  end)

  it("leaves the other tabs their own, a whisper included", function()
    start()
    open(COMBAT_LOG)
    H.write(box(), "WHISPER", H.SECRET)
    open(GUILD_TAB)
    assert.are.equal("GUILD", kind())
    open(COMBAT_LOG)
    assert.are.equal("WHISPER", kind())
    assert.is_true(rawequal(H.SECRET, box():GetAttribute("tellTarget")))
  end)

  it("is not touched while the box is open, nor when turned off", function()
    start()
    box()._focus = true
    box():Show()
    open(GUILD_TAB)
    assert.are.equal("SAY", kind())
    start({ db = { tabChannel = false } })
    open(GUILD_TAB)
    assert.are.equal("SAY", kind())
  end)
end)
