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

-- What blinks in red on a round button: a texture, "?", or nil.
local function blinking(round)
  local blink = round.blink
  if not blink or not blink:IsShown() then return nil end
  assert(blink._animation.playing and blink._animation.looping == "BOUNCE")
  assert(blink.icon:IsShown() ~= blink.mark:IsShown())
  assert(blink.fill:IsShown() == blink.mark:IsShown()) -- the whole slot, not the "?" alone
  return blink.mark:IsShown() and blink.mark._text or blink.icon._texture
end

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

  it("cover the name and the health and mana bars, not the portrait", function()
    local ns = H.load()
    local points = ns.Frames.overlays[H.party[1]].bars._points
    assert.are.same({ "TOPLEFT", H.party[1].HealthBarContainer, "TOPLEFT", 0, 16 }, points[1])
    assert.are.equal(H.party[1].ManaBar, points[2][2])
  end)

  it("change nothing on the game's own frames", function()
    H.load({ db = { spells = { left = { id = 635 } } } })
    assert.are.same({ unit = "player" }, _G.PlayerFrame._attributes)
    assert.are.same({ unit = "party1" }, H.party[1]._attributes)
  end)
end)

describe("dispel button", function()
  local function dispel(ns, frame) return ns.Frames.overlays[frame or _G.PlayerFrame].dispel end
  local function lit(b, side) return b.container._slots[side].frame._textures[1]._texture end

  it("uses Purify, then Cleanse once it is known", function()
    local ns = H.load()
    assert.are.same({ "spell", "Purify" }, { click(dispel(ns).button, 1) })
    assert.are.equal("togglemenu", (click(dispel(ns).button, 2)))
    H.byID[4987] = { 4987, "Cleanse", "", true }
    H.fire("SPELLS_CHANGED")
    assert.are.same({ "spell", "Cleanse" }, { click(dispel(ns).button, 1) })
    assert.are.equal("icon4987", dispel(ns).idle._texture)
    assert.are.equal("icon4987", lit(dispel(ns), "left"))
  end)

  it("is hidden for a character that cannot dispel, and shows once it can", function()
    local ns = H.load({ class = "MAGE", book = {} })
    local b = dispel(ns)
    for _, part in ipairs({ b.button, b.back, b.container }) do assert.is_false(part:IsShown()) end
    H.byID[475] = { 475, "Remove Lesser Curse", "", true }
    H.fire("SPELLS_CHANGED")
    for _, part in ipairs({ b.button, b.back, b.container }) do assert.is_true(part:IsShown()) end
    assert.are.same({ "spell", "Remove Lesser Curse" }, { click(b.button, 1) })
  end)

  it("shows its spell in grey, and lets the game show it in colour over it", function()
    local b = dispel(H.load(), H.party[2])
    assert.are.equal("icon1152", b.idle._texture)
    assert.is_true(b.idle._grey)
    assert.are.equal("party2", b.container._unit)
    local slot = b.container._slots.left
    assert.are.equal("HARMFUL|RAID", slot.filter)
    assert.is_nil(slot.filters) -- one dispel: whatever the game says it removes
    assert.is_nil(b.container._slots.right)
    assert.is_nil(slot.frame._textures[1]._grey)
    assert.is_truthy(b.idle._mask and slot.frame._textures[1]._mask) -- round
  end)

  it("lights the spell that removes the debuff, for a class with two", function()
    local b = dispel(H.load({ class = "PRIEST", book = {
      { 527, "Dispel Magic", "Rank 1", true }, { 528, "Cure Disease", "", true } } }))
    assert.are.same({ "spell", "Dispel Magic" }, { click(b.button, 1) })
    assert.are.same({ "spell", "Cure Disease" }, { click(b.button, 2) })
    assert.are.equal("icon527", b.idle._texture) -- the left click's
    assert.are.equal("icon527", lit(b, "left"))
    assert.are.equal("icon528", lit(b, "right"))
    local left, right = b.container._slots.left, b.container._slots.right
    assert.are.same({ includeDispelTypes = { Disease = true } }, right.filters)
    assert.are.same({ excludeDispelTypes = { Disease = true } }, left.filters)
    assert.is_true(left.frame:GetFrameLevel() > right.frame:GetFrameLevel())
  end)

  it("is a warlock's while the felhunter is out", function()
    local ns = H.load({ class = "WARLOCK", book = {} })
    local b = dispel(ns)
    assert.is_false(b.button:IsShown())
    H.pet[19505] = true
    H.fire("UNIT_PET", "player")
    assert.is_true(b.button:IsShown())
    assert.are.same({ "spell", "Spell 19505" }, { click(b.button, 1) })
    assert.are.equal("HARMFUL", b.container._slots.left.filter) -- the game does not know for a pet
    assert.are.same({ includeDispelTypes = { Magic = true } }, b.container._slots.left.filters)
    H.pet[19505] = nil
    H.fire("UNIT_PET", "player")
    assert.is_false(b.button:IsShown())
  end)

  it("is above its icons, so that it gets the click", function()
    local b = dispel(H.load())
    assert.is_true(b.button:GetFrameLevel() > b.container._slots.left.frame:GetFrameLevel())
    assert.is_true(b.container:GetFrameLevel() > b.back:GetFrameLevel())
  end)

  it("still dispels on a client without aura containers", function()
    local b = dispel(H.load({ noContainer = true }))
    assert.is_nil(b.container)
    assert.is_true(b.button:IsShown())
  end)
end)

