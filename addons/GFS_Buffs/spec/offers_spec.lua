-- What the button suggests and what a click casts.
local H = dofile("spec/helpers.lua")

local MAGE = { 1459, 1460, 1461, 168 }
local INT, FROST = 1461, 168

local function mage(opts)
  opts = opts or {}
  opts.book = opts.book or MAGE
  return H.load(opts)
end
local function buffed() return { H.aura(INT), H.aura(FROST) } end

describe("the player's own buffs", function()
  it("suggests them one after the other, then hides", function()
    mage()
    H.login()
    assert.are.same({ "Frost Armor", "player" }, { H.click() })
    assert.are.same({ "Frost Armor", "player" }, { H.click("-Key") })
    H.auras("player", { H.aura(FROST) })
    H.wait(1)
    assert.are.same({ "Arcane Intellect", "player" }, { H.click() })
    H.auras("player", buffed())
    H.wait(1)
    assert.is_nil(H.click())
    assert.is_nil(H.button()._attributes["*type1"])
  end)

  it("takes the version for several people for the buff", function()
    mage()
    H.units.player.auras = { H.aura(FROST), H.aura(23028) }
    H.login()
    assert.is_nil(H.click())
  end)

  it("suggests the last spell used, and any of the family is fine", function()
    mage({ book = { 168, 7302, 6117 } })
    H.login()
    assert.are.equal("Ice Armor", H.click()) -- the first of the list, never used one
    H.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "x", 6117)
    H.wait(1)
    assert.are.equal("Mage Armor", H.click())
    H.auras("player", { H.aura(168) })
    H.wait(1)
    assert.is_nil(H.click())
  end)

  it("wants only the spell chosen in the options", function()
    mage({ book = { 168, 6117 }, char = { own = { armor = "mage" } } })
    H.units.player.auras = { H.aura(168) }
    H.login()
    assert.are.equal("Mage Armor", H.click())
  end)

  it("says nothing of a family set to never, or off by default", function()
    mage({ class = "PALADIN", book = { 25780, 465 }, char = { own = { aura = "none" } } })
    H.login()
    assert.is_nil(H.click())
  end)

  it("does not count another paladin's aura", function()
    mage({ class = "PALADIN", book = { 465 } })
    H.unit("party1")
    H.units.player.auras = { H.aura(465, "party1") }
    H.login()
    assert.are.equal("Devotion Aura", H.click())
  end)

  it("never suggests the cheetah by itself, but leaves it alone", function()
    mage({ class = "HUNTER", book = { 13165, 5118 } })
    H.units.player.auras = { H.aura(5118) }
    H.login()
    assert.is_nil(H.click())
    H.auras("player", {})
    H.wait(1)
    assert.are.equal("Aspect of the Hawk", H.click())
  end)

  it("suggests a tracking only after the player has used it", function()
    mage({ book = { 2580 } })
    H.login()
    assert.is_nil(H.click())
    H.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "x", 2580)
    H.tracking = { { name = "Find Minerals", active = true, type = "spell", spellID = 2580 } }
    H.wait(1)
    assert.is_nil(H.click())
    H.tracking[1].active = false
    H.wait(1)
    assert.are.equal("Find Minerals", H.click())
  end)

  it("suggests a weapon enchantment, if there is a weapon", function()
    mage({ class = "SHAMAN", book = { 8017 } })
    H.login()
    assert.is_nil(H.click())
    H.weapon = 1
    H.wait(1)
    assert.are.equal("Rockbiter Weapon", H.click())
    H.enchanted = true
    H.wait(1)
    assert.is_nil(H.click())
  end)

  it("renews in the last tenth, after what is missing", function()
    mage()
    H.units.player.auras = { H.aura(INT, "player", 100, 1800) }
    H.login()
    assert.are.equal("Frost Armor", H.click())
    H.auras("player", { H.aura(INT, "player", 100, 1800), H.aura(FROST) })
    H.wait(1)
    assert.are.equal("Arcane Intellect", H.click())
    H.auras("player", { H.aura(INT, "player", 200, 1800), H.aura(FROST) })
    H.wait(1)
    assert.is_nil(H.click())
  end)

  it("suggests nothing the game says cannot be cast, nor when it hides the buffs", function()
    mage()
    H.unusable = { [INT] = true, [FROST] = true }
    H.login()
    assert.is_nil(H.click())
    H.unusable = {}
    H.flags.secret = true
    H.auras("player", { { name = H.SECRET, spellId = H.SECRET, sourceUnit = H.SECRET } })
    H.wait(1)
    assert.is_nil(H.click())
  end)
