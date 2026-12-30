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

  it("hides the combat log until its button is clicked", function()
    load()
    local tab, click = _G.ChatFrame2Tab, _G.GFS_ChatLogButton._scripts.OnClick
    assert.is_false(tab:IsShown())
    tab:Show() -- the game, when the mouse comes over the chat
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
    box():SetAttribute("chatType", "CHANNEL")
    is(ns, "[2. Trade]: ", "CHANNEL2")
    H.group = true
    box():SetAttribute("chatType", "PARTY")
    is(ns, "Party: ", "PARTY")
    H.group = false -- the game goes back to /say
    H.fire("GROUP_ROSTER_UPDATE")
    is(ns, "Say: ", "SAY")
  end)

  it("shows a name the game hides without reading it", function()
    local ns = load()
    box():SetAttribute("tellTarget", H.SECRET)
    box():SetAttribute("chatType", "WHISPER")
    assert.is_true(ns.Channel.frame:IsShown())
    assert.is_true(rawequal(H.SECRET, ns.Channel.label._args[1]))
  end)

  it("leaves the place to the game's words while the player types", function()
    local ns = load()
    box()._focus = true
    box():Show()
    assert.is_false(ns.Channel.frame:IsShown())
    box()._focus = false
    box():Hide()
    assert.is_true(ns.Channel.frame:IsShown())
  end)

  it("can be turned off", function()
    assert.is_false(load({ db = { channel = false } }).Channel.frame:IsShown())
  end)
end)