describe("alert sound", function()
  local PARTY = { party1 = { "Laure", "PRIEST" } }
  local POISON = { 744, "Poison", true }
  local function added(unit) H.fire("UNIT_AURA", unit, { addedAuras = { {} } }) end

  it("rings for a debuff seen for the first time, then lets the game ring", function()
    H.load({ units = PARTY })
    assert.are.same({}, H.held())
    H.debuffs.party1 = { POISON }
    added("party1")
    assert.are.equal(1, H.played)
    assert.are.same({ "party1:744", "player:744" }, H.held())
    added("party1") -- the game rings now, the addon does not on top of it
    assert.are.equal(1, H.played)
  end)

  it("remembers the debuffs for the account", function()
    H.load({ units = PARTY, account = { debuffs = { [744] = "Poison", [702] = "Curse" } } })
    assert.are.same({ "party1:744", "player:744" }, H.held()) -- a paladin removes no curse
    H.load({ class = "MAGE", book = { { 475, "Remove Lesser Curse", "", true } }, units = PARTY,
      account = { debuffs = { [744] = "Poison", [702] = "Curse" } } })
    assert.are.same({ "party1:702", "player:702" }, H.held())
  end)

  it("learns without ringing what the character cannot dispel, and ignores what has no type", function()
    H.load({ units = PARTY })
    H.debuffs.party1 = { { 702, "Curse" }, { 5, nil }, { 6, "" } }
    added("party1")
    assert.are.equal(0, H.played)
    assert.are.same({}, H.held())
    assert.are.same({ [702] = "Curse" }, _G.GFS_UnitFramesDB.debuffs)
  end)

  it("rings for Forever's own types once the game calls them removable", function()
    H.load({ class = "MAGE", book = { { 475, "Remove Lesser Curse", "", true } } })
    H.debuffs.player = { { 9001, "Bane", true } }
    added("player")
    assert.are.equal(1, H.played)
    assert.are.same({ "player:9001" }, H.held())
  end)

  it("reads and hands over nothing in combat, and catches up when it ends", function()
    H.load({ units = PARTY })
    H.combat = true
    H.debuffs.party1 = { POISON }
    added("party1")
    H.fire("GROUP_ROSTER_UPDATE")
    assert.are.equal(0, H.played)
    assert.is_false(H.blocked)
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    assert.are.equal(1, H.played)
    assert.are.same({ "party1:744", "player:744" }, H.held())
  end)

  it("waits for the game's restrictions to end", function()
    H.load({ units = PARTY })
    H.restricted = true
    H.debuffs.party1 = { POISON }
    added("party1")
    assert.is_false(H.blocked)
    assert.are.same({}, H.held())
    H.restricted = false
    H.fire("ADDON_RESTRICTION_STATE_CHANGED", 4, 0)
    assert.are.same({ "party1:744", "player:744" }, H.held())
  end)

  it("covers someone who joins", function()
    H.load({ account = { debuffs = { [744] = "Poison" } } })
    assert.are.same({ "player:744" }, H.held())
    H.units.party1 = PARTY.party1
    H.fire("GROUP_ROSTER_UPDATE")
    assert.are.same({ "party1:744", "player:744" }, H.held())
  end)

  it("follows the warlock's felhunter", function()
    H.load({ class = "WARLOCK", book = {}, account = { debuffs = { [118] = "Magic" } } })
    assert.are.same({}, H.held())
    H.pet[19505] = true
    H.fire("UNIT_PET", "player")
    assert.are.same({ "player:118" }, H.held())
    H.pet[19505] = nil
    H.fire("UNIT_PET", "player")
    assert.are.same({}, H.held())
  end)

  it("is turned off and on by its checkbox, which rings when ticked", function()
    H.load({ account = { debuffs = { [744] = "Poison" } } })
    local box
    for _, f in ipairs(H.frames) do if f._kind == "CheckButton" then box = f end end
    assert.is_true(box:GetChecked())
    box:SetChecked(false)
    box._scripts.OnClick(box)
    assert.are.same({}, H.held())
    H.debuffs.player = { { 745, "Poison", true } }
    added("player")
    assert.are.equal(0, H.played)
    box:SetChecked(true)
    box._scripts.OnClick(box)
    assert.are.equal(1, H.played)
    assert.are.same({ "player:744", "player:745" }, H.held())
  end)

  it("knows the types every dispel removes", function()
    local ns = H.load()
    for _, class in pairs(ns.Classes) do
      for _, dispel in pairs(class.dispels or {}) do
        for _, id in ipairs(dispel.spells) do assert.is_truthy(ns.CURES[id], id) end
      end
    end
  end)

  it("does no harm on a client without the sounds", function()
    H.load({ units = PARTY })
    _G.C_UnitAuras.AddAuraSound = nil
    H.debuffs.party1 = { POISON }
    assert.has_no.errors(function() added("party1") end)
    assert.are.equal(1, H.played)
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

describe("spell menus", function()
  it("list the spells for an ally, without the passives, the attacks and the spells for oneself", function()
    H.load()
    local left = H.dropdowns()[1]
    local items = H.menu(left)
    assert.is_truthy(items["Holy Light"])
    assert.is_nil(items.Purify) -- the dispel button's
    assert.is_nil(items["Mend Pet"]) -- the pet's
    assert.is_nil(items["Hammer of Justice"])
    assert.is_truthy(items["Holy Shock"].items["Rank 2"]) -- the game does not call it helpful
    assert.is_nil(items["Some Passive"])
    assert.is_nil(items["Devotion Aura"])
    assert.is_nil(items["Seal of Righteousness"])
    assert.is_nil(items["Blessing of Might"]) -- the blessing slot's
    assert.is_truthy(items["Blessing of Freedom"]) -- not in the slot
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
    H.menu(H.dropdowns()[2])["Blessing of Freedom"].pick()
    local said = false
    for _, fs in ipairs(ns.Options.panel._fontStrings) do said = said or fs._text == ns.L.AFTER_COMBAT end
    assert.is_true(said)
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

describe("blessing slot (paladin)", function()
  local BOOK = { { 19740, "Blessing of Might", "Rank 1", true }, { 19742, "Blessing of Wisdom", "Rank 1", true } }
  local UNITS = { party1 = { "Laure", "PRIEST" }, party2 = { "Brom", "HUNTER" }, party3 = { "Anna", "PRIEST" } }
  local ns
  local function slot(frame) return ns.Frames.overlays[frame].buffs[1] end
  local function press(s, mouse) s.button:GetScript("PostClick")(s.button, mouse) end
  local function choose(s, name)
    press(s, "RightButton")
    H.context[name].pick()
  end
  before_each(function() ns = H.load({ book = BOOK, units = UNITS }) end)

  it("is empty at first, and its click opens the choice", function()
    local s = slot(H.party[1])
    assert.is_true(s.button:IsShown())
    assert.is_false(s.idle:IsShown())
    assert.is_nil((click(s.button, 1)))
    press(s, "LeftButton")
    assert.is_false(H.context.None.selected()) -- nothing is chosen, not even none
    assert.is_nil(H.context["Blessing of Kings"]) -- not known
  end)

  it("casts the chosen blessing, red under what the game shows of it", function()
    local s = slot(H.party[1])
    choose(s, "Blessing of Wisdom")
    assert.are.same({ "spell", "Blessing of Wisdom" }, { click(s.button, 1) })
    assert.is_true(s.idle:IsShown())
    assert.is_true(s.idle._grey)
    assert.are.equal("icon19742", blinking(s))
    assert.are.equal("party1", s.container._unit)
    assert.are.equal("HELPFUL", s.container._slots.buff.filter)
    local ids = s.container._slots.buff.filters.includeSpellIDs
    assert.is_true(ids[25290] and ids[25918]) -- any rank, and the greater blessing
    assert.is_nil(ids[19740])
    assert.is_true(s.container:GetFrameLevel() > s.back:GetFrameLevel())
    assert.is_true(s.button:GetFrameLevel() > s.container:GetFrameLevel() + 1)
    choose(s, "Blessing of Might")
    assert.is_true(s.container._slots.buff.filters.includeSpellIDs[19740])
  end)

  it("is chosen per player, the last choice for a class serving its other players", function()
    choose(slot(H.party[1]), "Blessing of Wisdom")
    assert.is_nil(slot(H.party[2]).buff) -- a hunter
    assert.are.equal("wisdom", slot(H.party[3]).buff.key) -- another priest
    choose(slot(H.party[3]), "Blessing of Might")
    assert.are.equal("wisdom", slot(H.party[1]).buff.key) -- its own choice stays
    choose(slot(H.party[3]), "None")
    assert.is_nil(slot(H.party[3]).buff)
    assert.are.equal("wisdom", slot(H.party[1]).buff.key)
  end)

  it("follows the player when the party changes", function()
    choose(slot(H.party[1]), "Blessing of Wisdom")
    choose(slot(H.party[2]), "Blessing of Might")
    H.units.party1, H.units.party2 = H.units.party2, H.units.party1
    H.fire("GROUP_ROSTER_UPDATE")
    assert.are.equal("might", slot(H.party[1]).buff.key)
    assert.are.equal("wisdom", slot(H.party[2]).buff.key)
  end)

  it("is on the player's own frame too", function()
    choose(slot(_G.PlayerFrame), "Blessing of Might")
    assert.are.same({ "spell", "Blessing of Might" }, { click(slot(_G.PlayerFrame).button, 1) })
  end)

  it("keeps a choice made in combat for its end", function()
    local s = slot(H.party[1])
    H.combat = true
    choose(s, "Blessing of Might")
    assert.is_nil(s.buff)
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    assert.are.equal("might", s.buff.key)
  end)

  it("is hidden until the character knows a blessing", function()
    ns = H.load({ book = { { 1152, "Purify", "", true } } })
    local s = slot(_G.PlayerFrame)
    for _, part in ipairs({ s.button, s.back, s.container }) do assert.is_false(part:IsShown()) end
    H.byID[19740] = { 19740, "Blessing of Might", "Rank 1", true }
    H.fire("SPELLS_CHANGED")
    assert.is_true(s.button:IsShown())
  end)
end)

describe("buff slots of the other classes", function()
  local UNITS = { party1 = { "Laure", "PRIEST" }, party2 = { "Brom", "WARRIOR" }, party3 = { "Anna" } }
  local ns
  local function load(class, book) ns = H.load({ class = class, book = book, units = UNITS }) end
  local function slot(frame, i) return ns.Frames.overlays[frame].buffs[i] end
  local PRIEST = { { 1243, "Fortitude", "Rank 1", true }, { 14752, "Divine Spirit", "Rank 1", true },
    { 976, "Shadow Protection", "Rank 1", true } }

  it("want the group's buffs on everyone without a choice, and leave the others empty", function()
    load("PRIEST", PRIEST)
    assert.are.same({ "spell", "Fortitude" }, { click(slot(H.party[1], 1).button, 1) })
    assert.are.same({ "spell", "Divine Spirit" }, { click(slot(H.party[1], 2).button, 1) })
    assert.is_nil(slot(H.party[1], 3).buff)
    assert.is_true(slot(H.party[1], 3).button:IsShown()) -- empty, its click chooses
    assert.is_true(slot(H.party[1], 1).container._slots.buff.filters.includeSpellIDs[21564]) -- the prayer
  end)

  it("do not want a mana buff on a class without mana, unless it is chosen", function()
    load("PRIEST", PRIEST)
    assert.are.equal("fortitude", slot(H.party[2], 1).buff.key)
    local s = slot(H.party[2], 2)
    assert.is_nil(s.buff)
    assert.are.equal("spirit", slot(H.party[3], 2).buff.key) -- class hidden by the game
    s.button:GetScript("PostClick")(s.button, "RightButton")
    H.context["Divine Spirit"].pick()
    assert.are.equal("spirit", s.buff.key)
  end)

  it("can be turned off for a player", function()
    load("PRIEST", PRIEST)
    local s = slot(H.party[1], 1)
    s.button:GetScript("PostClick")(s.button, "RightButton")
    H.context.None.pick()
    assert.is_nil(s.buff)
    assert.is_false(s.idle:IsShown())
    assert.is_false(s.container:IsShown())
    assert.are.equal("fortitude", slot(H.party[2], 1).buff.key)
  end)

  it("fill the places in order with the slots the character knows", function()
    load("PRIEST", { PRIEST[1], PRIEST[3] })
    assert.are.equal("fortitude", slot(H.party[1], 1).slot.key)
    assert.are.equal("shadow", slot(H.party[1], 2).slot.key)
    assert.is_false(slot(H.party[1], 3).button:IsShown())
  end)

  it("cast on the player a buff that covers the group around", function()
    load("WARRIOR", { { 6673, "Battle Shout", "Rank 1", true, false, 0 } })
    local b = slot(H.party[1], 1).button
    assert.are.same({ "spell", "Battle Shout" }, { click(b, 1) })
    assert.are.equal("player", b._attributes["*unit1"])
    assert.are.equal("party1", slot(H.party[1], 1).container._unit) -- but watched on each member
    load("PRIEST", PRIEST)
    assert.is_nil(slot(H.party[1], 1).button._attributes["*unit1"])
  end)

  it("do not exist for a rogue, whose bars keep the game's clicks", function()
    load("ROGUE", {})
    local overlay = ns.Frames.overlays[_G.PlayerFrame]
    assert.are.equal(0, #overlay.buffs)
    assert.is_false(overlay.dispel.button:IsShown())
    assert.are.equal("target", (click(overlay.bars, 1)))
  end)
end)

describe("blinking", function()
  local BOOK = { { 19740, "Blessing of Might", "Rank 1", true } }
  local UNITS = { party1 = { "Laure", "PRIEST" }, party2 = { "Brom", "WARRIOR" } }
  local function slot(ns, frame, i) return ns.Frames.overlays[frame].buffs[i or 1] end
  local function choose(s, name)
    s.button:GetScript("PostClick")(s.button, "RightButton")
    H.context[name].pick()
  end

  it("is a question mark on a blessing slot while none is chosen, also after picking None", function()
    local ns = H.load({ book = BOOK, units = UNITS })
    local s = slot(ns, _G.PlayerFrame)
    assert.are.equal("?", blinking(s))
    choose(s, "Blessing of Might")
    assert.are.equal("icon19740", blinking(s))
    choose(s, "None")
    assert.are.equal("?", blinking(s))
    -- a None saved by an earlier version
    ns = H.load({ book = BOOK, units = UNITS,
      db = { buffs = { blessing = { players = { Garzak = false }, classes = {} } } } })
    assert.are.equal("?", blinking(slot(ns, _G.PlayerFrame)))
  end)

  it("stops with None on the other classes' slots, where None is ticked only once picked", function()
    local ns = H.load({ class = "DRUID", book = { { 467, "Thorns", "Rank 1", true } }, units = UNITS })
    local s = slot(ns, H.party[1])
    assert.are.equal("?", blinking(s))
    s.button:GetScript("PostClick")(s.button, "RightButton")
    assert.is_false(H.context.None.selected())
    H.context.None.pick()
    assert.is_true(H.context.None.selected())
    assert.is_nil(blinking(s))
  end)

  it("is still for someone offline, and starts again when they come back, in combat too", function()
    local ns = H.load({ book = BOOK, units = UNITS })
    local none, chosen = slot(ns, H.party[1]), slot(ns, H.party[2])
    choose(chosen, "Blessing of Might")
    H.combat = true
    H.offline = { party1 = true, party2 = true }
    H.fire("UNIT_CONNECTION", "party1", false)
    assert.is_nil(blinking(none))
    assert.is_nil(blinking(chosen))
    assert.is_true(chosen.idle:IsShown()) -- the grey icon stays
    H.offline = {}
    H.fire("UNIT_CONNECTION", "party1", true)
    assert.are.equal("?", blinking(none))
    assert.are.equal("icon19740", blinking(chosen))
  end)

  it("spares a warrior's slot for a mana buff", function()
    local ns = H.load({ class = "PRIEST", book = { { 14752, "Divine Spirit", "Rank 1", true } }, units = UNITS })
    assert.are.equal("icon14752", blinking(slot(ns, H.party[1])))
    assert.is_nil(blinking(slot(ns, H.party[2])))
  end)

  it("is under the game's icon, itself under the button", function()
    local ns = H.load({ book = BOOK, units = UNITS })
    local s = slot(ns, _G.PlayerFrame)
    choose(s, "Blessing of Might")
    local lit = s.container._slots.buff.frame
    assert.is_true(s.back:GetFrameLevel() < s.blink:GetFrameLevel())
    assert.is_true(s.blink:GetFrameLevel() < lit:GetFrameLevel())
    assert.is_true(lit:GetFrameLevel() < s.button:GetFrameLevel())
  end)

  it("starts again when the frame shows, and never touches the dispel button", function()
    local ns = H.load({ units = UNITS })
    local blink = slot(ns, _G.PlayerFrame).blink
    blink:GetScript("OnHide")(blink)
    assert.is_false(blink._animation.playing)
    blink:GetScript("OnShow")(blink)
    assert.is_true(blink._animation.playing)
    assert.is_nil(ns.Frames.overlays[_G.PlayerFrame].dispel.blink)
  end)
end)

describe("the party's longer bars", function()
  local function sizes(frame)
    local h, m = frame.HealthBarContainer.HealthBar, frame.ManaBar
    return { h._w, h._h, m._w, m._h, frame.Name._w }
  end
  local WIDE, GAME = { 117, 15.3, 117, 15.3, 102 }, { 70, 10, 74, 7, 55 }

  it("are longer, taller and of the same height, on the four frames", function()
    local ns = H.load()
    for _, frame in ipairs(H.party) do
      assert.are.same(WIDE, sizes(frame))
      assert.are.equal(0, frame.Texture._alpha)
      for _, piece in ipairs(ns.PartyBars.looks[frame].pictures[1].pieces) do assert.is_true(piece:IsShown()) end
    end
    assert.is_nil(_G.PlayerFrame.HealthBarContainer._w) -- the party's only
  end)

  -- a piece: its place in the frame, and in the player's art (198 x 71, centred on 116, 50)
  local function place(p)
    local at, c = p._points[1], p._coords
    return { x = at[4], y = -at[5], w = p._w, h = p._h,
      from = c[1] / 0.5 * 198 + 17, to = c[2] / 0.5 * 198 + 17,
      top = c[3] / 0.25 * 71 + 14.5, bottom = c[4] / 0.25 * 71 + 14.5 }
  end

  it("are drawn from the player's art, without a gap", function()
    local pieces = H.load().PartyBars.looks[H.party[1]].pictures[1].pieces
    assert.are.equal(4 * 7 + 1, #pieces) -- columns by rows, and the ring
    local left, right, top, bottom, area = 99, 0, 99, 0, 0
    for i, p in ipairs(pieces) do
      assert.are.equal("UI-HUD-UnitFrame-Player-PortraitOn", p._texture)
      if i < #pieces then
        local at = place(p)
        assert.is_true(at.w > 0 and at.h > 0)
        assert.is_true(at.to > at.from and at.bottom > at.top)
        left, right = math.min(left, at.x), math.max(right, at.x + at.w)
        top, bottom = math.min(top, at.y), math.max(bottom, at.y + at.h)
        area = area + at.w * at.h
      end
    end
    assert.is_true(math.abs(area - (right - left) * (bottom - top)) < 1e-6)
  end)

  it("keep the edges as thick as each other, and stretch only what is between", function()
    local pieces = H.load().PartyBars.looks[H.party[1]].pictures[1].pieces
    for i = 1, 7 do -- the rows of the first column; edges are the odd ones
      local at = place(pieces[i])
      if i % 2 == 1 then assert.is_true(math.abs(at.h / (at.bottom - at.top) - 0.9) < 1e-6) end
      assert.is_true(math.abs(at.w / (at.to - at.from) - 0.9) < 1e-6) -- the upright by the bars
    end
  end)

  it("have their left end behind the ring, taken clear of it", function()
    local ns = H.load()
    local looks = ns.PartyBars.looks[H.party[1]].pictures
    local pieces = looks[1].pieces
    for i = 1, #pieces - 1 do assert.is_true(place(pieces[i]).from >= 85) end -- the ring ends there
    local ring, end_ = place(pieces[#pieces]), place(pieces[#pieces - 1])
    assert.is_true(end_.x > ring.x and end_.x < ring.x + ring.w)
    assert.is_true(math.abs(ring.w / (ring.to - ring.from) - ring.h / (ring.bottom - ring.top)) < 1e-6)
    assert.is_truthy(pieces[#pieces]._mask)
    assert.are.equal(3 * 7 + 1, #looks[3].pieces) -- the glow above the portrait goes without it
  end)

  it("fill their boxes, whose corners the game's masks would cut", function()
    H.load()
    local frame = H.party[1]
    local health, mana = frame.HealthBarContainer, frame.ManaBar
    local function at(f) local p = f._points[#f._points] return { p[4], f._w, f._h } end
    assert.are.same(at(health), at(mana))
    for _, mask in ipairs({ health.HealthBarMask, mana.ManaBarMask }) do
      assert.are.equal("Interface\\Buttons\\WHITE8X8", mask._texture)
    end
  end)

  it("stay level with the portrait", function()
    H.load()
    local frame = H.party[1]
    local health, mana = frame.HealthBarContainer, frame.ManaBar
    assert.are.equal(-13, health._points[#health._points][5])
    local top, bottom = -5, -mana._points[#mana._points][5] + mana._h + 3
    assert.is_true(math.abs((top + bottom) / 2 - 23.7) < 3)
  end)

  it("have a larger portrait, still in its ring, and the game's while it lays the frame out in combat", function()
    local ns = H.load()
    local frame = H.party[1]
    local function centre(f)
      local at = f._points[#f._points]
      return at[4] + f._w / 2, at[5] - f._h / 2
    end
    local x, y = centre(frame.Portrait)
    assert.is_true(frame.Portrait._w > 37 * 1.4)
    local ring = ns.PartyBars.looks[frame].pictures[1].pieces[29]
    local ringX, ringY = centre(ring)
    assert.is_true(math.abs(x - ringX) < 4 and math.abs(y - ringY) < 4)
    H.combat = true
    frame:ToPlayerArt()
    assert.are.equal(37, frame.Portrait._w)
    assert.are.same({ 7, -6 }, { frame.Portrait._points[#frame.Portrait._points][4],
      frame.Portrait._points[#frame.Portrait._points][5] })
    assert.are.equal(0.6, frame.PartyMemberOverlay.PVPIcon._scale)
    local crest = frame.PartyMemberOverlay.PVPIcon._points
    assert.is_true(math.abs(crest[#crest][4] - 24) < 1e-6 and math.abs(crest[#crest][5] + 68) < 1e-6)
  end)

  it("have the dispel button over their corner, under the debuffs and clear of the row", function()
    local button = H.load().Frames.overlays[H.party[1]].dispel.button
    local at = button._points[1]
    local left, top, bottom = at[4] - button._w / 2, at[5] + button._h / 2, at[5] - button._h / 2
    assert.is_true(left < 185 and left > 176) -- the art ends at 185
    assert.is_true(top < -15) -- the debuffs are 15 high
    assert.is_true(bottom >= -53) -- where the row starts
    assert.is_true(H.party[1].NotPresentIcon._points[1][4] + 120 > at[4] + button._w / 2)
  end)

  it("come back after the game lays the frame out, at the end of the fight if in combat", function()
    local ns = H.load()
    local frame = H.party[1]
    frame:ToPlayerArt()
    assert.are.same(WIDE, sizes(frame))
    H.combat = true
    frame:ToPlayerArt()
    assert.are.same(GAME, sizes(frame))
    assert.are.equal(1, frame.Texture._alpha)
    assert.is_false(ns.PartyBars.looks[frame].pictures[1].pieces[1]:IsShown())
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    assert.are.same(WIDE, sizes(frame))
    assert.are.equal(0, frame.Texture._alpha)
  end)

  it("have the glows follow the game's", function()
    local ns = H.load()
    local frame = H.party[1]
    local glow = ns.PartyBars.looks[frame].pictures[2].pieces[1]
    assert.is_false(glow:IsShown())
    frame.Flash:SetVertexColor(1, 0, 0)
    frame.Flash:Show()
    assert.is_true(glow:IsShown())
    assert.are.same({ 1, 0, 0 }, glow._vertex)
    frame.Flash:Hide()
    assert.is_false(glow:IsShown())
  end)

  it("write a name still too long smaller, and the next one at its size", function()
    H.load()
    local name = H.party[1].Name
    name:SetText("Garzak Barbecuivre")
    assert.is_true(name._textScale < 1 and name._textScale >= 0.75)
    name:SetText("Panda Moisi")
    assert.are.equal(1, name._textScale)
  end)

  it("are left to the game on a client whose frame is made otherwise", function()
    local ns = H.load({ noAtlas = true })
    assert.is_nil(H.party[1].HealthBarContainer._w)
    assert.is_nil(H.party[1].Texture._alpha)
    assert.are.equal(122, ns.Frames.overlays[H.party[1]].dispel.button._points[1][4])
  end)
end)

describe("the party members' buffs", function()
  local BOOK = { { 19740, "Blessing of Might", "Rank 1", true } }
  local function row(ns, i) return ns.Frames.overlays[H.party[i or 1]].auras end
  local function last(frame) return frame._points[#frame._points] end
  local function look(r) r.zone._scripts.OnUpdate(r.zone, 0.2) end

  it("are drawn by the game under each frame: the player's, then the others' on hover", function()
    local ns = H.load({ book = {} })
    for i = 1, 4 do
      local r = row(ns, i)
      local mine, others = r.container._groups.buffs, r.others.container._groups.buffs
      assert.are.same({ "party" .. i, "party" .. i }, { r.container._unit, r.others.container._unit })
      -- the player's own, not any player's
      assert.are.same({ "HELPFUL|PLAYER", "HELPFUL|!PLAYER" }, { mine.filter, others.filter })
      assert.is_nil(mine.filters.isFromPlayerOrPlayerPet)
      assert.are.same({ true, false, false }, { r.container:IsShown(), r.others.container:IsShown(), r.line:IsShown() })
      assert.is_true(mine.button._w > others.button._w)
      assert.is_truthy(mine.button._icon and mine.button._cooldown and mine.button._count and mine.button._time)
      assert.is_nil(others.button._time)
      assert.are.equal(1, #mine.button._textures) -- the icon alone, no border
      assert.are.equal(1, #others.button._textures)
      assert.are.equal(65, last(r.container)[4])
      assert.is_true(math.abs(-52.8 - last(r.container)[5]) < 1e-6)
      -- both follow the player's buffs, however many
      for _, f in ipairs({ r.line, r.others.container }) do
        assert.are.same({ "TOPLEFT", "TOPRIGHT" }, { last(f)[1], last(f)[3] })
        assert.are.equal(r.container, last(f)[2])
      end
      assert.is_true(last(r.line)[4] + r.line._w < last(r.others.container)[4])
    end
    assert.is_nil(ns.Frames.overlays[_G.PlayerFrame].auras)
  end)

  it("show the others' while the mouse is over the bars, then over the row, in combat too", function()
    local ns = H.load()
    local r, bars = row(ns), ns.Frames.overlays[H.party[1]].bars
    local function open(over, n)
      H.over = over
      look(r)
      local x = row(ns, n or 1)
      assert.are.equal(x.others.container:IsShown(), x.line:IsShown())
      return x.others.container:IsShown()
    end
    H.combat = true
    assert.is_false(open(r.zone)) -- the row alone does not open them
    assert.is_true(open(bars))
    assert.is_false(open(bars, 2))
    assert.is_true(open(r.zone))
    assert.is_false(open(H.party[1])) -- the portrait
  end)

  it("come after the slots, and leave out what these show", function()
    local ns = H.load({ book = BOOK, units = { party1 = { "Laure", "PRIEST" } },
      db = { buffs = { blessing = { players = { Laure = "might" }, classes = {} } } } })
    local r, slot = row(ns), ns.Frames.overlays[H.party[1]].buffs[1]
    for _, container in ipairs({ r.container, r.others.container }) do
      local without = container._groups.buffs.filters.excludeSpellIDs
      assert.is_true(without[19740] and without[25916])
      assert.is_nil(without[19742]) -- another paladin's
    end
    assert.is_nil(next(row(ns, 2).container._groups.buffs.filters.excludeSpellIDs)) -- nothing chosen
    local at = last(slot.button)
    assert.is_true(at[4] - slot.size / 2 >= 48 and at[4] + slot.size / 2 <= last(r.container)[4])
    assert.is_truthy(slot.container._slots.buff.frame._time)
  end)

  it("replace the game's box for the members, not for the player's pet", function()
    H.load()
    local box = _G.PartyMemberBuffTooltip
    box:UpdateTooltip(H.party[1])
    assert.is_false(box:IsShown())
    box:UpdateTooltip(_G.CreateFrame("Button"))
    assert.is_true(box:IsShown())
  end)

  it("send the game's debuffs to the right, and go under the pet with the slots when it is shown", function()
    local ns = H.load({ cvars = { showPartyPets = "1" } })
    assert.are.same({ "TOPLEFT", 188, 0 }, H.party[1].AuraFrameContainer._points[1])
    assert.is_true(math.abs(-52.8 - 21 - last(row(ns).container)[5]) < 1e-6)
    assert.is_true(math.abs(-61.8 - 21 - last(ns.Frames.overlays[H.party[1]].buffs[1].button)[5]) < 1e-6)
  end)

  it("leave the game's box on a client without aura containers", function()
    local ns = H.load({ noContainer = true })
    assert.is_nil(ns.Frames.overlays[H.party[1]].auras)
    _G.PartyMemberBuffTooltip:UpdateTooltip(H.party[1])
    assert.is_true(_G.PartyMemberBuffTooltip:IsShown())
  end)
end)

describe("the room between the party's frames", function()
  local function y(i) return H.party[i]._points[#H.party[i]._points][5] end

  it("is larger than the game's, also after it stacks them again", function()
    local more = H.load().PartyLayout.between
    for _ = 1, 2 do
      for i = 1, 4 do assert.are.equal(-(63 + more) * (i - 1), y(i)) end
      _G.PartyFrame:Layout()
    end
    assert.is_nil(_G.PartyFrame.spacing) -- never written
  end)

  it("does not add up on a hidden frame, which the game leaves in place", function()
    local more = H.load().PartyLayout.between
    H.party[3]:Hide()
    for _ = 1, 3 do _G.PartyFrame:Layout() end
    assert.are.equal(-2 * (63 + more), y(3))
    H.party[3]:Show()
    _G.PartyFrame:Layout()
    assert.are.equal(-2 * (63 + more), y(3))
  end)

  it("comes back at the end of the fight when the group changed in combat", function()
    local more = H.load().PartyLayout.between
    H.combat = true
    _G.PartyFrame:Layout()
    assert.are.equal(-63, y(2))
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    assert.are.equal(-(63 + more), y(2))
  end)

  it("is the game's where the addon does not lengthen the frames", function()
    H.load({ noAtlas = true })
    assert.are.equal(-63, y(2))
  end)
end)

describe("the player's slots", function()
  it("are under the bars, or around the portrait where the game shows something there", function()
    local function y(class, id)
      local ns = H.load({ class = class, book = { { id, "Buff", "Rank 1", true } } })
      return ns.Frames.overlays[_G.PlayerFrame].buffs[1].button._points[1][4]
    end
    assert.are.equal(102, y("PALADIN", 19740))
    assert.are.equal(58, y("WARLOCK", 5697))
    assert.are.equal(58, y("DRUID", 467))
  end)
end)

describe("a unit out of reach", function()
  local BOOK = { { 635, "Holy Light", "Rank 1", true }, { 19740, "Blessing of Might", "Rank 1", true },
    { 1152, "Purify", "", true }, { 1328548, "Oath of Light", "", true } }
  local function load(opts)
    opts = opts or {}
    opts.book = opts.book or BOOK
    opts.units = { party1 = { "Laure", "PRIEST" } }
    opts.db = opts.db or { spells = { left = { id = 635 } },
      buffs = { blessing = { players = { Laure = "might" }, classes = {} } } }
    return H.load(opts)
  end
  local function hover(button) button._hooks.OnEnter(button) end
  local function stopped(button, n)
    local guard = button.guards and button.guards[n]
    return guard ~= nil and guard:IsShown()
  end

  local function slotOf(ns) return ns.Frames.overlays[H.party[1]].buffs[1].button end

  it("stops the buffs, in combat too, and never a heal or a dispel", function()
    local ns = load({ db = { spells = { left = { id = 635 }, right = { id = 635 }, middle = { id = 635 } },
      buffs = { blessing = { players = { Laure = "might" }, classes = {} } } } })
    local party, focus = ns.Frames.overlays[H.party[1]], ns.Frames.focus
    local buffs = { party.buffs[1].button, focus.focus.button }
    for _, b in ipairs(buffs) do
      hover(b)
      assert.is_false(stopped(b, 1))
    end
    H.combat = true
    H.far = { party1 = true, focus = true }
    for _, b in ipairs(buffs) do
      hover(b)
      assert.is_true(stopped(b, 1))
      assert.is_true(b.guards[1]:GetFrameLevel() > b:GetFrameLevel())
    end
    buffs[1].guards[1]:GetScript("OnMouseUp")(buffs[1].guards[1])
    assert.are.same({ "Out of range." }, H.errors)
    for _, b in ipairs({ party.bars, party.dispel.button, focus.bars }) do
      hover(b)
      for n = 1, 3 do assert.is_false(stopped(b, n)) end
    end
  end)

  it("stops every spell for someone offline, whom the game would replace by the player", function()
    local ns = load({ db = { spells = { left = { id = 635 } },
      buffs = { blessing = { players = { Laure = "might" }, classes = {} } } } })
    local party, other = ns.Frames.overlays[H.party[1]], ns.Frames.overlays[H.party[2]]
    H.combat = true
    H.offline = { party1 = true }
    H.fire("UNIT_CONNECTION", "party1", false)
    for _, b in ipairs({ party.bars, party.dispel.button, party.buffs[1].button }) do
      assert.is_true(stopped(b, 1))
    end
    assert.is_false(stopped(party.bars, 2)) -- the menu
    assert.is_false(stopped(other.bars, 1))
    party.bars.guards[1]:GetScript("OnMouseUp")(party.bars.guards[1])
    assert.are.same({ "Offline" }, H.errors)
    H.offline = {}
    H.fire("UNIT_CONNECTION", "party1", true)
    assert.is_false(stopped(party.bars, 1))
    _G.UnitIsConnected = function() return nil end -- unknown: nothing is held back
    hover(party.bars)
    assert.is_false(stopped(party.bars, 1))
  end)

  it("lets the other mouse buttons through: menu, choice of a buff", function()
    local b = slotOf(load())
    assert.are.same({ RightButton = true, MiddleButton = true, Button4 = true, Button5 = true }, b.guards[1]._through)
    assert.is_nil(b.guards[2])
  end)

  it("lets go of a unit that came back, the mouse never seen over the button", function()
    local ns = load()
    local b = slotOf(ns)
    H.noRange["Blessing of Might:party1"] = true
    ns.Frames.Update()
    assert.is_true(stopped(b, 1))
    H.noRange = {}
    for _, f in ipairs(H.frames) do
      if f._parent == b and f._scripts.OnUpdate then f._scripts.OnUpdate(f, 0.3) end
    end
    assert.is_false(stopped(b, 1))
  end)

  it("is explained by /gfsunitframes range", function()
    load()
    H.noRange["Blessing of Might:party1"] = true
    H.slash("range")
    local text = table.concat(H.printed, "\n")
    assert.truthy(text:find("party1, click 1, Blessing of Might: stopped false, seen true, in range false", 1, true))
  end)

  it("does not stop a buff cast on oneself", function()
    local ns = load({ class = "WARRIOR", book = { { 6673, "Battle Shout", "Rank 1", true, false, 0 } }, db = {} })
    assert.is_nil(slotOf(ns).guards)
  end)
end)

describe("the last clicks in combat", function()
  local function report()
    H.printed = {}
    H.slash("clicks")
    return table.concat(H.printed, "\n")
  end

  it("are told: received or not, what was over, what the game said", function()
    local ns = H.load()
    local bars = ns.Frames.overlays[H.party[1]].bars
    H.over = bars
    H.fire("GLOBAL_MOUSE_UP", "LeftButton") -- not in combat
    assert.truthy(report():find(ns.L.CLICKS_NONE, 1, true))
    H.now = 100
    H.combat = true
    H.fire("PLAYER_REGEN_DISABLED")
    H.now = 102
    H.fire("GLOBAL_MOUSE_UP", "LeftButton")
    bars._hooks.PostClick(bars)
    H.fire("UI_ERROR_MESSAGE", 50, "Not yet.")
    H.now = 103
    H.focus = { GetDebugName = function() return "SomeFrame" end }
    H.fire("GLOBAL_MOUSE_UP", "LeftButton")
    local text = report()
    local function has(line) assert.truthy(text:find(line, 1, true)) end
    has("2.0 s into the fight, party1, bars: received true, covered by -, game says Not yet.")
    has("3.0 s into the fight, party1, bars: received false, covered by SomeFrame, game says -")
  end)
end)

describe("focus", function()
  local OATH = { 1328548, "Oath of Light", "", true }
  local HOLY = { 635, "Holy Light", "Rank 1", true }

  it("has the clicks on its bars, and no slot, dispel or gear", function()
    local ns = H.load({ book = { HOLY, OATH }, db = { spells = { left = { id = 635 } } } })
    local focus = ns.Frames.focus
    assert.are.same({ "spell", "Holy Light" }, { click(focus.bars, 1) })
    assert.are.equal("togglemenu", (click(focus.bars, 2)))
    assert.are.equal("focus", focus.bars._parent._attributes.unit)
    assert.are.same({ 0, nil, nil }, { #focus.buffs, focus.dispel, focus.gear })
    assert.are.same({ unit = "focus" }, _G.FocusFrame._attributes) -- the game's frame is untouched
  end)

  it("shows them for an ally only, which the game decides, in combat too", function()
    local focus = H.load({ book = { OATH } }).Frames.focus
    local holder = focus.bars._parent
    assert.are.equal("[@focus,help] show; hide", holder._drivers.visibility)
    for _, part in ipairs({ focus.focus.button, focus.focus.back, focus.focus.container }) do
      assert.are.equal(holder, part._parent)
    end
  end)

  it("watches the paladin's own oath, grey and blinking without it, cast by a click", function()
    local oath = H.load({ book = { OATH } }).Frames.focus.focus
    assert.are.same({ "spell", "Oath of Light" }, { click(oath.button, 1) })
    assert.are.equal("icon1328548", oath.idle._texture)
    assert.is_true(oath.idle._grey)
    assert.are.equal("icon1328548", blinking(oath))
    assert.are.equal("focus", oath.container._unit)
    local slot = oath.container._slots.focus
    assert.are.equal("HELPFUL|PLAYER", slot.filter)
    assert.are.same({ includeSpellIDs = { [1328548] = true } }, slot.filters)
    assert.is_nil(slot.frame._textures[1]._grey)
  end)

  it("has no oath until the talent is learned", function()
    local ns = H.load({ book = { HOLY } })
    local oath = ns.Frames.focus.focus
    assert.is_false(oath.button:IsShown())
    assert.is_nil((click(oath.button, 1)))
    H.byID[1328548] = OATH
    H.fire("SPELLS_CHANGED")
    assert.is_true(oath.button:IsShown())
    assert.is_nil(H.load({ class = "MAGE", book = {} }).Frames.focus.focus)
  end)

  it("reads the auras again when it changes, in combat too", function()
    local container = H.load({ book = { OATH } }).Frames.focus.focus.container
    local before = container._reads
    H.combat = true
    H.fire("PLAYER_FOCUS_CHANGED")
    assert.are.equal(before + 1, container._reads)
  end)

  it("keeps the oath out of the clicks' list", function()
    local list = H.load({ book = { HOLY, OATH } }).Spells.Helpful()
    assert.are.equal(1, #list)
    assert.are.equal("Holy Light", list[1].name)
  end)

  it("is left alone on a client without the frame's parts", function()
    local ns = H.load()
    _G.FocusFrame.TargetFrameContent = nil
    assert.is_nil(ns.Focus.Bars(_G.FocusFrame))
  end)
end)

describe("the classes' data", function()
  local CLASSES = { "DRUID", "HUNTER", "MAGE", "PALADIN", "PRIEST", "ROGUE", "SHAMAN", "WARLOCK", "WARRIOR" }

  it("covers the nine classes of Forever, each loading with all its spells", function()
    for _, class in ipairs(CLASSES) do
      local data = H.load().Classes[class]
      assert.is_table(data, class)
      local book, pet = {}, {}
      for _, slot in ipairs(data.buffs or {}) do
        for _, buff in ipairs(slot.buffs) do book[#book + 1] = { buff.ids[1], buff.key, "", true } end
      end
      for _, dispel in pairs(data.dispels or {}) do
        if dispel.pet then
          pet[dispel.spells[1]] = true
        else
          book[#book + 1] = { dispel.spells[1], "dispel" .. dispel.spells[1], "", true }
        end
      end
      local ns = H.load({ class = class, book = book, pet = pet })
      for _, frame in ipairs({ _G.PlayerFrame, unpack(H.party) }) do
        local overlay = ns.Frames.overlays[frame]
        assert.are.equal(data.dispels ~= nil, overlay.dispel.button:IsShown(), class)
        assert.is_nil(overlay.dispel.error)
        assert.are.equal(#(data.buffs or {}), #overlay.buffs, class)
        for _, round in ipairs(overlay.buffs) do
          assert.is_true(round.button:IsShown(), class)
          assert.is_nil(round.error)
        end
      end
      assert.are.same({}, ns.Spells.Helpful()) -- all of them have their own button
    end
  end)

  it("is consistent: unique spells, wanted buffs that exist, types where they are needed", function()
    local ns = H.load()
    for class, data in pairs(ns.Classes) do
      local seen, keys = {}, {}
      assert.is_true(#(data.buffs or {}) <= 3, class)
      for _, slot in ipairs(data.buffs or {}) do
        assert.is_nil(keys[slot.key], class)
        keys[slot.key] = true
        local wanted = slot.wanted == nil
        for _, buff in ipairs(slot.buffs) do
          wanted = wanted or buff.key == slot.wanted
          for _, ids in ipairs({ buff.ids, buff.group or {} }) do
            for _, id in ipairs(ids) do
              assert.is_nil(seen[id], class .. " " .. id)
              seen[id] = true
            end
          end
        end
        assert.is_true(wanted, class .. " " .. slot.key)
      end
      for side, dispel in pairs(data.dispels or {}) do
        assert.is_true(dispel.types ~= nil or side == "left" and not dispel.pet, class)
      end
    end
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
