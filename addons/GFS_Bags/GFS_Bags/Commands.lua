-- /gfsbags, its diagnostics for checking in game, and the add-on menu entry.
local ADDON, ns = ...
local L = ns.L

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

-- A click on the addon's entry in the game's add-on menu by the minimap (## AddonCompartmentFunc
-- in the .toc, which can only name a global).
function GFS_Bags_OnAddonCompartmentClick()
  ns.Options.Open()
end

-- Each command is a function(arg): what follows it, in lower case.
local commands = {}

commands[""] = function() ns.Toggle() end
function commands.sort() ns.SortBags() end
function commands.options() ns.Options.Open() end
commands.dump, commands.status = Dump, Status

function commands.size(arg)
  local n = tonumber(arg)
  if not n or n < ns.MIN_SLOT or n > ns.MAX_SLOT then
    ns.Print(L["Slot size must be between %d and %d."]:format(ns.MIN_SLOT, ns.MAX_SLOT))
    return
  end
  ns.db.settings.slotSize = math.floor(n)
  ns.Print(L["Slot size set to %d."]:format(ns.db.settings.slotSize))
  ns.UI:Relayout()
end

function commands.reset()
  local s = ns.db.settings
  s.point, s.width, s.height = false, ns.DEFAULTS.width, ns.DEFAULTS.height
  ns.UI:RestoreGeometry()
  ns.Print(L["Window position and size reset."])
end

function commands.debug()
  ns.db.settings.debug = not ns.db.settings.debug
  ns.Print(L["Debug %s."]:format(ns.db.settings.debug and L["on"] or L["off"]))
end

SLASH_GFSBAGS1 = "/gfsbags"
SlashCmdList.GFSBAGS = function(msg)
  local cmd, arg = (msg or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
  local run = commands[cmd]
  if run then run(arg) else ns.Print(L["HELP"]) end
end
