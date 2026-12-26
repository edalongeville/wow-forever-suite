-- Saved settings, events, the sort button's action, and the /gfsbags command.
local ADDON, ns = ...
local L = ns.L

local DEFAULTS = {
  slotSize = 37,   -- preferred slot size (the real size is stretched to fill the width)
  width = 400,
  height = 480,
  point = false,   -- { point, relativePoint, x, y } once the window was moved
  tooltips = true, -- what the characters own, in item tooltips
  debug = false,
}
ns.MIN_SLOT, ns.MAX_SLOT = 24, 64

-- Account-wide: window settings, what the characters own. Per character: collapsed categories, locked items, open tab.
local function InitDB()
  GFS_BagsDB = type(GFS_BagsDB) == "table" and GFS_BagsDB or {}
  local db = GFS_BagsDB
  db.settings = type(db.settings) == "table" and db.settings or {}
  for k, v in pairs(DEFAULTS) do
    if db.settings[k] == nil then db.settings[k] = v end
  end
  -- what each character owns, by GUID (Characters.lua)
  db.characters = type(db.characters) == "table" and db.characters or {}
  db.guilds = type(db.guilds) == "table" and db.guilds or {} -- GuildBank.lua
  ns.db = db
  GFS_BagsCharDB = type(GFS_BagsCharDB) == "table" and GFS_BagsCharDB or {}
  local char = GFS_BagsCharDB
  char.collapsed = type(char.collapsed) == "table" and char.collapsed or {}
  char.locked = type(char.locked) == "table" and char.locked or {}
  ns.char, ns.collapsed, ns.locked = char, char.collapsed, char.locked
end

------------------------------------------------------------------------------------------------
-- Sort button: the game's own bag cleanup (C_Container.SortBags, what the default bags' cleanup
-- button calls: merges stacks, fills special bags, tidies). Only on a click; no button when the
-- client has no such function.

function ns.CanSort()
  return C_Container ~= nil and type(C_Container.SortBags) == "function"
end

function ns.SortBags()
  if not ns.CanSort() then return end
  if ns.InCombat() then
    ns.ShowError(L["Not possible in combat."])
    return
  end
  ns.UI:StartSorting()
  ns.Try(C_Container.SortBags)
end

------------------------------------------------------------------------------------------------
-- Events

local Core = CreateFrame("Frame")
local handlers = {}

function handlers.ADDON_LOADED(name)
  if name ~= ADDON then return end
  Core:UnregisterEvent("ADDON_LOADED")
  InitDB()
  ns.UI:Create()
end

function handlers.PLAYER_LOGIN()
  ns.UI.PreloadButtons()
  ns.HookGameBags()
  ns.HookPickup()
  ns.HookMerchant()
  ns.Scan.All()
  ns.Mail.Hook()
  ns.Owners.HookTooltips()
  ns.Options.Build()
end

local function BagsChanged()
  ns.UI.PreloadButtons() -- a bag changed size: its new slots get their buttons before any fight
  ns.UI:RequestUpdate(true)
  if MerchantFrame and MerchantFrame.IsShown and MerchantFrame:IsShown() then ns.UpdateJunkGuard() end
end
local function Visuals() ns.UI:RequestUpdate(false) end
handlers.BAG_UPDATE = BagsChanged
function handlers.BAG_UPDATE_DELAYED() -- once after a series of BAG_UPDATE
  BagsChanged()
  ns.Scan.Bags()
  ns.Scan.Bank()
end
handlers.PLAYER_EQUIPMENT_CHANGED = ns.Scan.Equipment
handlers.BAG_CONTAINER_UPDATE = ns.Scan.Equipment -- a bag was put on or taken off
handlers.PLAYERBANKSLOTS_CHANGED = ns.Scan.Bank
function handlers.BANKFRAME_OPENED() ns.Scan.BankOpened(true) end
function handlers.BANKFRAME_CLOSED() ns.Scan.BankOpened(false) end

