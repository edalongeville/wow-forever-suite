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
    local owners, total = C.Owners(all, 4, ME, 0)
    assert.same({ "Bardin", "garzak" }, names(owners))
    assert.equal(13, total)
    assert.is_false(owners[1].current)
    assert.is_true(owners[2].current)
    assert.equal(12, owners[2].count)
    assert.same({ { place = "bags", count = 8 }, { place = "bank", count = 4 } }, owners[2].places)
  end)

  it("counts the letters and auctions that have not ended, and forgets the others", function()
    local all = { [ME] = { name = "A", mail = { { expires = 10, items = { [4] = 2 } }, { expires = 20, items = { [4] = 3 } } },
      auctions = { { expires = 10, items = { [4] = 5 } } } } }
    assert.equal(10, select(2, C.Owners(all, 4, ME, 9)))
    assert.equal(3, select(2, C.Owners(all, 4, ME, 10)))
    C.DropExpired(all, 10)
    assert.same({ { expires = 20, items = { [4] = 3 } } }, all[ME].mail)
    assert.same({}, all[ME].auctions)
  end)

  it("finds the character a letter is for by its full name only", function()
    local all = {
      [ME] = { name = "Garzak Barbecuivre", ruleset = "PvP" }, [ALT] = { name = "Bardin Grisebarbe", ruleset = "PvP" },
      [OTHER] = { name = "Brom Boutefeu", ruleset = "PvE" },
    }
    assert.equal(ALT, C.Find(all, " bardin grisebarbe", ME))
    assert.equal(ALT, C.Find(all, "Bardin-Grisebarbe", ME))
    assert.is_nil(C.Find(all, "Bardin", ME))
    assert.is_nil(C.Find(all, "Garzak Barbecuivre", ME))
    assert.is_nil(C.Find(all, "Brom Boutefeu", ME))
    assert.is_nil(C.Find(all, nil, ME))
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
    ns = H.load({ db = db, player = player, bags = bags, items = { [4] = { classID = 7, quality = 1, name = "Herb" } } })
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

  it("reads the open mailbox, without the letters to pay nor the currencies", function()
    login()
    player.inbox = {
      { daysLeft = 2, items = { { 4, 6 }, { 5 }, { 7, 10, true } } },
      { cod = 100, items = { { 4, 50 } } },
      { items = {} },
    }
    H.fire("MAIL_INBOX_UPDATE")
    assert.is_nil(db.characters[ME].mail) -- not open
    H.fire(SHOW, Enum.PlayerInteractionType.MailInfo)
    H.fire("MAIL_INBOX_UPDATE")
    assert.same({ { expires = H.clock + 2 * 86400, items = { [4] = 6, [5] = 1 } } }, db.characters[ME].mail)
    player.inbox = {}
    H.fire(HIDE, Enum.PlayerInteractionType.MailInfo)
    H.fire("MAIL_INBOX_UPDATE")
    assert.equal(1, #db.characters[ME].mail)
  end)

  it("puts a letter in the other character's mail once the game confirms it", function()
    twoCharacters()
    player.letter = { { 4, 2 }, { 4, 1 }, { 5, 1 } }
    SendMail("Garzak Barbecuivre", "", "")
    assert.is_nil(db.characters[ME].mail)
    H.fire("MAIL_FAILED")
    H.fire("MAIL_SEND_SUCCESS")
    assert.is_nil(db.characters[ME].mail)
    SendMail("Garzak Barbecuivre", "", "")
    H.fire("MAIL_SEND_SUCCESS")
    H.fire("MAIL_SEND_SUCCESS")
    assert.same({ { expires = H.clock + 30 * 86400, items = { [4] = 3, [5] = 1 } } }, db.characters[ME].mail)
    SendMail("Someone Else", "", "")
    H.fire("MAIL_SEND_SUCCESS")
    player.letterCOD = 5
    SendMail("Garzak Barbecuivre", "", "")
    H.fire("MAIL_SEND_SUCCESS")
    assert.equal(1, #db.characters[ME].mail)
  end)

  it("saves the auctions that are not sold", function()
    login()
    player.auctions = {
      { itemKey = { itemID = 4 }, status = 0, quantity = 20, timeLeftSeconds = 60 },
      { itemKey = { itemID = 5 }, status = 1, quantity = 1, timeLeftSeconds = 60 },
      { itemKey = { itemID = 8 }, status = 0, quantity = 1 },
    }
    H.fire(SHOW, Enum.PlayerInteractionType.Auctioneer)
    H.fire("OWNED_AUCTIONS_UPDATED")
    assert.same({
      { expires = H.clock + 60, items = { [4] = 20 } }, { expires = H.clock + 48 * 3600, items = { [8] = 1 } },
    }, db.characters[ME].auctions)
  end)

  it("asks for the auctions once at the opening and once after a series, when the game is ready", function()
    login()
    H.fire(SHOW, Enum.PlayerInteractionType.Auctioneer)
    H.fire("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
    assert.equal(0, H.queries)
    H.runTimers()
    assert.equal(1, H.queries)
    for id = 1, 3 do H.fire("AUCTION_HOUSE_AUCTION_CREATED", id) end
    H.busy = true
    H.runTimers()
    assert.equal(1, H.queries)
    H.busy = false
    H.fire("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
    H.fire("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
    assert.equal(2, H.queries)
    H.fire("AUCTION_CANCELED", 1)
    H.fire(HIDE, Enum.PlayerInteractionType.Auctioneer)
    H.runTimers()
    assert.equal(2, H.queries)
  end)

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

    it("is not shown any more once the character left the guild", function()
      player.guild = nil
      H.fire("PLAYER_GUILD_UPDATE", "player")
      H.itemTooltip(GameTooltip, { id = 5 })
      assert.same({}, GameTooltip.lines)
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