end)

describe("the group", function()
  local function party(fields, opts)
    local ns = mage(opts)
    H.units.player.auras = buffed()
    H.unit("party1", fields)
    return ns
  end

  it("is suggested what it misses, but no mana buff for a warrior", function()
    party({ class = "PRIEST" })
    H.unit("party2", { class = "WARRIOR" })
    H.login()
    assert.are.same({ "Arcane Intellect", "party1" }, { H.click() })
    H.auras("party1", { H.aura(INT, "party2") })
    H.wait(1)
    assert.is_nil(H.click())
  end)

  it("gets the rank that suits its level", function()
    party({ class = "PRIEST", level = 5 })
    H.login()
    assert.are.same({ 1460, "party1" }, { H.click() })
    H.units.party1.level = 3
    H.wait(1)
    assert.are.same({ 1459, "party1" }, { H.click() })
  end)

  it("is left alone out of reach", function()
    for _, state in ipairs({ { dead = true }, { connected = false }, { visible = false }, { pvp = true } }) do
      state.class = "PRIEST"
      party(state)
      H.login()
      assert.is_nil(H.click())
    end
    party({ class = "PRIEST" })
    H.tooFar.party1 = true
    H.login()
    assert.is_nil(H.click())
    H.tooFar.party1 = nil
    H.wait(1)
    assert.are.equal("Arcane Intellect", H.click())
  end)

  it("is left alone when the options say so", function()
    party({ class = "PRIEST" }, { char = { others = { intellect = "self" } } })
    H.login()
    assert.is_nil(H.click())
    party({ class = "PRIEST" }, { account = { group = false } })
    H.login()
    assert.is_nil(H.click())
  end)

  it("skips the player in a raid", function()
    mage()
    H.units.player.auras = buffed()
    H.flags.raid = true
    H.units.raid1 = H.units.player
    H.unit("raid2", { class = "PRIEST" })
    H.login()
    assert.are.same({ "Arcane Intellect", "raid2" }, { H.click() })
  end)
end)

describe("blessings", function()
  local BOOK = { 19740, 19742, 20217 }
  local function paladin(class, auras, char)
    mage({ class = "PALADIN", book = BOOK, char = char })
    H.units.player.auras = { H.aura(19742) }
    H.unit("party1", { class = class, name = "Laure", surname = "Boutefeu" }).auras = auras or {}
    H.login()
    return H.click()
  end

  it("go by class", function()
    assert.are.equal("Blessing of Might", paladin("WARRIOR"))
    assert.are.equal("Blessing of Wisdom", paladin("MAGE"))
  end)

  it("are one per paladin, whichever", function()
    H.load()
    assert.is_nil(paladin("WARRIOR", { H.aura(20217) }))
    assert.are.equal("Kings", _G.GFS_BuffsCharDB.blessed["Laure Boutefeu"] == "kings" and "Kings")
  end)

  it("leave the other paladin's in place", function()
    mage({ class = "PALADIN", book = BOOK })
    H.unit("party2", { class = "PALADIN" })
    H.units.player.auras = { H.aura(19742) }
    H.unit("party1", { class = "WARRIOR" }).auras = { H.aura(25782, "party2") }
    H.units.party2.auras = { H.aura(19742) }
    H.login()
    assert.are.equal("Blessing of Kings", H.click())
  end)

  it("are the last given to that player, or the one chosen for all", function()
    assert.are.equal("Blessing of Kings", paladin("WARRIOR", nil, { blessed = { ["Laure Boutefeu"] = "kings" } }))
    assert.are.equal("Blessing of Wisdom", paladin("WARRIOR", nil, { others = { blessing = "wisdom" } }))
  end)
end)