-- The windows that show what the character owns elsewhere: the events the game opens them with.
local WINDOWS = { MailInfo = ns.Mail, Auctioneer = ns.Auctions, GuildBanker = ns.GuildBank }
local function WindowChanged(open)
  return function(kind)
    for name, window in pairs(WINDOWS) do
      if Enum and Enum.PlayerInteractionType and Enum.PlayerInteractionType[name] == kind then window.Opened(open) end
    end
  end
end
handlers.PLAYER_INTERACTION_MANAGER_FRAME_SHOW = WindowChanged(true)
handlers.PLAYER_INTERACTION_MANAGER_FRAME_HIDE = WindowChanged(false)
handlers.MAIL_INBOX_UPDATE = ns.Mail.Read
handlers.MAIL_SEND_SUCCESS = ns.Mail.Sent
handlers.MAIL_FAILED = ns.Mail.Failed
handlers.OWNED_AUCTIONS_UPDATED = ns.Auctions.Read
handlers.AUCTION_HOUSE_AUCTION_CREATED = ns.Auctions.Changed
handlers.AUCTION_CANCELED = ns.Auctions.Changed
handlers.AUCTION_HOUSE_THROTTLED_SYSTEM_READY = ns.Auctions.Ready
handlers.GUILDBANKBAGSLOTS_CHANGED = ns.GuildBank.Changed
handlers.PLAYER_GUILD_UPDATE = ns.GuildBank.Guild

handlers.PLAYER_REGEN_ENABLED = function() ns.UI.PreloadButtons() end
handlers.QUEST_ACCEPTED = BagsChanged
handlers.QUEST_REMOVED = BagsChanged
handlers.ITEM_LOCK_CHANGED = Visuals
handlers.BAG_UPDATE_COOLDOWN = Visuals
function handlers.INVENTORY_SEARCH_UPDATE() ns.UI:SearchUpdated() end

function handlers.GET_ITEM_INFO_RECEIVED()
  if ns.UI.pendingInfo then BagsChanged() end
end

-- A vendor, trade, mail or auction window opened or closed: guard the locked items.
local function ProtectedChanged()
  ns.DropLockedCursor()
  ns.UpdateJunkGuard()
  ns.UI:RequestUpdate(false)
end
for _, e in ipairs({ "MERCHANT_SHOW", "MERCHANT_CLOSED", "TRADE_SHOW", "TRADE_CLOSED", "MAIL_SHOW", "MAIL_CLOSED",
  "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED" }) do
  handlers[e] = ProtectedChanged
end

-- An item leaving the cursor (a split stack or a moved item dropped in the bags) re-sorts the
-- window at once; holding one changes the money bar's message. CURSOR_CHANGED on retail-style
-- clients, CURSOR_UPDATE on older ones.
local heldItem = false
local function CursorChanged()
  local holding = ns.HoldingItem()
  if heldItem and not holding then ns.UI:ItemDropped() end
  if holding ~= heldItem then
    heldItem = holding
    ns.UI:UpdateFooter()
  end
end
handlers.CURSOR_CHANGED = CursorChanged
handlers.CURSOR_UPDATE = CursorChanged

function handlers.PLAYER_MONEY()
  ns.Scan.Money()
  ns.UI:UpdateFooter()
end

-- The game refuses a protected function called from addon code, or from code an addon tainted: it
-- shows its "blocked" popup and fires these events (addon name, function name). Our own is
-- reported in the chat with the function's name, which is what finding the cause starts from.
local function ActionBlocked(addon, func)
  if addon ~= ADDON then return end
  ns.Print(L["The game blocked the function %s."]:format(tostring(func)))
end
handlers.ADDON_ACTION_FORBIDDEN = ActionBlocked
handlers.ADDON_ACTION_BLOCKED = ActionBlocked

Core:SetScript("OnEvent", function(_, event, ...)
  local h = handlers[event]
  if h then h(...) end
end)
for event in pairs(handlers) do
  -- an event this client does not know must not stop the others
  pcall(Core.RegisterEvent, Core, event)
