-- The settings page's choices.
local H = dofile("spec/helpers.lua")

-- The menu whose label is text, as { value, text } pairs, and pick(value).
local function menu(text)
  local label
  for _, f in ipairs(H.frames) do
    if f._kind == "FontString" and f._text == text then label = f end
  end
  for _, f in ipairs(H.frames) do
    if f._menu and label and H.y(f) == H.y(label) + 6 then
      local choices, set = {}, nil
      f._menu(f, { CreateRadio = function(_, words, _, choose, value)
        choices[#choices + 1] = { value, words }
        set = choose
      end })
      return choices, set, f
    end
  end
end

describe("the menus", function()
  it("offer the spells known, learned meanwhile included", function()
    local ns = H.load({ class = "PALADIN", book = { 465 } })
    H.login()
    H.book = { 465, 7294, 19740 }
    H.fire("SPELLS_CHANGED")
    local choices, set, frame = menu(ns.L.OWN_AURA)
    assert.are.same({ { "auto", ns.L.AUTO }, { "none", ns.L.NONE }, { "devotion", "Devotion Aura" },
      { "retribution", "Retribution Aura" } }, choices)
    set("retribution")
    assert.are.equal("retribution", _G.GFS_BuffsCharDB.own.aura)
    assert.are.equal("Retribution Aura", frame._text)
    assert.are.equal("Retribution Aura", H.click())
    assert.are.equal(3, #menu(ns.L.BLESSING))
  end)

  it("let each buff go to the group, the player or nobody", function()
    local ns = H.load({ class = "DRUID", book = { 467, 1126 } })
    H.login()
    local choices, set = menu("Thorns")
    assert.are.equal(3, #choices)
    assert.are.equal("Mark of the Wild", H.click())
    H.auras("player", { H.aura(1126) })
    H.wait(1)
    assert.is_nil(H.click()) -- Thorns: nobody until asked
    set("self")
    assert.are.equal("Thorns", H.click())
    assert.are.equal("self", ns.char.others.thorns)
  end)
end)

describe("every class", function()
  it("has a title for each of its families, and a page", function()
    for _, class in ipairs({ "MAGE", "PRIEST", "DRUID", "PALADIN", "WARLOCK", "WARRIOR", "HUNTER",
      "SHAMAN", "ROGUE" }) do
      local ns = H.load({ class = class })
      H.login()
      assert.is_not_nil(ns.Options.panel, class)
      for _, family in ipairs(ns.Own.Families()) do
        assert.is_not_nil(ns.Locales.enUS["OWN_" .. family.key:upper()], class .. " " .. family.key)
      end
      for i, slot in ipairs(ns.Others.Slots()) do assert.is_not_nil(slot.buffs[1][2], class .. i) end
    end
  end)
end)