describe("a present", function()
  local function present(opts, source)
    mage(opts or { account = { passers = false } })
    H.units.player.auras = buffed()
    H.unit("nameplate3", { class = "PRIEST", name = "Kara", surname = "Vent" })
    H.login()
    H.auras("player", buffed(), { isFullUpdate = false, addedAuras = { H.aura(1243, source or "nameplate3") } })
    H.wait(1)
  end

  it("is returned by name, giving the target back", function()
    present()
    assert.are.equal("/target Kara Vent\n/cast [help] Arcane Intellect(Rank 3)\n/cleartarget", H.click())
    H.unit("target", { hostile = true, player = false })
    H.wait(1)
    assert.truthy(H.click():find("/targetlasttarget", 1, true))
  end)

  it("is returned straight to the target", function()
    present()
    H.units.target = H.units.nameplate3
    H.wait(1)
    assert.are.same({ "Arcane Intellect", "target" }, { H.click() })
  end)

  it("is returned in a city too, and once only", function()
    present()
    H.flags.IsResting = true
    H.units.nameplate3.auras = {}
    H.wait(1)
    assert.is_not_nil(H.click())
    H.units.nameplate3.auras = { H.aura(INT) }
    H.wait(1)
    assert.is_nil(H.click())
  end)

  it("is forgotten after two minutes", function()
    present()
    H.wait(121)
    assert.is_nil(H.click())
  end)

  it("is not one from a group member, nor what a loading screen sends again", function()
    present()
    H.wait(121)
    H.auras("player", buffed(), { isFullUpdate = true, addedAuras = { H.aura(1243, "nameplate3") } })
    H.wait(1)
    assert.is_nil(H.click())
  end)

  it("never goes to a macro with a name that would break it", function()
    present()
    H.units.nameplate3.surname = "x]\n/logout"
    H.wait(1)
    assert.is_nil(H.click())
  end)
end)

