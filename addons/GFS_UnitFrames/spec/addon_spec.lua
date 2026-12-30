-- Tests for GFS UnitFrames: the addon as a whole: languages, combat, settings, the player's own frame.
local H = dofile("spec/helpers.lua")
local click = H.click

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

describe("combat", function()
  it("waits for its end to add buttons and change spells", function()
    local ns = H.load({ party = 0 })
    H.combat = true
    ns.db.spells.left = { id = 635 }
    H.party[1] = _G.CreateFrame("Button")
    H.party[1]._attributes.unit, H.party[1].layoutIndex = "party1", 1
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
    assert.are.equal("party3", ns.Frames.overlays[H.party[1]].dispel.container._unit)
  end)

  it("does not open the settings, which the game blocks", function()
    local ns = H.load()
    H.combat = true
    H.slash()
    assert.is_nil(H.settings.opened)
    assert.truthy(H.printed[1]:find(ns.L.OPT_COMBAT, 1, true))
  end)
end)

describe("gear on the player's frame", function()
  it("opens the settings page, and in combat says it cannot", function()
    local ns = H.load()
    local gear = ns.Frames.overlays[_G.PlayerFrame].gear
    H.combat = true
    gear:GetScript("OnClick")(gear)
    assert.is_nil(H.settings.opened)
    assert.truthy(H.printed[1]:find(ns.L.OPT_COMBAT, 1, true))
    H.combat = false
    gear:GetScript("OnClick")(gear)
    assert.are.equal(H.settings.registered, H.settings.opened)
  end)

  it("is above the bars' button, and is a bare icon", function()
    local overlay = H.load().Frames.overlays[_G.PlayerFrame]
    assert.is_true(overlay.gear:GetFrameLevel() > overlay.bars:GetFrameLevel())
    assert.are.equal(2, #overlay.gear._textures) -- the gear and its highlight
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

  it("greys out what is about the bars only, and offers the sample party for every kind", function()
    for _, mode in ipairs({ "original", "bars", "tiles" }) do
      local ns = H.load({ db = { party = { mode = mode } } })
      local alpha = {}
      for _, fs in ipairs(ns.Options.panel._fontStrings) do alpha[fs._text] = fs._alpha or 1 end
      local grey = mode == "bars" and 1 or 0.5
      assert.are.same({ grey, grey, 1 }, { alpha[ns.L.OPT_BUFFS], alpha[ns.L.OPT_PORTRAIT], alpha[ns.L.OPT_PREVIEW] })
      local boxes = {}
      for _, f in ipairs(H.frames) do if f._kind == "CheckButton" then boxes[#boxes + 1] = f end end
      -- portraits, mini frames, theirs while alone, sample party, the game's frame, sound
      boxes[4]:SetChecked(true)
      boxes[4]:GetScript("OnClick")(boxes[4])
      assert.is_true(ns.Preview.Enabled())
      assert.is_false(ns.Mini.Enabled())
      local first, second, third = H.last(boxes[1])[5], H.last(boxes[2])[5], H.last(boxes[3])[5]
      assert.is_true(first > second and second > third)
      local buffs, kind = H.last(H.dropdowns()[5])[5], H.last(H.dropdowns()[4])[5]
      assert.is_true(kind > buffs and buffs > H.last(boxes[1])[5]) -- the buffs just under the kind
      assert.are.same({}, H.printed)
    end
  end)

  it("greys out the mini frames while alone without the mini frames", function()
    local ns = H.load()
    local label
    for _, fs in ipairs(ns.Options.panel._fontStrings) do if fs._text == ns.L.OPT_MINI_SOLO then label = fs end end
    local boxes = {}
    for _, f in ipairs(H.frames) do if f._kind == "CheckButton" then boxes[#boxes + 1] = f end end
    assert.are.equal(0.5, label._alpha)
    boxes[2]:SetChecked(true)
    boxes[2]:GetScript("OnClick")(boxes[2])
    assert.are.equal(1, label._alpha)
    boxes[3]:SetChecked(false)
    boxes[3]:GetScript("OnClick")(boxes[3])
    assert.is_false(ns.Mini.Solo())
    assert.are.same({}, H.printed)
  end)

  it("has labels short enough for the page next to a checkbox", function()
    for _, t in pairs(H.load().Locales) do
      for _, key in ipairs({ "OPT_SOUND", "OPT_PREVIEW", "OPT_PORTRAIT", "OPT_MINI", "OPT_MINI_SOLO" }) do
        assert.is_true(#t[key] <= 75, t[key])
      end
    end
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