end

------------------------------------------------------------------------------------------------
-- Diagnostics, for checking in game.

-- /gfsbags status: the bag windows found, the bags, and the state of each feature.
local function Status()
  local version = ns.Try(C_AddOns and C_AddOns.GetAddOnMetadata or _G.GetAddOnMetadata, ADDON, "Version")
  ns.Print("version " .. tostring(version) .. ", window " .. (ns.UI.frame:IsShown() and "shown" or "hidden"))
  local frames = ns.GameBagsStatus()
  ns.Print(#frames .. " bag windows found")
  for _, line in ipairs(frames) do ns.Print(line) end
  local total, list = 0, {}
  for _, bag in ipairs(ns.BAGS) do
    local n = ns.NumSlots(bag)
    total = total + n
    list[#list + 1] = bag .. ":" .. n
  end
  ns.Print(total .. " slots in bags " .. table.concat(list, " "))
  ns.Print("sort: " .. (ns.CanSort() and "game's C_Container.SortBags" or "not available (no button)"))
  ns.Print("new-item glows shown: " .. ns.UI:GlowCount())
  ns.Print("sell-all-junk button " .. (ns.JunkButton() and "found" or "not found")
    .. ", cover " .. (ns.JunkGuardShown() and "shown" or "hidden")
    .. ", locked grey item: " .. tostring(ns.LockedJunk() or "none"))
end

-- /gfsbags dump: the default bag window's parts (keys, types, atlas or texture) and what ours used,
-- to match its look.
local function Dump()
  local src = _G.ContainerFrameCombinedBags or _G.ContainerFrame1
  if not src then ns.Print("no default bag window") return end
  ns.Print("default bag window: " .. tostring(src:GetName()))
  local lines = 0
  for key, v in pairs(src) do
    if type(v) == "table" and type(v.GetObjectType) == "function" and lines < 40 then
      local kind = ns.Try(v.GetObjectType, v) or "?"
      local extra = ""
      if kind == "Texture" then
        extra = " atlas=" .. tostring(ns.Try(v.GetAtlas, v)) .. " tex=" .. tostring(ns.Try(v.GetTexture, v))
      elseif v.layoutType then
        extra = " layout=" .. tostring(v.layoutType)
      end
      ns.Print("  " .. tostring(key) .. " " .. kind .. extra)
      lines = lines + 1
    end
  end
  for _, line in ipairs(ns.UI:LookReport()) do ns.Print(line) end
end

------------------------------------------------------------------------------------------------
-- /gfsbags

SLASH_GFSBAGS1 = "/gfsbags"
SlashCmdList.GFSBAGS = function(msg)
  local cmd, arg = (msg or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
  if cmd == "" then
    ns.Toggle()
  elseif cmd == "size" then
    local n = tonumber(arg)
    if not n or n < ns.MIN_SLOT or n > ns.MAX_SLOT then
      ns.Print(L["Slot size must be between %d and %d."]:format(ns.MIN_SLOT, ns.MAX_SLOT))
      return
    end
    ns.db.settings.slotSize = math.floor(n)
    ns.Print(L["Slot size set to %d."]:format(ns.db.settings.slotSize))
    ns.UI:Relayout()
  elseif cmd == "reset" then
    ns.db.settings.point = false
    ns.db.settings.width, ns.db.settings.height = DEFAULTS.width, DEFAULTS.height
    ns.UI:RestoreGeometry()
    ns.Print(L["Window position and size reset."])
  elseif cmd == "sort" then
    ns.SortBags()
  elseif cmd == "options" then
    ns.Options.Open()
  elseif cmd == "dump" then
    Dump()
  elseif cmd == "status" then
    Status()
  elseif cmd == "debug" then
    ns.db.settings.debug = not ns.db.settings.debug
    ns.Print(L["Debug %s."]:format(ns.db.settings.debug and L["on"] or L["off"]))
  else
    ns.Print(L["HELP"])
  end
end