describe("the players around", function()
  local function crowd(opts)
    mage(opts)
    H.units.player.auras = buffed()
    H.unit("nameplate1", { class = "WARRIOR", name = "Brok" })
    H.unit("nameplate2", { class = "PRIEST", name = "Kara" })
    H.unit("nameplate3", { class = "PRIEST", name = "Wolf", player = false })
    H.unit("nameplate4", { class = "DRUID", name = "Lune" })
    H.login()
  end
  local function press() H.button()._scripts.PostClick(H.button(), "LeftButton") end

  it("are offered what they miss, one after the other", function()
    crowd()
    assert.truthy(H.click():find("/target Kara\n", 1, true))
    press()
    assert.truthy(H.click():find("/target Lune\n", 1, true))
    H.units.nameplate2.auras = { H.aura(INT) }
    press()
    assert.is_nil(H.click())
    H.wait(11) -- the cast on Lune failed: her turn again
    assert.truthy(H.click():find("/target Lune\n", 1, true))
  end)

  it("come after the group, and after a present", function()
    crowd()
    H.unit("party1", { class = "MAGE" })
    H.wait(1)
    assert.are.same({ "Arcane Intellect", "party1" }, { H.click() })
    H.auras("player", buffed(), { isFullUpdate = false, addedAuras = { H.aura(1243, "nameplate4") } })
    H.wait(1)
    assert.truthy(H.click():find("/target Lune\n", 1, true))
  end)

  it("get a blessing when those they have are from a paladin out of sight", function()
    mage({ class = "PALADIN", book = { 19740, 19742, 20217 } })
    H.units.player.auras = { H.aura(19742) }
    H.unit("nameplate1", { class = "PALADIN", name = "Zento", surname = "Drakaris" }).auras = { H.aura(19742, "") }
    H.login()
    assert.truthy(H.click():find("Blessing of Kings", 1, true))
  end)

  it("are offered although the game hides one of their buffs", function()
    crowd()
    H.units.nameplate2.auras = { { name = H.SECRET, spellId = H.SECRET, sourceUnit = H.SECRET } }
    H.wait(1)
    assert.truthy(H.click():find("/target Kara\n", 1, true))
  end)

  it("are left alone far off or behind the camera, unless they are the target or gave a buff", function()
    for _, where in ipairs({ "distance", "behind" }) do
      crowd()
      H.units.nameplate4 = nil
      H.wait(4)
      H[where].nameplate2 = where == "distance" and 20 or true
      H.wait(1)
      assert.is_nil(H.click())
      H.slash("status")
      local said = table.concat(H.printed, "\n")
      assert.truthy(said:find(where == "distance" and "more than ten" or "behind the", 1, true))
      H.units.target = H.units.nameplate2
      H.wait(1)
      assert.are.equal("target", (select(2, H.click())))
      H.units.target = nil
      H.auras("player", buffed(), { isFullUpdate = false, addedAuras = { H.aura(1243, "nameplate2") } })
      H.wait(1)
      assert.truthy(H.click():find("/target Kara\n", 1, true))
    end
  end)

  it("stay offered for three seconds once their plate is gone, by name", function()
    crowd()
    H.units.nameplate4 = nil
    H.wait(4)
    H.units.nameplate2 = nil
    H.wait(2)
    assert.truthy(H.click():find("/target Kara\n", 1, true))
    H.wait(2)
    assert.is_nil(H.click())
  end)

  it("do not stay offered once seen with the buff", function()
    crowd()
    H.units.nameplate4 = nil
    H.wait(4)
    H.units.nameplate2.auras = { H.aura(INT) }
    H.wait(1)
    assert.is_nil(H.click())
  end)

  it("are offered under the mouse too, after those with a plate", function()
    crowd()
    H.unit("mouseover", { class = "MAGE", name = "Souris" })
    H.wait(1)
    assert.truthy(H.click():find("/target Kara\n", 1, true))
    H.units.nameplate2, H.units.nameplate4 = nil, nil
    H.wait(4)
    assert.truthy(H.click():find("/target Souris\n", 1, true))
  end)

  it("are out of range past 28 yards when the game does not tell a spell's range", function()
    mage()
    H.units.player.auras = buffed()
    H.unit("party1", { class = "PRIEST" })
    H.noRange = true
    H.distance.party1 = 40
    H.login()
    assert.is_nil(H.click())
    H.distance.party1 = 25
    H.wait(1)
    assert.are.same({ "Arcane Intellect", "party1" }, { H.click() })
  end)

  it("are named by the status when left out, with the reason", function()
    crowd()
    H.units.nameplate2.pvp = true
    H.units.nameplate4.auras = { H.aura(INT) }
    H.slash("status")
    local said = table.concat(H.printed, "\n")
    assert.truthy(said:find("- Kara: flagged for PvP", 1, true))
    assert.truthy(said:find("- Lune: misses nothing", 1, true))
  end)

  it("are offered once when they are the target too", function()
    crowd()
    H.units.target = H.units.nameplate2
    H.units.nameplate4 = nil
    H.wait(4)
    assert.are.same({ "Arcane Intellect", "target" }, { H.click() })
    press()
    assert.is_nil(H.click())
  end)

  it("are left alone in cities, when the option is off, and for a buff kept to oneself", function()
    crowd()
    H.flags.IsResting = true
    H.wait(1)
    assert.is_nil(H.click())
    crowd({ account = { passers = false } })
    assert.is_nil(H.click())
    crowd({ char = { others = { intellect = "self" } } })
    assert.is_nil(H.click())
  end)
end)

