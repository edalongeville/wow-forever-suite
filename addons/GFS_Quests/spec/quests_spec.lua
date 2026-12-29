-- Tests for GFS Quests (run from addons/GFS_Quests: busted --lua=lua5.1 spec).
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

describe("loading", function()
  it("creates its saved variables", function()
    H.load()
    assert.are.same({ auto = false, textDelta = 0,
      offers = false, offersGrey = false, alphaRest = 100, alphaHover = 100, items = {}, quests = {} },
      _G.GFS_QuestsDB)
  end)
end)

describe("settings page", function()
  it("opens from the game's add-on menu by the minimap, but not in combat", function()
    local ns = H.load()
    local toc = assert(io.open("GFS_Quests/GFS_Quests.toc")):read("*a")
    local click = _G[toc:match("## AddonCompartmentFunc: (%S+)")]
    H.combat = true
    click()
    assert.is_nil(H.settings.opened)
    assert.truthy(H.printed[#H.printed]:find(ns.L.OPT_COMBAT, 1, true))
    H.combat = false
    click()
    assert.are.equal(H.settings.registered, H.settings.opened)
  end)

  it("is registered under the addon's title and opens with /gfsquests", function()
    H.load()
    assert.are.equal("GFS Quests", H.settings.registered.name)
    H.slash()
    assert.are.equal(H.settings.registered, H.settings.opened)
  end)

  -- CHARTER.md §3: name and version, separator, what the addon does, separator, the settings
  it("starts with the suite's header", function()
    local ns = H.load()
    local panel = ns.Options.panel
    local title, intro = panel._fontStrings[1], panel._fontStrings[2]
    assert.are.equal("GFS Quests 9.9.9", title._text)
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
