-- Tests for GFS UnitFrames: the bell.
local H = dofile("spec/helpers.lua")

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

  it("lets the player choose the sound, heard at once, which the game then plays too", function()
    local ns = H.load({ units = PARTY, account = { debuffs = { [744] = "Poison" } } })
    assert.are.equal(568154, H.soundFile) -- the small bell
    local menu = H.menu(H.dropdowns()[6])
    for _, sound in ipairs(ns.Alert.SOUNDS) do assert.is_truthy(menu[ns.L["SOUND_" .. sound[1]]]) end
    menu[ns.L.SOUND_RAID].pick()
    assert.are.same({ 1, 567397, 567397 }, { H.played, H.lastPlayed, H.soundFile })
    assert.are.same({ "party1:744", "player:744" }, H.held()) -- each once
    assert.are.equal(567397, _G.GFS_UnitFramesDB.soundFile)
  end)

  it("hands the new sound over after the fight when it was changed in combat", function()
    local ns = H.load({ account = { debuffs = { [744] = "Poison" } } })
    H.combat = true
    ns.Alert.SetSound(567397)
    assert.is_false(H.blocked)
    assert.are.same({ "player:744" }, H.held()) -- the old one still rings
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    assert.are.equal(567397, H.soundFile)
    assert.are.same({ "player:744" }, H.held())
  end)

  it("goes back to the small bell for a sound no longer offered", function()
    local ns = H.load({ account = { soundFile = 1 } })
    assert.are.equal(568154, ns.Alert.Sound())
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