describe("when to be quiet", function()
  it("hides whenever a click would do harm", function()
    for _, flag in ipairs({ "IsMounted", "IsStealthed", "IsResting" }) do
      mage()
      H.flags[flag] = true
      H.login()
      assert.is_nil(H.click(), flag)
      H.flags[flag] = false
      H.wait(1)
      assert.is_not_nil(H.click(), flag)
    end
    for _, field in ipairs({ "dead", "taxi", "vehicle", "feign", "casting", "channel", "fighting" }) do
      mage()
      H.units.player[field] = field:find("^c") and "Fishing" or true
      H.login()
      assert.is_nil(H.click(), field)
    end
    mage()
    H.units.player.auras = { H.aura(430) }
    H.login()
    assert.is_nil(H.click())
  end)

  it("suggests in cities when asked to", function()
    mage({ account = { cities = true } })
    H.flags.IsResting = true
    H.login()
    assert.are.equal("Frost Armor", H.click())
  end)

  it("empties the button before a fight, and touches nothing during it", function()
    mage()
    H.login()
    H.fire("PLAYER_REGEN_DISABLED")
    H.combat = true
    assert.is_false(H.button()._shown)
    for _, suffix in ipairs({ "1", "-Key" }) do
      assert.is_nil(H.button()._attributes["*type" .. suffix])
      assert.is_nil(H.button()._attributes["*spell" .. suffix])
    end
    H.wait(1) -- the stub fails on any change in combat
    H.fire("GROUP_ROSTER_UPDATE")
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    H.wait(1)
    assert.is_nil(H.click())
    H.wait(2)
    assert.are.equal("Frost Armor", H.click())
  end)

  it("makes the button after the fight when the player logs in during one", function()
    mage()
    H.combat = true
    H.fire("PLAYER_LOGIN")
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    H.wait(10)
    assert.are.equal("Frost Armor", H.click())
  end)
end)

describe("the button", function()
  it("puts off what is right-clicked, for five minutes", function()
    mage()
    H.login()
    H.button()._scripts.PostClick(H.button(), "RightButton")
    assert.are.equal("Arcane Intellect", H.click())
    H.wait(299)
    assert.are.equal("Arcane Intellect", H.click())
    H.wait(2)
    assert.are.equal("Frost Armor", H.click())
  end)

  it("moves with shift, which casts nothing, and stays there", function()
    mage()
    H.login()
    assert.are.equal("", H.button()._attributes["shift-type1"])
    H.button()._hooks.OnMouseDown(H.button(), "LeftButton")
    assert.is_nil(H.button()._moved)
    H.flags.IsShiftKeyDown = true
    H.button()._hooks.OnMouseDown(H.button(), "LeftButton")
    assert.is_true(H.button()._moved)
    H.button()._hooks.OnMouseUp(H.button())
    assert.are.same({ "TOPLEFT", "TOPLEFT", 11, -22 }, _G.GFS_BuffsDB.at)
  end)

  it("stays empty with nothing to suggest, unless the option is off, but not in combat", function()
    local ns = mage()
    H.units.player.auras = buffed()
    H.login()
    assert.is_true(H.button()._shown)
    assert.is_nil(H.click())
    assert.is_nil(H.button()._attributes["*type-Key"])
    H.fire("PLAYER_REGEN_DISABLED")
    assert.is_false(H.button()._shown)
    H.wait(1)
    assert.is_true(H.button()._shown)
    ns.account.empty = false
    H.wait(1)
    assert.is_false(H.button()._shown)
  end)

  -- the name, and the spell with its scale
  local function texts()
    local found = {}
    for _, f in ipairs(H.frames) do
      local parent = f._kind == "FontString" and f._parent
      for _ = 1, 2 do parent = parent and parent._parent end
      if parent and parent == H.button() then
        if f._template == "GameFontNormal" then found[1] = f._text end
        if f._template == "GameFontHighlightSmall" then found[2], found[3] = f._text, f._textScale end
      end
    end
    return found
  end

  it("says who in their class's colour, then the spell, made smaller when it is long", function()
    mage()
    H.units.player.auras = buffed()
    H.unit("party1", { class = "PRIEST", name = "Kara", surname = "Vent" })
    H.login()
    assert.are.same({ "|cffffffffKara Vent|r", "Arcane Intellect", 1 }, texts())
    H.SPELLS[1461][1], H.SPELLS[1459][1], H.SPELLS[1460][1] = ("x"):rep(30), ("x"):rep(30), ("x"):rep(30)
    H.fire("SPELLS_CHANGED")
    H.auras("player", buffed())
    H.wait(1)
    assert.are.equal(170 / 180, texts()[3])
    H.SPELLS[1461][1], H.SPELLS[1459][1], H.SPELLS[1460][1] = "Arcane Intellect", "Arcane Intellect", "Arcane Intellect"
  end)

  it("asks the game for a spell's name once, until the spells change", function()
    mage()
    H.unit("party1", { class = "PRIEST", name = "Kara" })
    H.login()
    H.wait(1)
    local ask, asked = _G.C_Spell.GetSpellName, 0
    _G.C_Spell.GetSpellName = function(id)
      local name = ask(id)
      if name then asked = asked + 1 end -- a name the game does not give yet is asked again
      return name
    end
    H.auras("player", buffed())
    H.wait(5)
    assert.are.equal(0, asked)
    H.fire("SPELLS_CHANGED")
    H.auras("player", buffed())
    H.wait(1)
    assert.is_true(asked > 0)
  end)

  it("names the player too", function()
    mage()
    H.login()
    assert.are.same({ "|cff3fc7ebGarzak Barbecuivre|r", "Frost Armor", 1 }, texts())
  end)

  it("is above the chat and follows it, until it is moved", function()
    mage()
    H.login()
    local function at()
      local p = H.button()._points[1]
      return { p[1], p[3], p[4], p[5] }
    end
    assert.are.same({ "BOTTOMLEFT", "BOTTOMLEFT", 35, 230 }, at())
    assert.are.equal(_G.UIParent, H.button()._points[1][2]) -- never tied to the chat
    _G.ChatFrame1._top = 300
    H.wait(1)
    assert.are.same({ "BOTTOMLEFT", "BOTTOMLEFT", 35, 330 }, at())
    _G.GFS_BuffsDB.at = { "CENTER", "CENTER", 1, 2 }
    H.wait(1)
    assert.are.same({ "CENTER", "CENTER", 1, 2 }, at())
    H.slash("reset")
    assert.are.same({ "BOTTOMLEFT", "BOTTOMLEFT", 35, 330 }, at())
  end)

  it("tells its status", function()
    mage()
    H.login()
    H.slash("status")
    assert.truthy(H.printed[2]:find("Frost Armor", 1, true))
  end)
end)

