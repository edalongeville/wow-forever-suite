-- What the characters own: the pure sums (Characters.lua), then the addon reading and showing them.
local H = require("spec.helpers")

local ME, ALT, OTHER = "Player-1-A", "Player-1-B", "Player-1-C"

describe("Characters", function()
  local C
  before_each(function()
    local ns = {}
    assert(loadfile("GFS_Bags/Characters.lua"))("GFS_Bags", ns)
    C = ns.Characters
  end)

  local function names(list)
    local t = {}
    for i, e in ipairs(list) do t[i] = e.char.name end
    return t
  end

  it("lists the owners by name with their places, and the total", function()
    local all = {
      [ME] = { name = "garzak", ruleset = "PvP", bags = { [4] = 8 }, bank = { [4] = 4 }, equipped = {} },
      [ALT] = { name = "Bardin", ruleset = "PvP", bags = { [4] = 1 } },
      [OTHER] = { name = "Brom", ruleset = "PvP", bags = { [5] = 1 } },
    }
    local owners, total = C.Owners(all, 4, ME)
    assert.same({ "Bardin", "garzak" }, names(owners))
    assert.equal(13, total)
    assert.is_false(owners[1].current)
    assert.is_true(owners[2].current)
    assert.equal(12, owners[2].count)
    assert.same({ { place = "bags", count = 8 }, { place = "bank", count = 4 } }, owners[2].places)
  end)

  it("lists each guild's bank once, only for the guilds of these characters", function()
    local all = { [ME] = { name = "A", guild = "g" }, [ALT] = { name = "B", guild = "g" }, [OTHER] = { name = "C" } }
    local guilds = {
      g = { name = "Guild", tabs = { [1] = { [4] = 2 }, [3] = { [4] = 5 } } },
      old = { name = "Left", tabs = { [1] = { [4] = 9 } } },
    }
    assert.same({ { name = "Guild", count = 7 } }, C.GuildBanks(all, guilds, 4, ME))
    assert.same({}, C.GuildBanks(all, guilds, 5, ME))
    C.DropGuilds(all, guilds)
    assert.is_nil(guilds.old)
    assert.is_not_nil(guilds.g)
  end)

  it("leaves out the characters of another ruleset, not those of an unknown one", function()
    local all = {
      [ME] = { name = "A", ruleset = "PvP" }, [ALT] = { name = "B", ruleset = "PvE" }, [OTHER] = { name = "C" },
    }
    assert.same({ "A", "C" }, names(C.List(all, ME)))
    assert.same({ "A", "B", "C" }, names(C.List(all, OTHER)))
  end)
end)

