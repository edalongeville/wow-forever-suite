-- Saved settings, events and /gfsbank.
local ADDON, ns = ...
local L, UI = ns.L, ns.UI

local DEFAULTS = {
  enabled = true,
  slotSize = 37, -- preferred slot size (the real size is stretched to fill the width)
}
ns.MIN_SLOT, ns.MAX_SLOT = 24, 64

-- Account-wide: the settings. Per character: the collapsed categories.
local function InitDB()
  GFS_BankDB = type(GFS_BankDB) == "table" and GFS_BankDB or {}
  for k, v in pairs(DEFAULTS) do
    if GFS_BankDB[k] == nil then GFS_BankDB[k] = v end
  end
  GFS_BankCharDB = type(GFS_BankCharDB) == "table" and GFS_BankCharDB or {}
  local char = GFS_BankCharDB
  char.collapsed = type(char.collapsed) == "table" and char.collapsed or {}
  ns.db, ns.collapsed = GFS_BankDB, char.collapsed
end

function ns.SetEnabled(on)
  ns.db.enabled = on
  if ns.GameBank.hooked then ns.GameBank.Sync() end
end

function ns.SetSlotSize(size)
  ns.db.slotSize = size
  if UI:IsShown() then UI:Relayout() end
end

local events = {}

function events.ADDON_LOADED(name)
  if name ~= ADDON then return end
  InitDB()
  ns.Options.Build()
end

events.PLAYER_LOGIN = ns.GameBank.Hook

local function ContentsChanged() UI:RequestUpdate(true) end
local function MarksChanged() UI:RequestUpdate(false) end
events.BAG_UPDATE = ContentsChanged
events.BAG_UPDATE_DELAYED = ContentsChanged -- once after a series of BAG_UPDATE
events.PLAYERBANKSLOTS_CHANGED = ContentsChanged
events.QUEST_ACCEPTED = ContentsChanged
events.QUEST_REMOVED = ContentsChanged
events.ITEM_LOCK_CHANGED = MarksChanged
events.BAG_UPDATE_COOLDOWN = MarksChanged

function events.INVENTORY_SEARCH_UPDATE() UI:SearchChanged() end

function events.GET_ITEM_INFO_RECEIVED()
  if UI.pendingInfo then ContentsChanged() end
end

-- the slots that had no button of ours during the fight get one
function events.PLAYER_REGEN_ENABLED()
  if ns.GameBank.hooked and not UI:IsShown() then ns.GameBank.Sync() end
end

-- An item leaving the cursor (moved, or a split stack) re-sorts the list at once.
local held = false
function events.CURSOR_CHANGED()
  local holding = ns.HoldingItem()
  if held and not holding then UI:ItemDropped() end
  if holding ~= held then MarksChanged() end
  held = holding
end

local frame = CreateFrame("Frame")
frame:SetScript("OnEvent", function(_, event, ...) events[event](...) end)
for event in pairs(events) do
  pcall(frame.RegisterEvent, frame, event) -- an event this client does not know must not stop the others
end

-- A click on the addon's entry in the game's add-on menu by the minimap (## AddonCompartmentFunc
-- in the .toc, which can only name a global).
function GFS_Bank_OnAddonCompartmentClick()
  ns.Options.Open()
end

SLASH_GFSBANK1 = "/gfsbank"
SlashCmdList.GFSBANK = function(msg)
  local cmd = (msg or ""):lower():match("^%s*(%S*)")
  if cmd == "" then ns.Options.Open() else ns.Print("\n" .. L.HELP) end
end
