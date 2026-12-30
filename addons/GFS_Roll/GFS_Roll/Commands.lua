-- /gfsroll and the addon's entry in the game's add-on menu.
local _, ns = ...
local L, RC, Print = ns.L, ns.RC, ns.Print

-- Opened from the game's add-on menu (the numbered icon by the minimap): `## AddonCompartmentFunc`
-- in the .toc names this global. Left click: options; right click: history.
function GFS_Roll_OnAddonCompartmentClick(_, button)
  if button == "RightButton" then
    ns.ToggleHistory()
  else
    ns.OpenOptions()
  end
end

local function S() return GFS_RollDB.settings end

local function PrintSource() Print(L.SOURCE:format(S().source, RC:Source())) end

-- Each command is a function(arg, rawArg): what follows it, in lower case and as typed (item links
-- keep their case).
local commands = {}

commands[""] = function() ns.OpenOptions() end
commands.options, commands.config = commands[""], commands[""]
function commands.history() ns.ToggleHistory() end
function commands.feed()
  if not S().feed then ns.SetFeed(true) end
  ns.ToggleFeed()
end
commands.list = commands.feed
function commands.test(arg) ns.RunTest(tonumber(arg)) end
function commands.debug()
  ns.SetDebug(not S().debug)
  Print(L.DEBUG:format(S().debug and L.ON or L.OFF))
end
function commands.move() ns.ToggleMove() end
function commands.reset() ns.ResetRollPosition() end
function commands.attach()
  ns.SetAttach(not S().attach)
  Print(L.ATTACH:format(S().attach and L.ON or L.OFF))
end
function commands.clear()
  ns.ClearHistory()
  Print(L.CLEARED)
end
function commands.windows() ns.DescribeWindows(Print) end
function commands.advice(_, rawArg) ns.PrintAdvice(rawArg) end

function commands.source(arg)
  if arg == "auto" or arg == "api" or arg == "chat" then ns.SetSource(arg) end
  PrintSource()
end

function commands.positions()
  local function fmt(p)
    if not p then return L.POS_DEFAULT end
    return ("{ %q, %q, %d, %d }"):format(p[1], p[2], math.floor(p[3] + 0.5), math.floor(p[4] + 0.5))
  end
  Print(L.POSITIONS:format(fmt(S().rollPos), fmt(S().feedPos), fmt(S().alertPos)))
end
commands.pos = commands.positions

function commands.spec(arg)
  local n, class = tonumber(arg), ns.MyClass()
  local specs = ns.SPECS[class or ""] or {}
  if n and specs[n] then
    ns.SetSpec(n)
    Print(L.SPEC_SET:format(ns.SpecName(class, n)))
  else
    for i = 1, #specs do Print(("%d – %s"):format(i, ns.SpecName(class, i))) end
  end
end

function commands.status()
  local _, build, _, iface = GetBuildInfo()
  Print("build", build, "interface", iface)
  Print("C_LootHistory:", C_LootHistory and "yes" or "no",
    "| Enum.EncounterLootDropRollState:", (Enum and Enum.EncounterLootDropRollState) and "yes" or "no")
  PrintSource()
  Print("active rolls:", RC:ActiveCount(), "| history:", #GFS_RollDB.history,
    "| chat patterns:", RC:ChatPatternCount())
  if C_LootHistory and C_LootHistory.GetAllEncounterInfos then
    Print("loot history encounters:", #(C_LootHistory.GetAllEncounterInfos() or {}))
  end
end

SLASH_GFSROLL1 = "/gfsroll"
SlashCmdList.GFSROLL = function(msg)
  local cmd, rawArg = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
  local run = commands[cmd:lower()]
  if run then
    run(rawArg:lower(), rawArg)
  else
    for _, line in ipairs(L.HELP) do Print(line) end
  end
end
