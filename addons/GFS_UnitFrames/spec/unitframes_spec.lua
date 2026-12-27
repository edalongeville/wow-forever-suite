-- Tests for GFS UnitFrames (run from addons/GFS_UnitFrames: busted --lua=lua5.1 spec).
local H = dofile("spec/helpers.lua")

describe("locales", function()
  it("has the same keys in every language as in English", function()
    local ns = H.load()
    local en = ns.Locales.enUS
    for lang, t in pairs(ns.Locales) do
      for k in pairs(en) do assert.is_not_nil(t[k], lang .. " misses " .. k) end
      for k in pairs(t) do assert.is_not_nil(en[k], lang .. " has " .. k .. ", English does not") end
    end
  end)

  it("speaks French on a French client and English elsewhere", function()
    assert.are.equal(H.load({ locale = "frFR" }).Locales.frFR.HELP, H.load({ locale = "frFR" }).L.HELP)
    assert.are.equal(H.load({ locale = "deDE" }).Locales.enUS.HELP, H.load({ locale = "deDE" }).L.HELP)
  end)
end)

local function click(button, n) return button._attributes["*type" .. n], button._attributes["*spell" .. n] end

describe("bars", function()
  it("keep the game's clicks until a spell is chosen", function()
    local ns = H.load()
    local bars = ns.Frames.overlays[_G.PlayerFrame].bars
    assert.are.equal("target", (click(bars, 1)))
    assert.are.equal("togglemenu", (click(bars, 2)))
    assert.is_nil((click(bars, 3)))
  end)

  it("cast the chosen spells on the player's frame and every party frame", function()
    local ns = H.load({ db = { spells = { left = { id = 635 }, middle = { id = 635, rank = true } } } })
    local frames = { _G.PlayerFrame, unpack(H.party) }
    assert.are.equal(5, #frames)
    for _, frame in ipairs(frames) do
      local bars = ns.Frames.overlays[frame].bars
      assert.are.same({ "spell", "Holy Light" }, { click(bars, 1) }) -- by name: the highest rank
      assert.are.equal("togglemenu", (click(bars, 2)))
      assert.are.same({ "spell", 635 }, { click(bars, 3) }) -- that exact rank
      assert.are.equal(frame, bars._parent)
      assert.is_true(bars._attributes["useparent-unit"])
    end
  end)

  it("cover the health and mana bars, not the portrait", function()
    local ns = H.load()
    local points = ns.Frames.overlays[H.party[1]].bars._points
    assert.are.equal(H.party[1].HealthBarContainer, points[1][2])
    assert.are.equal(H.party[1].ManaBar, points[2][2])
  end)

  it("change nothing on the game's own frames", function()
    H.load({ db = { spells = { left = { id = 635 } } } })
    assert.are.same({ unit = "player" }, _G.PlayerFrame._attributes)
    assert.are.same({ unit = "party1" }, H.party[1]._attributes)
  end)
end)

describe("badge", function()
  local function badge(ns, frame) return ns.Frames.overlays[frame or _G.PlayerFrame].badge end

  it("uses Purify, then Cleanse once it is known", function()
    assert.are.same({ "spell", 1152 }, { click(badge(H.load()).button, 1) })
    local ns = H.load({ book = { { 1152, "Purify", "", true }, { 4987, "Cleanse", "", true } } })
    assert.are.same({ "spell", 4987 }, { click(badge(ns).button, 1) })
    assert.are.equal("togglemenu", (click(badge(ns).button, 2)))
  end)

  it("has one spell per click for a class with two", function()
    local ns = H.load({ class = "PRIEST", book = {
      { 527, "Dispel Magic", "Rank 1", true }, { 528, "Cure Disease", "", true } } })
    assert.are.same({ "spell", 527 }, { click(badge(ns).button, 1) })
    assert.are.same({ "spell", 528 }, { click(badge(ns).button, 2) })
  end)

  it("is hidden for a character that cannot dispel, and shows once it can", function()
    local ns = H.load({ class = "MAGE", book = {} })
    local b = badge(ns)
    assert.is_false(b.button:IsShown())
    assert.is_false(b.back:IsShown())
    assert.is_false(b.container:IsShown())
    H.byID[475] = { 475, "Remove Lesser Curse", "", true }
    H.fire("SPELLS_CHANGED")
    assert.is_true(b.button:IsShown())
    assert.are.same({ "spell", 475 }, { click(b.button, 1) })
  end)

  it("shows its spell in grey, and lets the game show it in colour over it", function()
    local b = badge(H.load(), H.party[2])
    assert.are.equal("icon1152", b.idle._texture)
    assert.is_true(b.idle._grey)
    assert.are.equal("party2", b.container._unit)
    local slot = b.container._slots.left
    assert.are.equal("HARMFUL|RAID", slot.filter)
    assert.is_nil(slot.filters) -- one dispel: whatever the game says it removes
    assert.is_nil(b.container._slots.right)
    assert.are.equal("icon1152", slot.frame._textures[1]._texture)
    assert.is_nil(slot.frame._textures[1]._grey)
    assert.is_truthy(b.idle._mask and slot.frame._textures[1]._mask) -- round
  end)

  it("takes the icon of a better spell once it is learned", function()
    local ns = H.load()
    H.byID[4987] = { 4987, "Cleanse", "", true }
    H.fire("SPELLS_CHANGED")
    local b = badge(ns)
    assert.are.equal("icon4987", b.idle._texture)
    assert.are.equal("icon4987", b.container._slots.left.frame._textures[1]._texture)
  end)

  it("lights the spell that removes the debuff, for a class with two", function()
    local b = badge(H.load({ class = "PRIEST", book = {
      { 527, "Dispel Magic", "Rank 1", true }, { 528, "Cure Disease", "", true } } }))
    assert.are.equal("icon527", b.idle._texture) -- the left click's
    local left, right = b.container._slots.left, b.container._slots.right
    assert.are.equal("icon527", left.frame._textures[1]._texture)
    assert.are.equal("icon528", right.frame._textures[1]._texture)
    assert.are.same({ includeDispelTypes = { Disease = true } }, right.filters)
    assert.are.same({ excludeDispelTypes = { Disease = true } }, left.filters)
    assert.is_true(left.frame:GetFrameLevel() > right.frame:GetFrameLevel())
    assert.is_true(b.button:GetFrameLevel() > left.frame:GetFrameLevel())
  end)

  it("is above its icons, so that it gets the click", function()
    local b = badge(H.load())
    assert.is_true(b.button:GetFrameLevel() > b.container:GetFrameLevel() + 1)
  end)

  it("still dispels on a client without aura containers", function()
    local b = badge(H.load({ noContainer = true }))
    assert.is_nil(b.container)
    assert.is_true(b.button:IsShown())
  end)
end)

describe("combat", function()
  it("waits for its end to add buttons and change spells", function()
    local ns = H.load({ party = 0 })
    H.combat = true
    ns.db.spells.left = { id = 635 }
    H.party[1] = _G.CreateFrame("Button")
    H.party[1].HealthBarContainer, H.party[1].ManaBar = _G.CreateFrame("Frame"), _G.CreateFrame("Frame")
    H.fire("GROUP_ROSTER_UPDATE")
    assert.is_nil(ns.Frames.overlays[H.party[1]])
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    assert.are.same({ "spell", "Holy Light" }, { click(ns.Frames.overlays[H.party[1]].bars, 1) })
  end)

  it("follows a party frame that changes unit during it", function()
    local ns = H.load()
    H.combat = true
    H.party[1]._attributes.unit = "party3"
    H.fire("GROUP_ROSTER_UPDATE")
    assert.are.equal("party3", ns.Frames.overlays[H.party[1]].badge.container._unit)
  end)

  it("does not open the settings, which the game blocks", function()
    local ns = H.load()
    H.combat = true
    H.slash()
    assert.is_nil(H.settings.opened)
    assert.truthy(H.printed[1]:find(ns.L.OPT_COMBAT, 1, true))
  end)
end)

describe("spell menus", function()
  it("list the spells for an ally, without the passives, the attacks and the spells for oneself", function()
    H.load()
    local left = H.dropdowns()[1]
    local items = H.menu(left)
    assert.is_truthy(items["Holy Light"])
    assert.is_truthy(items.Purify)
    assert.is_nil(items["Hammer of Justice"])
    assert.is_nil(items["Some Passive"])
    assert.is_nil(items["Devotion Aura"])
    assert.is_true(items.Target.selected())
  end)

  it("choose a spell, an exact rank, and the game's click again", function()
    local ns = H.load()
    local left = H.dropdowns()[1]
    local bars = ns.Frames.overlays[_G.PlayerFrame].bars
    H.menu(left)["Holy Light"].items["Rank 1"].pick()
    assert.are.same({ "spell", 635 }, { click(bars, 1) })
    assert.are.equal("Holy Light (Rank 1)", left._text)
    assert.is_true(H.menu(left)["Holy Light"].items["Rank 1"].selected())
    assert.is_false(H.menu(left)["Holy Light"].items["Highest rank"].selected())
    H.menu(left)["Holy Light"].items["Highest rank"].pick()
    assert.are.same({ "spell", "Holy Light" }, { click(bars, 1) })
    assert.are.equal("Holy Light", left._text)
    H.menu(left).Target.pick()
    assert.are.same({ "target" }, { click(bars, 1) })
    assert.are.equal("Target", left._text)
  end)

  it("say that a change made in combat comes later", function()
    local ns = H.load()
    H.combat = true
    H.menu(H.dropdowns()[2]).Purify.pick()
    local strings = ns.Options.panel._fontStrings
    assert.are.equal(ns.L.AFTER_COMBAT, strings[#strings]._text)
  end)
end)

describe("gear on the player's frame", function()
  it("chooses the spell of each click, left, wheel, right", function()
    local ns = H.load({ db = { spells = { left = { id = 1152 } } } })
    local overlay = ns.Frames.overlays[_G.PlayerFrame]
    overlay.gear:GetScript("OnClick")(overlay.gear)
    assert.is_truthy(H.context["Left click: Purify"])
    assert.is_truthy(H.context["Right click: Menu"])
    H.context["Middle click: Nothing"].items["Holy Light"].items["Highest rank"].pick()
    assert.are.same({ "spell", "Holy Light" }, { click(overlay.bars, 3) })
  end)

  it("says in chat that a choice made in combat comes later", function()
    local ns = H.load()
    local gear = ns.Frames.overlays[_G.PlayerFrame].gear
    H.combat = true
    gear:GetScript("OnClick")(gear)
    H.context["Left click: Target"].items.Purify.pick()
    assert.truthy(H.printed[1]:find(ns.L.AFTER_COMBAT, 1, true))
  end)

  it("is above the bars' button, and is a bare icon", function()
    local overlay = H.load().Frames.overlays[_G.PlayerFrame]
    assert.is_true(overlay.gear:GetFrameLevel() > overlay.bars:GetFrameLevel())
    assert.are.equal(2, #overlay.gear._textures) -- the gear and its highlight
  end)

  it("opens its menu beside the frame, not over it", function()
    local gear = H.load().Frames.overlays[_G.PlayerFrame].gear
    gear:GetScript("OnClick")(gear)
    assert.are.same({ "TOPLEFT", gear, "TOPRIGHT", 12, 0 }, H.contextFrame._points[1])
  end)

  it("is not on the party's frames", function()
    local ns = H.load()
    assert.is_nil(ns.Frames.overlays[H.party[1]].gear)
  end)
end)

describe("player's name", function()
  it("is centred in its box, also after the game sets its place again", function()
    H.load()
    assert.are.equal(-35.5, _G.PlayerName._points[1][5])
    _G.PlayerFrame_UpdatePlayerNameTextAnchor()
    assert.are.equal(1, #_G.PlayerName._points)
    assert.are.equal(-35.5, _G.PlayerName._points[1][5])
  end)
end)

describe("blessing slot", function()
  local BOOK = { { 19740, "Blessing of Might", "Rank 1", true }, { 19742, "Blessing of Wisdom", "Rank 1", true } }
  local UNITS = { party1 = { "Laure", "PRIEST" }, party2 = { "Brom", "HUNTER" }, party3 = { "Anna", "PRIEST" } }
  local ns
  local function slot(frame) return ns.Frames.overlays[frame].blessing end
  local function press(s, mouse) s.button:GetScript("PostClick")(s.button, mouse) end
  local function choose(s, name)
    press(s, "RightButton")
    H.context[name].pick()
  end
  before_each(function() ns = H.load({ book = BOOK, units = UNITS }) end)

  it("is empty at first, and its click opens the choice", function()
    local s = slot(H.party[1])
    assert.is_true(s.button:IsShown())
    assert.is_false(s.missing:IsShown())
    assert.is_nil((click(s.button, 1)))
    press(s, "LeftButton")
    assert.is_true(H.context.None.selected())
    assert.is_nil(H.context["Blessing of Kings"]) -- not known
  end)

  it("casts the chosen blessing, red under what the game shows of it", function()
    local s = slot(H.party[1])
    choose(s, "Blessing of Wisdom")
    assert.are.same({ "spell", "Blessing of Wisdom" }, { click(s.button, 1) })
    assert.is_true(s.missing:IsShown())
    assert.are.same({ 1, 0.15, 0.15 }, s.missing._vertex)
    assert.are.equal("party1", s.container._unit)
    assert.are.equal("HELPFUL", s.container._slot.filter)
    local ids = s.container._slot.filters.includeSpellIDs
    assert.is_true(ids[25290] and ids[25918]) -- any rank, and the greater blessing
    assert.is_nil(ids[19740])
    assert.is_true(s.container:GetFrameLevel() > s.back:GetFrameLevel())
    assert.is_true(s.button:GetFrameLevel() > s.container:GetFrameLevel() + 1)
    choose(s, "Blessing of Might")
    assert.is_true(s.container._slot.filters.includeSpellIDs[19740])
  end)

  it("is chosen per player, the last choice for a class serving its other players", function()
    choose(slot(H.party[1]), "Blessing of Wisdom")
    assert.is_nil(slot(H.party[2]).blessing) -- a hunter
    assert.are.equal("wisdom", slot(H.party[3]).blessing.key) -- another priest
    choose(slot(H.party[3]), "Blessing of Might")
    assert.are.equal("wisdom", slot(H.party[1]).blessing.key) -- its own choice stays
    choose(slot(H.party[3]), "None")
    assert.is_nil(slot(H.party[3]).blessing)
    assert.are.equal("wisdom", slot(H.party[1]).blessing.key)
  end)

  it("follows the player when the party changes", function()
    choose(slot(H.party[1]), "Blessing of Wisdom")
    choose(slot(H.party[2]), "Blessing of Might")
    H.units.party1, H.units.party2 = H.units.party2, H.units.party1
    H.fire("GROUP_ROSTER_UPDATE")
    assert.are.equal("might", slot(H.party[1]).blessing.key)
    assert.are.equal("wisdom", slot(H.party[2]).blessing.key)
  end)

  it("is on the player's own frame too", function()
    choose(slot(_G.PlayerFrame), "Blessing of Might")
    assert.are.same({ "spell", "Blessing of Might" }, { click(slot(_G.PlayerFrame).button, 1) })
  end)

  it("keeps a choice made in combat for its end", function()
    local s = slot(H.party[1])
    H.combat = true
    choose(s, "Blessing of Might")
    assert.is_nil(s.blessing)
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    assert.are.equal("might", s.blessing.key)
  end)

  it("is hidden for a character without blessings", function()
    ns = H.load({ class = "MAGE", book = {} })
    assert.is_false(slot(_G.PlayerFrame).button:IsShown())
    assert.is_false(slot(_G.PlayerFrame).back:IsShown())
  end)
end)

describe("settings page", function()
  it("opens from the game's add-on menu by the minimap", function()
    H.load()
    local toc = assert(io.open("GFS_UnitFrames/GFS_UnitFrames.toc")):read("*a")
    _G[toc:match("## AddonCompartmentFunc: (%S+)")]()
    assert.are.equal(H.settings.registered, H.settings.opened)
  end)

  it("is registered under the addon's title and opens with /gfsunitframes", function()
    H.load()
    assert.are.equal("GFS UnitFrames", H.settings.registered.name)
    H.slash()
    assert.are.equal(H.settings.registered, H.settings.opened)
  end)

  -- CHARTER.md §3: name and version, separator, what the addon does, separator, the settings
  it("starts with the suite's header", function()
    local ns = H.load()
    local panel = ns.Options.panel
    local title, intro = panel._fontStrings[1], panel._fontStrings[2]
    assert.are.equal("GFS UnitFrames 9.9.9", title._text)
    assert.are.equal("GameFontNormalLarge", title._template)
    assert.are.equal(ns.L.OPT_INTRO, intro._text)
    local diamonds = {}
    for _, t in ipairs(panel._textures) do
      if t._rotation then diamonds[#diamonds + 1] = t end
    end
    assert.are.equal(2, #diamonds)
    -- top to bottom (y grows negative): title, diamond, intro, diamond
    assert.is_true(H.y(title) > H.y(diamonds[1]))
    assert.is_true(H.y(diamonds[1]) > H.y(intro))
    assert.is_true(H.y(intro) > H.y(diamonds[2]))
  end)

  it("says so when the client has no Settings panel", function()
    H.load({ settings = false })
    H.slash()
    assert.truthy(H.printed[1]:find("could not be opened", 1, true))
  end)

  it("prints the help for anything else", function()
    local ns = H.load()
    H.slash("help")
    assert.truthy(H.printed[1]:find(ns.L.HELP, 1, true))
  end)
end)
