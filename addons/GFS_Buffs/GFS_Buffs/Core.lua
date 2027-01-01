-- Events, saved settings and /gfsbuffs.
local ADDON, ns = ...
local L = ns.L

local INTERVAL = 0.5 -- seconds between two looks: the game has no event for a range
local AFTER_LOADING, AFTER_RIDE, AFTER_FIGHT = 5, 4, 2 -- seconds before auras and the pet are back

local function initDB()
  -- the account's: what to suggest, whether the button stays with nothing to suggest (empty), and
  -- where it is (at)
  local account = GFS_BuffsDB or {}
  for _, key in ipairs({ "own", "group", "gifts", "passers", "pet", "items", "raise", "together", "empty" }) do
    if account[key] == nil then account[key] = true end
  end
  account.cities = account.cities == true
  account.shown = nil -- until 1.3.0 the button could be hidden for good
  GFS_BuffsDB, ns.account = account, account
  -- the character's: own and others, the choices of the options page; last, the spell last used of each
  -- family; blessed, the last blessing given to each player; pet, what became of it;
  -- items, by effect: { spells =, off = }, what gave it and whether the player wants it no more
  local char = GFS_BuffsCharDB or {}
  for _, key in ipairs({ "own", "others", "last", "blessed", "pet", "items" }) do char[key] = char[key] or {} end
  GFS_BuffsCharDB, ns.char = char, char
end

local events = {}
local ready = false

function events.ADDON_LOADED(name)
  if name ~= ADDON then return end
  initDB()
  ns.Options.Build()
end

function events.PLAYER_LOGIN()
  ready = true
  ns.Book.Refresh()
  ns.BarButton.Build()
  if not InCombatLockdown() then ns.Prompt.Build() end
  ns.Every(CreateFrame("Frame"), INTERVAL, function()
    ns.Items.Look()
    ns.Prompt.Update()
  end)
end

function events.PLAYER_ENTERING_WORLD()
  ns.Auras.Changed()
  ns.Quiet.Settle(AFTER_LOADING)
end

function events.SPELLS_CHANGED()
  if ready then ns.Book.Refresh() end
end

function events.UNIT_AURA(unit, update)
  if not ns.Plain(unit) then return end
  ns.Auras.Changed(unit)
  if ready and unit == "player" then ns.Strangers.Received(update) end
end

function events.UNIT_PET()
  ns.Auras.Changed("pet")
  ns.Pet.LookAgain()
end
function events.UNIT_LEVEL(unit)
  if unit == "pet" then ns.Pet.LookAgain() end
end
function events.BAG_UPDATE_DELAYED()
  ns.Pet.LookAgain()
  ns.Items.LookAgain()
end
function events.GROUP_ROSTER_UPDATE() ns.Auras.Changed() end
function events.PLAYER_MOUNT_DISPLAY_CHANGED() ns.Quiet.Settle(AFTER_RIDE) end

function events.PLAYER_REGEN_DISABLED() ns.Prompt.Clear() end
function events.PLAYER_REGEN_ENABLED()
  ns.Auras.Changed()
  ns.Quiet.Settle(AFTER_FIGHT)
  if ready and not ns.Prompt.Built() then ns.Prompt.Build() end -- logged in during a fight
end

function events.UNIT_SPELLCAST_SUCCEEDED(unit, _, spell)
  spell = ns.Plain(spell)
  if unit ~= "player" or not spell or not ready then return end
  ns.Own.Cast(spell)
  ns.Pet.Cast(spell)
  ns.Items.Cast(spell)
end

function events.UI_ERROR_MESSAGE(_, message)
  if ready then ns.Pet.Error(message) end
end

local frame = CreateFrame("Frame")
frame:SetScript("OnEvent", function(_, event, ...) events[event](...) end)
for event in pairs(events) do
  if event == "UNIT_SPELLCAST_SUCCEEDED" then
    frame:RegisterUnitEvent(event, "player")
  else
    frame:RegisterEvent(event)
  end
end

-- A click on the addon's entry in the game's add-on menu by the minimap (## AddonCompartmentFunc
-- in the .toc, which can only name a global).
function GFS_Buffs_OnAddonCompartmentClick()
  ns.Options.Open()
end

SLASH_GFSBUFFS1 = "/gfsbuffs"
SlashCmdList.GFSBUFFS = function(msg)
  local cmd = (msg or ""):lower():match("^%s*(%S*)")
  if cmd == "" then
    ns.Options.Open()
  elseif cmd == "reset" then
    ns.Prompt.ResetPlace()
  elseif cmd == "status" then
    ns.Status()
  else
    ns.Print("\n" .. L.HELP)
  end
end

-- Why the button shows what it shows, to find out what is wrong in game.
function ns.Status()
  local list = ns.Offers.List()
  ns.Print(L.STATUS:format(ns.Options.Version(), tostring(ns.Quiet.Now()), tostring(ns.Quiet.Resting()),
    tostring(ns.Auras.Of("player") ~= nil), #list))
  if ns.Pet.IsHunter() then print(L.STATUS_PET:format(ns.Pet.Describe())) end
  for _, one in ipairs(ns.Items.Kept()) do
    print(L.STATUS_ITEM:format(ns.Items.Label(one[1], one[2]), ns.Items.Describe(one[1], one[2])))
  end
  for i, offer in ipairs(list) do
    print(("%d. %s (%s), %s, %s"):format(i, tostring(ns.Book.Name(offer.spell)), tostring(offer.spell),
      offer.unit or offer.name, offer.reason))
  end
  if #ns.Others.Slots() == 0 then return end
  for i, one in ipairs(ns.Strangers.LeftOut()) do
    if i > 12 then break end -- a city would fill the chat
    print("- " .. one[1] .. ": " .. L["WHY_" .. one[2]])
  end
end
