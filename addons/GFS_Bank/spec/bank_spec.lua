-- Tests for GFS Bank (run from addons/GFS_Bank: busted --lua=lua5.1 spec).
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
    assert.are.same({ enabled = true, slotSize = 37 }, _G.GFS_BankDB)
    assert.are.same({ collapsed = {} }, _G.GFS_BankCharDB)
  end)

  it("keeps what was saved", function()
    local ns = H.load({ db = { enabled = false, slotSize = 50 }, charDB = { collapsed = { quest = true } } })
    assert.is_false(ns.db.enabled)
    assert.are.equal(50, ns.db.slotSize)
    assert.is_true(ns.collapsed.quest)
  end)

  it("does nothing on a client without the bank window", function()
    local ns = H.load({ bank = false })
    H.fire("BAG_UPDATE_DELAYED")
    H.fire("PLAYER_REGEN_ENABLED")
    ns.Options.panel.enabled:SetChecked(false)
    H.run(ns.Options.panel.enabled, "OnClick")
    assert.is_false(ns.db.enabled)
  end)
end)

describe("settings page", function()
  it("opens from the game's add-on menu by the minimap, but not in combat", function()
    local ns = H.load()
    local toc = assert(io.open("GFS_Bank/GFS_Bank.toc")):read("*a")
    local click = _G[toc:match("## AddonCompartmentFunc: (%S+)")]
    H.combat = true
    click()
    assert.is_nil(H.settings.opened)
    assert.truthy(H.printed[#H.printed]:find(ns.L.OPT_COMBAT, 1, true))
    H.combat = false
    click()
    assert.are.equal(H.settings.registered, H.settings.opened)
  end)

  it("is registered under the addon's title and opens with /gfsbank", function()
    H.load()
    assert.are.equal("GFS Bank", H.settings.registered.name)
    H.slash()
    assert.are.equal(H.settings.registered, H.settings.opened)
  end)

  -- CHARTER.md §3: name and version, separator, what the addon does, separator, the settings
  it("starts with the suite's header", function()
    local ns = H.load()
    local panel = ns.Options.panel
    local title, intro = panel._fontStrings[1], panel._fontStrings[2]
    assert.are.equal("GFS Bank 9.9.9", title._text)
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

  it("shows and changes the settings", function()
    local ns = H.load({ db = { slotSize = 45 } })
    local panel = ns.Options.panel
    assert.is_true(panel.enabled:GetChecked())
    assert.are.equal(45, panel.slotSize._value)
    panel.enabled:SetChecked(false)
    H.run(panel.enabled, "OnClick")
    panel.slotSize:SetValue(50.2)
    assert.are.same({ enabled = false, slotSize = 50 }, _G.GFS_BankDB)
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
