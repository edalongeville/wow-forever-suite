-- The search in the bank and the other characters (Search.lua), and the list rows' places.
local ME, ALT, OTHER = "Player-1-A", "Player-1-B", "Player-1-C"
local NAMES = { [1] = "Canne à pêche", [2] = "Pêche mûre", [3] = "Épée", [4] = "épaulières" }

describe("Search", function()
  local S, all, guilds
  before_each(function()
    local ns = {}
    for _, file in ipairs({ "Characters", "Search" }) do assert(loadfile("GFS_Bags/" .. file .. ".lua"))("GFS_Bags", ns) end
    S = ns.Search
    guilds = { g = { name = "Guild", tabs = { { [1] = 4, [3] = 1 }, { [1] = 6 } } }, x = { name = "Left", tabs = { { [1] = 9 } } } }
    all = {
      [ME] = { name = "Garzak", ruleset = "PvP", bags = { [1] = 1 }, equipped = { [1] = 1 }, bank = { [2] = 5, [3] = 1 } },
      [ALT] = { name = "Bardin", ruleset = "PvP", bags = { [1] = 2 }, bank = { [1] = 3, [4] = 1 } },
      [OTHER] = { name = "Tirelire", ruleset = "PvP", equipped = { [1] = 1 } },
    }
  end)

  local function find(text) return S.Elsewhere(all, guilds, ME, text, function(id) return NAMES[id] end) end

  local function show(rows)
    local t = {}
    for i, r in ipairs(rows) do t[i] = r.name .. " " .. r.owner .. " " .. (r.guild or r.entry).count end
    return t
  end

  it("ignores case and accents", function()
    assert.equal("peche", S.Fold("PÊCHE"))
    assert.equal("l'oeuf", S.Fold("L’Œuf"))
    assert.equal("меч", S.Fold("меч")) -- other alphabets are kept
  end)

  it("gives the current character's bank and everything of the others, one row per item and character", function()
    local bank, others, guild, missing = find("peche")
    assert.same({ "Pêche mûre Garzak 5" }, show(bank)) -- not its bags nor what it wears
    assert.same({ "Canne à pêche Bardin 5", "Canne à pêche Tirelire 1" }, show(others))
    assert.same({ { place = "bags", count = 2 }, { place = "bank", count = 3 } }, others[1].entry.places)
    assert.same({}, guild) -- nobody is in a guild
    assert.is_false(missing)
  end)

  it("gives a guild's bank once, all tabs together, however many characters are in it", function()
    for _, char in pairs(all) do char.guild = "g" end
    local guild = select(3, find("peche"))
    assert.same({ "Canne à pêche Guild 10" }, show(guild))
  end)

  it("looks for the text as it is, not as a pattern, from two letters on", function()
    NAMES[5] = "Potion (forte)"
    all[ALT].bags[5] = 1
    assert.same({ "Potion (forte) Bardin 1" }, show((select(2, find("(forte")))))
    NAMES[5] = nil
    assert.same({}, select(2, find("p")))
  end)

  it("says when names are missing, and leaves out the other rulesets", function()
    all[ALT].bags[99] = 1
    assert.is_true((select(4, find("peche"))))
    all[ALT].ruleset, all[OTHER].ruleset = "PvE", "PvE"
    local _, others, _, missing = find("peche")
    assert.same({}, others)
    assert.is_false(missing)
  end)
end)

describe("Layout of a list", function()
  it("puts the rows one below the other under the title, then the next category", function()
    local ns = {}
    assert(loadfile("GFS_Bags/Layout.lua"))("GFS_Bags", ns)
    local L = ns.Layout
    local lay = L.Compute({ { key = "a", slots = {}, rows = { "x", "y" } }, { key = "b", slots = {}, rows = { "z" } } }, {}, 300, 37)
    local a, b = lay.blocks[1], lay.blocks[2]
    assert.same({ { row = "x", y = L.HEADER_H }, { row = "y", y = L.HEADER_H + L.ROW_H } }, a.rows)
    assert.equal(L.HEADER_H + 2 * L.ROW_H + L.GAP, b.headerY)
    assert.equal(b.headerY + L.HEADER_H + L.ROW_H, lay.height)
  end)
end)
