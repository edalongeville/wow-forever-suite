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

  it("lets the game show the debuffs the player can dispel, for the frame's unit", function()
    local ns = H.load()
    local c = badge(ns, H.party[2]).container
    assert.are.equal("party2", c._unit)
    assert.are.equal("HARMFUL|RAID", c._slot.filter)
    assert.are.equal(2, #c._slot.frame._dispelTextures)
  end)

  it("is above the symbol, so that it gets the click", function()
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
  it("list the spells for an ally, without the passives and the attacks", function()
    H.load()
    local left = H.dropdowns()[1]
    local items = H.menu(left)
    assert.is_truthy(items["Holy Light"])
    assert.is_truthy(items.Purify)
    assert.is_nil(items["Hammer of Justice"])
    assert.is_nil(items["Some Passive"])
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