describe("what the characters own, in game", function()
  local ns, db, player, bags

  local function login()
    ns = H.load({ db = db, player = player, bags = bags, items = {
      [4] = { classID = 7, quality = 1, name = "Herb" }, [8] = { classID = 13, quality = 1, name = "Key" },
    } })
    H.fire("ADDON_LOADED", "GFS_Bags")
    H.fire("PLAYER_LOGIN")
    H.runTimers()
    db = GFS_BagsDB
  end

  before_each(function()
    db = nil
    player = {
      guid = ME, name = "Garzak", surname = "Barbecuivre", class = "MAGE", race = "Dwarf",
      rules = { PvPRuleset = true }, worn = { [0] = 90, [16] = 50, [31] = 60 },
    }
    bags = {
      [-1] = { size = 4, items = { [1] = H.info(8) } },
      [0] = { size = 4, items = { [1] = H.info(4, { stackCount = 5 }), [2] = H.info(4, { stackCount = 3 }) } },
      [1] = { size = 2, items = {} },
      [-2] = { size = 8, items = { [2] = H.info(61) } },
      [6] = { size = 48, items = { [40] = H.info(4, { stackCount = 20 }) } },
      [7] = { size = 6, items = { [1] = H.info(4) } },
    }
  end)

  it("saves the identity, bags, keyring, equipment and money at login, not the bank", function()
    login()
    local char = db.characters[ME]
    assert.equal("Garzak Barbecuivre", char.name)
    assert.equal("PvP", char.ruleset)
    assert.same({ [4] = 8, [8] = 1 }, char.bags)
    assert.same({ [50] = 1, [60] = 1 }, char.equipped) -- no ammunition
    assert.equal(123456, char.money)
    assert.is_nil(char.bank)
  end)

  it("reads the bank only while it is open, and keeps it afterwards", function()
    login()
    H.fire("BANKFRAME_OPENED")
    assert.same({ [4] = 21, [61] = 1 }, db.characters[ME].bank)
    H.fire("BANKFRAME_CLOSED")
    bags[6], bags[7], bags[-2] = nil, nil, nil
    H.fire("PLAYERBANKSLOTS_CHANGED")
    H.fire("BAG_UPDATE_DELAYED")
    assert.same({ [4] = 21, [61] = 1 }, db.characters[ME].bank)
  end)

  it("follows the changes", function()
    login()
    bags[0].items[2] = nil
    H.fire("BAG_UPDATE_DELAYED")
    assert.equal(5, db.characters[ME].bags[4])
    player.worn[16] = 51
    H.fire("PLAYER_EQUIPMENT_CHANGED", 16, false)
    assert.is_nil(db.characters[ME].equipped[50])
    _G.GetMoney = function() return 7 end
    H.fire("PLAYER_MONEY")
    assert.equal(7, db.characters[ME].money)
  end)

  describe("when the game still gives an item just sent by mail", function()
    -- the events come while the bags still hold it, then it is gone without another event
    local function send(event)
      login()
      H.fire(event, 0)
      bags[0].items[2] = nil
    end

    for _, event in ipairs({ "BAG_UPDATE", "BAG_UPDATE_DELAYED", "MAIL_SEND_SUCCESS" }) do
      it("reads the bags again after " .. event, function()
        send(event)
        H.runTimers()
        assert.equal(5, db.characters[ME].bags[4])
      end)
    end

    it("reads them at logout when that read is still waiting", function()
      send("MAIL_SEND_SUCCESS")
      H.fire("PLAYER_LOGOUT")
      assert.equal(5, db.characters[ME].bags[4])
    end)

    it("does not read them at logout otherwise", function()
      login()
      H.fire("BAG_UPDATE", 0)
      H.runTimers()
      bags[0].items = {}
      H.fire("PLAYER_LOGOUT")
      assert.equal(8, db.characters[ME].bags[4])
    end)

    it("no longer counts it on the sender, seen from the character that received it", function()
      send("BAG_UPDATE_DELAYED")
      H.runTimers()
      player = { guid = ALT, name = "Bardin", surname = "Grisebarbe", class = "WARRIOR", race = "Human",
        rules = { PvPRuleset = true } }
      bags = { [0] = { size = 4, items = { [1] = H.info(4, { stackCount = 3 }) } } }
      login()
      local owners, total = ns.Characters.Owners(db.characters, 4, ALT)
      assert.equal(8, total)
      assert.equal(3, owners[1].count)
      assert.equal(5, owners[2].count)
    end)
  end)

  it("keeps the saved bags when the game has not loaded them yet", function()
    login()
    bags = {}
    login()
    assert.equal(8, db.characters[ME].bags[4])
  end)

  it("never uses a secret value", function()
    player.secret = ME
    login()
    assert.same({}, db.characters)
  end)

  -- logs in a second character, which then sees both
  local function twoCharacters()
    login()
    player = { guid = ALT, name = "Bardin", surname = "Grisebarbe", class = "PALADIN", race = "Human", sex = 3,
      rules = { PvPRuleset = true } }
    login()
    H.fire("BANKFRAME_OPENED")
  end

  it("adds one line per character and the total to an item's tooltip", function()
    twoCharacters()
    H.itemTooltip(GameTooltip, { id = 4 })
    local lines = GameTooltip.lines
    assert.equal(4, #lines) -- blank, two characters, total
    assert.equal("|A:raceicon-human-female:16:16|a |TInterface\\RaidFrame\\ReadyCheck-Ready:12:12|t "
      .. "|cfff48cbaBardin Grisebarbe|r", lines[2][1])
    assert.truthy(lines[2][2]:find("^29 %(.- 8  .- 21%)$"))
    assert.equal("|A:raceicon-dwarf-male:16:16|a |cff3fc7ebGarzak Barbecuivre|r", lines[3][1])
    assert.truthy(lines[3][2]:find("INV_Misc_Bag_08.-|t 8$"))
    assert.same({ "Total", "37" }, lines[4])
  end)

  local SHOW, HIDE = "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "PLAYER_INTERACTION_MANAGER_FRAME_HIDE"

  describe("the guild bank", function()
    local function open()
      H.fire(SHOW, Enum.PlayerInteractionType.GuildBanker)
      H.fire("GUILDBANKBAGSLOTS_CHANGED")
      H.runTimers()
    end

    before_each(function()
      player.guild = "Les Testeurs"
      player.guildTabs = {
        { items = { [1] = { 4, 20 }, [98] = { 4, 5 } } }, { items = { [3] = { 5, 1 } } }, { hidden = true, items = {} },
      }
      login()
      open()
    end)

    local function tabs() return db.guilds["PvP:Les Testeurs"].tabs end

    it("reads the tabs the character may see", function()
      assert.same({ 1, 2 }, H.askedTabs)
      assert.same({ [1] = { [4] = 25 }, [2] = { [5] = 1 } }, tabs())
    end)

    it("believes a tab empty only when it is shown or had items since the opening", function()
      player.guildTabs[2].items = {}
      H.fire("GUILDBANKBAGSLOTS_CHANGED")
      H.runTimers()
      assert.same({}, tabs()[2]) -- it had items a moment ago
      player.guildTabs[2].items = { [1] = { 5, 3 } }
      open()
      H.fire(HIDE, Enum.PlayerInteractionType.GuildBanker)
      player.guildTabs[2].items = {} -- another visit: not loaded yet
      open()
      assert.same({ [5] = 3 }, tabs()[2])
      player.guildTab = 2
      H.fire("GUILDBANKBAGSLOTS_CHANGED")
      H.runTimers()
      assert.same({}, tabs()[2])
    end)

    it("has its own line, below the total and not in it", function()
      H.itemTooltip(GameTooltip, { id = 4 })
      local lines = GameTooltip.lines
      assert.equal(3, #lines) -- blank, Garzak, guild: no total for one character
      assert.equal("Guild bank: Les Testeurs", lines[3][1])
      assert.truthy(lines[2][2]:find(" 8$"))
      assert.truthy(lines[3][2]:find(" 25$"))
      GameTooltip:SetOwner()
      H.itemTooltip(GameTooltip, { id = 5 }) -- only in the guild bank
      assert.equal(2, #GameTooltip.lines)
    end)

    it("is the last list of the search", function()
      ToggleAllBags(); H.runTimers()
      ns.UI.searchBox:SetText("herb")
      ns.UI:Relayout()
      local cats = ns.UI:ShownCategories()
      local last = cats[#cats]
      assert.equal("Guild bank (1)", ns.Categories.Title(last))
      for _, f in ipairs(H.frames) do
        if f.owner and f.itemID and f:IsShown() then
          assert.truthy(f.owner:GetText():find("Les Testeurs|r  .* 25$"))
        end
      end
    end)

    it("is not shown any more once the character left the guild", function()
      player.guild = nil
      H.fire("PLAYER_GUILD_UPDATE", "player")
      H.itemTooltip(GameTooltip, { id = 5 })
      assert.same({}, GameTooltip.lines)
    end)
  end)

  it("updates the +/- button's tooltip on a click", function()
    login()
    ToggleAllBags(); H.runTimers()
    local fold = ns.UI.frame.fold
    fold._mouseOver = true
    fold:GetScript("OnEnter")(fold)
    assert.same({ { "Collapse all" } }, GameTooltip.lines)
    fold:GetScript("OnClick")(fold)
    assert.same({ { "Expand all" } }, GameTooltip.lines)
  end)

  describe("the search", function()
    local function search(text)
      ns.UI.searchBox:SetText(text)
      ns.UI:Relayout()
    end

    local function category(key)
      for _, cat in ipairs(ns.UI:ShownCategories()) do if cat.key == key then return cat end end
    end

    local function shownRows()
      local rows = {}
      for _, f in ipairs(H.frames) do
        if f.owner and f.itemID and f:IsShown() then
          rows[#rows + 1] = f
        end
      end
      return rows
    end

    it("lists the bank then the other characters below the bags' results", function()
      twoCharacters()
      ToggleAllBags(); H.runTimers()
      search("herb")
      assert.equal(2, #category("search").slots)
      assert.equal("Bank (1)", ns.Categories.Title(category("searchBank")))
      assert.equal(21, category("searchBank").rows[1].entry.count)
      assert.equal("Other characters (1)", ns.Categories.Title(category("searchOthers")))
      local rows = shownRows()
      assert.equal(2, #rows)
      local mine, theirs
      for _, row in ipairs(rows) do
        if row.owner:GetText():find("Garzak", 1, true) then theirs = row else mine = row end
      end
      assert.equal("|cffffffffHerb|r", mine.name:GetText())
      assert.truthy(mine.owner:GetText():find(" 21$"))
      assert.truthy(theirs.owner:GetText():find("Garzak Barbecuivre|r  .* 8$"))
    end)

    it("shows a row's tooltip on a click only, and hides it on another click or on leaving", function()
      twoCharacters()
      ToggleAllBags(); H.runTimers()
      search("herb")
      local row = shownRows()[1]
      assert.is_nil(row:GetScript("OnEnter"))
      row:GetScript("OnClick")(row)
      assert.equal(4, GameTooltip.itemID)
      assert.is_true(GameTooltip.shown)
      row:GetScript("OnClick")(row)
      assert.is_false(GameTooltip.shown)
      row:GetScript("OnClick")(row)
      row:GetScript("OnLeave")(row)
      assert.is_false(GameTooltip.shown)
      row:GetScript("OnClick")(row)
      assert.is_true(GameTooltip.shown)
    end)

    it("drops a held item on a click on a row", function()
      twoCharacters()
      ToggleAllBags(); H.runTimers()
      search("herb")
      local row = shownRows()[1]
      H.cursor = 4
      row:GetScript("OnClick")(row)
      assert.is_nil(H.cursor)
      assert.is_nil(GameTooltip.itemID)
    end)

    local function click(title)
      for _, f in ipairs(H.frames) do
        if f.toggle and f:IsShown() and f.text:GetText() == title then return f:GetScript("OnClick")(f) end
      end
      error("no title " .. title)
    end

    it("collapses a list by its title, until the field is cleared", function()
      twoCharacters()
      ToggleAllBags(); H.runTimers()
      search("herb")
      click("Bank (1)")
      assert.equal(1, #shownRows()) -- the other characters' only
      search("her")
      assert.equal(1, #shownRows())
      click("Bank (1)")
      assert.equal(2, #shownRows())
      click("Bank (1)")
      search("")
      search("herb")
      assert.equal(2, #shownRows())
      assert.same({}, GFS_BagsCharDB.collapsed) -- the categories' own state is untouched
    end)

    it("collapses and expands everything with the +/- button", function()
      twoCharacters()
      ToggleAllBags(); H.runTimers()
      search("herb")
      ns.UI:ToggleAll()
      assert.same({}, shownRows())
      assert.is_false(ns.UI:AnyExpanded())
      ns.UI:ToggleAll()
      assert.equal(2, #shownRows())
      assert.same({}, GFS_BagsCharDB.collapsed)
    end)

    it("looks through what the characters own once for each layout, or click on +/-", function()
      twoCharacters()
      ToggleAllBags(); H.runTimers()
      search("herb")
      local elsewhere, asked = ns.Search.Elsewhere, 0
      ns.Search.Elsewhere = function(...)
        asked = asked + 1
        return elsewhere(...)
      end
      ns.UI:Relayout()
      assert.equal(1, asked)
      ns.UI:ToggleAll() -- what is open, then the new layout
      assert.equal(3, asked)
    end)

    it("shows no list without a match, nor once the field is cleared", function()
      twoCharacters()
      ToggleAllBags(); H.runTimers()
      search("nothing like it")
      assert.is_not_nil(category("search"))
      assert.is_nil(category("searchBank"))
      assert.is_nil(category("searchOthers"))
      search("herb")
      search("")
      assert.same({}, shownRows())
    end)

    it("searches again when the game has loaded the missing names", function()
      twoCharacters()
      ToggleAllBags(); H.runTimers()
      local getItemInfo = C_Item.GetItemInfo
      _G.C_Item.GetItemInfo = function() end
      search("herb")
      assert.same({}, shownRows())
      _G.C_Item.GetItemInfo = getItemInfo
      H.fire("GET_ITEM_INFO_RECEIVED", 4, false) -- failed: nothing to look at again
      H.runTimers()
      assert.same({}, shownRows())
      H.fire("GET_ITEM_INFO_RECEIVED", 4, true)
      H.runTimers()
      assert.equal(2, #shownRows())
    end)
  end)

  it("adds nothing to other tooltips, to unknown items or when turned off", function()
    twoCharacters()
    local shopping = H.newTooltip()
    H.itemTooltip(shopping, { id = 4 })
    H.itemTooltip(GameTooltip, { id = 999 })
    H.itemTooltip(GameTooltip, {})
    ns.db.settings.tooltips = false
    H.itemTooltip(GameTooltip, { id = 4 })
    assert.same({}, shopping.lines)
    assert.same({}, GameTooltip.lines)
  end)

  it("shows everyone's gold over the money, hidden in lock mode", function()
    twoCharacters()
    local gold = ns.UI.frame.gold
    gold:GetScript("OnEnter")(gold)
    local lines = GameTooltip.lines
    assert.equal(4, #lines) -- title, two characters, total
    assert.equal(ns.Money.Format(246912), lines[4][2])
    ns.UI.lockMode = true
    ns.UI:UpdateFooter()
    assert.is_false(gold:IsShown())
  end)

  it("opens its settings from the game's add-on menu by the minimap, but not in combat", function()
    twoCharacters()
    local toc = assert(io.open("GFS_Bags/GFS_Bags.toc")):read("*a")
    local click = _G[toc:match("## AddonCompartmentFunc: (%S+)")]
    H.combat = true
    click()
    assert.is_nil(H.settings.opened)
    assert.matches(ns.L["OPT_COMBAT"], H.printed[#H.printed], 1, true)
    H.combat = false
    click()
    assert.equal("GFS Bags", H.settings.opened)
  end)

  it("has a settings page: tooltips on or off, forget a character but not the current one", function()
    twoCharacters()
    SlashCmdList.GFSBAGS("options")
    assert.equal("GFS Bags", H.settings.opened)
    local panel = ns.Options.panel
    assert.is_true(panel.tooltips:GetChecked())
    panel.tooltips:SetChecked(false)
    panel.tooltips:GetScript("OnClick")(panel.tooltips)
    assert.is_false(ns.db.settings.tooltips)

    assert.is_false(panel.rows[1].forget:IsShown()) -- Bardin, logged in
    assert.is_true(panel.rows[2].forget:IsShown())
    panel.rows[2].forget:GetScript("OnClick")()
    assert.is_nil(db.characters[ME])
    assert.is_not_nil(db.characters[ALT])
    assert.is_false(panel.rows[2]:IsShown())
  end)
end)