describe("the icon beside the chat", function()
  local function icon() return _G.GFS_BuffsBarButton end

  it("is right under the dice of GFS Roll", function()
    mage()
    H.login()
    local dice = _G.GFS_ChatBar:Add({ id = "dice", group = "top", order = 20 })
    assert.are.equal(26, dice._points[1][5] - icon()._points[1][5])
  end)

  it("has the game's image for buffs in its proportions, or the addon's own in grey", function()
    mage()
    H.login()
    local image = icon()._textures[1]
    assert.are.equal("gamepad-radial-icon-viewbuffs", image._atlas)
    assert.are.same({ 22, 11 }, { image._w, image._h })
    mage()
    H.atlas = nil
    H.login()
    assert.is_nil(icon()._textures[1]._atlas)
    assert.is_true(icon()._textures[1]._grey)
  end)

  it("hides the button, then tells with a dot that a buff is missing", function()
    mage()
    H.login()
    assert.is_false(icon().dot._shown)
    icon()._scripts.OnClick()
    assert.is_false(H.button()._shown)
    assert.is_nil(H.button()._attributes["*type-Key"]) -- nothing cast unseen
    assert.is_true(icon().dot._shown)
    H.auras("player", buffed())
    H.wait(1)
    assert.is_false(icon().dot._shown)
    assert.is_false(H.button()._shown)
    H.auras("player", {})
    H.wait(1)
    icon()._scripts.OnClick()
    assert.is_false(icon().dot._shown)
    assert.are.equal("Frost Armor", H.click())
  end)

  it("works in combat, for after the fight", function()
    mage()
    H.login()
    H.fire("PLAYER_REGEN_DISABLED")
    H.combat = true
    icon()._scripts.OnClick()
    assert.is_false(icon().dot._shown)
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    H.wait(3)
    assert.is_false(H.button()._shown)
    assert.is_true(icon().dot._shown)
  end)
end)
