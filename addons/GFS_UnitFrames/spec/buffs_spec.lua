-- Tests for GFS UnitFrames: the buff slots.
local H = dofile("spec/helpers.lua")
local click, blinking = H.click, H.blinking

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
