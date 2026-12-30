-- Saved settings, events, and the sort button's action.
local ADDON, ns = ...
local L = ns.L

local DEFAULTS = {
  slotSize = 37,   -- preferred slot size (the real size is stretched to fill the width)
  width = 400,
  height = 480,
  point = false,   -- { point, relativePoint, x, y } once the window was moved
  tooltips = true, -- what the characters own, in item tooltips
  hideBar = true,  -- the game's bar of bags, replaced by the equipped bags tab
  debug = false,
}
ns.DEFAULTS = DEFAULTS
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
  ns.Equipped.WatchBar()
  ns.HookPickup()
  ns.HookMerchant()
  ns.Scan.All()
  ns.Owners.HookTooltips()
  ns.Options.Build()
end

local function BagsChanged()
  ns.UI.PreloadButtons() -- a bag changed size: its new slots get their buttons before any fight
  ns.UI:RequestUpdate(true)
  if MerchantFrame and MerchantFrame.IsShown and MerchantFrame:IsShown() then ns.UpdateJunkGuard() end
end
local function Visuals() ns.UI:RequestUpdate(false) end
function handlers.BAG_UPDATE()
  ns.Scan.Later() -- first: nothing that fails in the window may leave the saved items out of date
  BagsChanged()
end
function handlers.BAG_UPDATE_DELAYED() -- once after a series of BAG_UPDATE
  ns.Scan.Bags()
  ns.Scan.Bank()
  ns.Scan.Later()
  BagsChanged()
end
handlers.MAIL_SEND_SUCCESS = ns.Scan.Later
handlers.PLAYER_LOGOUT = ns.Scan.Logout
handlers.PLAYER_EQUIPMENT_CHANGED = ns.Scan.Equipment
function handlers.BAG_CONTAINER_UPDATE() -- a bag was put on or taken off
  ns.Scan.Equipment()
  BagsChanged()
end
handlers.PLAYERBANKSLOTS_CHANGED = ns.Scan.Bank
function handlers.BANKFRAME_OPENED() ns.Scan.BankOpened(true) end
function handlers.BANKFRAME_CLOSED() ns.Scan.BankOpened(false) end

-- The game opens the guild bank's window with this event.
local function GuildBankChanged(open)
  return function(kind)
    local types = Enum and Enum.PlayerInteractionType
    if types and kind == types.GuildBanker then ns.GuildBank.Opened(open) end
  end
end
handlers.PLAYER_INTERACTION_MANAGER_FRAME_SHOW = GuildBankChanged(true)
handlers.PLAYER_INTERACTION_MANAGER_FRAME_HIDE = GuildBankChanged(false)
handlers.GUILDBANKBAGSLOTS_CHANGED = ns.GuildBank.Changed
handlers.PLAYER_GUILD_UPDATE = ns.GuildBank.Guild

handlers.PLAYER_REGEN_ENABLED = function() ns.UI.PreloadButtons() end
handlers.QUEST_ACCEPTED = BagsChanged
handlers.QUEST_REMOVED = BagsChanged
handlers.ITEM_LOCK_CHANGED = Visuals
handlers.BAG_UPDATE_COOLDOWN = Visuals
function handlers.INVENTORY_SEARCH_UPDATE() ns.UI:SearchUpdated() end

function handlers.GET_ITEM_INFO_RECEIVED(_, success)
  if success ~= false then ns.UI:ItemNamesArrived() end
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
