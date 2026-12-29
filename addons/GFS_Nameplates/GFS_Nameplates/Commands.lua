-- /gfsnameplates: the settings by command, and the status it prints without one. Loaded last.

local _, ns = ...
local Core = ns.Core
local P = ns.Plate

local Color, EnemyMinions, Factor, Flag, FriendText = P.Color, P.EnemyMinions, P.Factor, P.Flag, P.FriendText
local GameBits, GuildText, hidden, marks, NpcPlates = P.GameBits, P.GuildText, P.hidden, P.marks, P.NpcPlates
local OnOff, OpenOptions, PartyQuestText, Pets = P.OnOff, P.OpenOptions, P.PartyQuestText, P.Pets
local Print, QuestText, ResetColor, SafeCall = P.Print, P.QuestText, P.ResetColor, P.SafeCall
local ServiceText, SetColor, SetFactor, SetFlag = P.ServiceText, P.SetColor, P.SetFactor, P.SetFlag
local SetNameFont, SlashDebug, SlashNames = P.SetNameFont, P.SlashDebug, P.SlashNames
local SoftInteract, Stacking, unitAPI = P.SoftInteract, P.Stacking, P.unitAPI
local db -- GFS_NameplatesDB once ADDON_LOADED ran
P.onReady[#P.onReady + 1] = function(saved)
  db = saved
end

local function SlashStatus()
  if not db then
    Print("not initialised yet")
    return
  end
  local field = "not checked yet (no group member's plate seen)"
  if P.LastNameField() == "" then
    field = "not found (chevron only)"
  elseif P.LastNameField() then
    field = "UnitFrame." .. P.LastNameField()
  end
  local n, friends, guildmates, classes, quests, services, partyQuests = 0, 0, 0, 0, 0, 0, 0
  for _, m in pairs(marks) do
    if m.kind == "member" then
      n = n + 1
    elseif m.kind == "quest" then
      quests = quests + 1
    elseif m.kind == "partyquest" then
      partyQuests = partyQuests + 1
    elseif m.kind == "npc" or m.kind == "npccompact" then
      services = services + 1
    elseif m.kind == "guild" or m.kind == "guildcompact" then
      guildmates = guildmates + 1
    elseif m.kind == "class" or m.kind == "classcompact" then
      classes = classes + 1
    else
      friends = friends + 1
    end
  end
  Print(string.format("%s, colour %s, name field: %s, %d plate(s) marked", OnOff(db.enabled),
    Core.FormatColor(Color("color")), field, n))
  Print(string.format("friends: colour %s, friendsize %s, chevron %s, Battle.net friends %s, %d plate(s) marked; %s",
    Core.FormatColor(Color("friendcolor")), tostring(Factor("friendsize")), OnOff(Flag("friendchevron")),
    OnOff(Flag("bnetfriends")), friends, FriendText("target", "target")))
  Print(string.format("guildmates: colour %s, guildsize %s, chevron %s, %d plate(s) marked; %s",
    Core.FormatColor(Color("guildcolor")), tostring(Factor("guildsize")), OnOff(Flag("guildchevron")),
    guildmates,
    GuildText("target", "target")))
  Print(string.format("group members: chevsize %s, textsize %s, barsize %s",
    tostring(Factor("chevsize")), tostring(Factor("textsize")), tostring(Factor("barsize"))))
  Print(string.format("friendlies: level %s; othersize %s, otherbarsize %s",
    OnOff(Flag("showlevel")), tostring(Factor("othersize")), tostring(Factor("otherbarsize"))))
  Print(string.format("hostiles (quest): colour %s, hostilechevsize %s, hostilesize %s, "
    .. "%d plate(s) marked; %s", Core.FormatColor(Color("hostilecolor")), tostring(Factor("hostilechevsize")),
    tostring(Factor("hostilesize")), quests, QuestText("target", "target")))
  Print(string.format("party quest hostiles: colour %s, partyquestchevsize %s, partyquestsize %s, "
    .. "%d plate(s) marked; %s", Core.FormatColor(Color("partyquestcolor")),
    tostring(Factor("partyquestchevsize")), tostring(Factor("partyquestsize")),
    partyQuests, PartyQuestText("target", "target")))
  Print(string.format("friendly NPCs: icons %s, compact %s, npcsize %s, npciconsize %s, "
    .. "npciconalpha %s, friendly NPC nameplates %s, interaction soft target %s, %d plate(s) marked; %s",
    OnOff(Flag("npcicons")),
    OnOff(Flag("npccompact")), tostring(Factor("npcsize")),
    tostring(Factor("npciconsize")), tostring(Factor("npciconalpha")),
    OnOff(NpcPlates.Get(), true),
    OnOff((SoftInteract.Get()), true), services,
    ServiceText("target", "target")))
  Print(string.format("enemies: enemysize %s, dungeonscale %s", tostring(Factor("enemysize")),
    tostring(Factor("dungeonscale"))))
  Print(string.format("enemy totems: icons %s, totemiconsize %s, enemy minion nameplates %s",
    OnOff(Flag("totemicons")), tostring(Factor("totemiconsize")),
    OnOff(EnemyMinions.Get(), true)))
  Print(string.format("nameplate stacking %s (the game's setting)", Stacking.State()))
  local best = unitAPI.GetBestMapForUnit
  local okMap, map = pcall(best, "player")
  Print(string.format("capitallight %s, capitalhidden %s, map %s, in a capital: %s",
    OnOff(Flag("capitallight")), OnOff(Flag("capitalhidden")),
    okMap and tostring(map) or "unknown", Core.InCapital(unitAPI) and "yes" or "no"))
  local states = {}
  for _, setting in ipairs(GameBits.list) do
    local on = GameBits.Get(setting.key)
    states[#states + 1] = setting.key .. " " .. OnOff(on, true)
  end
  Print(table.concat(states, ", ") .. " (the game's settings)")
  Print(string.format("name font: %s", tostring(db.font)))
  local c = 0
  for _ in pairs(hidden) do
    c = c + 1
  end
  Print(string.format("compact %s (friendly players: name only at full health), %d plate(s) compact",
    OnOff(db.compact), c))
  Print(string.format("class colour %s (other friendly players' names), %d plate(s) coloured",
    OnOff(Flag("classcolor")), classes))
  -- "{}" stands for the setting's range, read from Core (MinFactor and MaxFactor), so the help never
  -- drifts from what the commands accept.
  local help = ("/gfsnameplates on | off | color #RRGGBB | chevsize {} | textsize {} | barsize {}"
    .. " | memberchevron on|off | friendcolor #RRGGBB | friendchevron on|off | bnetfriends on|off"
    .. " | guildcolor #RRGGBB | guildchevron on|off"
    .. " | friendsize {} | guildsize {} | hostilecolor #RRGGBB"
    .. " | hostilechevsize {}"
    .. " | hostilesize {}"
    .. " | partyquestcolor #RRGGBB | partyquestchevsize {} | partyquestsize {}"
    .. " | memberoutlinesize|hostileoutlinesize|partyquestoutlinesize {}"
    .. " | friendbarsize {} | guildbarsize {} | othersize {} | otherbarsize {} | level on|off"
    .. " | compact on|off | classcolor on|off"
    .. " | font default|outline|chat|large|game13"
    .. " | npcplates on|off | softinteract on|off | stacking [enemy|friendly] on|off | capitallight on|off |"
    .. " capitalhidden on|off | capitalalpha {} | healthpercent on|off"
    .. " | pets [friendly|enemy] on|off"
    .. " | casttarget on|off | threatcolor on|off | npcicons on|off | npccompact on|off | npcsize {}"
    .. " | npciconsize {} | npciconalpha {} | enemysize {} | dungeonscale {}"
    .. " | focus on|off | focuscolor #RRGGBB | focuschevsize {} | focusoutlinesize {}"
    .. " | totemicons on|off | totemiconsize {} | enemyminions on|off"
    .. " | reset | options | debug [all]")
  help = help:gsub("(%a+) {}", function(kind)
    return kind .. " " .. tostring(Core.MinFactor(kind)) .. "-" .. tostring(Core.MaxFactor(kind))
  end)
  Print(help)
end

-- Each command is a function(arg, name): what was typed after it, and the command itself (one function
-- may serve several). Without an argument, a setting's command prints its value.
local commands = {}

-- GameToggle is the command of one of the game's on/off settings: get(), set(arg), refused(why), and
-- what the chat says it is.
local function GameToggle(name, get, set, refused, what)
  return function(arg)
    if arg == "" then
      Print(string.format("%s %s (%s)", name, OnOff(get(), true), what()))
      return
    end
    local ok, why = set(arg)
    if not ok then
      Print(string.format("%s %q: %s; nothing changed", name, arg, refused(why)))
      return
    end
    Print(name .. " " .. OnOff(get()))
  end
end

function commands.options()
  OpenOptions()
end

function commands.on(_, name)
  SetFlag("enabled", name)
  Print(OnOff(db.enabled))
end
commands.off = commands.on

function commands.color(arg)
  local r, g, b = Core.ParseColor(arg)
  if not r or not SetColor("color", r, g, b) then
    Print(string.format("invalid colour %q: use #RRGGBB, e.g. /gfsnameplates color #FF4FD8; nothing changed", arg or ""))
    return
  end
  Print("colour " .. Core.FormatColor(r, g, b))
end

function commands.reset()
  ResetColor()
  Print("colour reset to " .. Core.FormatColor(Color("color")))
end

function commands.font(arg)
  local keys = {}
  for _, f in ipairs(Core.FONTS) do
    keys[#keys + 1] = f.key
  end
  if arg == "" then
    Print(string.format("font %s (%s)", tostring(db.font), table.concat(keys, " | ")))
    return
  end
  local key = Core.ParseFont(arg)
  if not key or not SetNameFont(key) then
    Print(string.format("invalid font %q: use %s; nothing changed", arg, table.concat(keys, " | ")))
    return
  end
  Print("font " .. key)
end

local function FactorCommand(arg, key)
  local min, max = Core.MinFactor(key), Core.MaxFactor(key)
  if arg == "" then
    Print(string.format("%s %s (%s to %s, default %s)", key, tostring(Factor(key)), tostring(min), tostring(max),
      tostring(Core.DefaultFactor(key))))
    return
  end
  if not SetFactor(key, arg) then
    Print(string.format("invalid %s %q: use a number from %s to %s, e.g. /gfsnameplates %s %s; nothing changed", key,
      arg, tostring(min), tostring(max), key, max > 1 and "1.5" or "0.5"))
    return
  end
  Print(string.format("%s %s", key, tostring(Factor(key))))
end

local function ColorCommand(arg, key)
  local default = Core.FormatColor(unpack(Core.BY_KEY[key].default))
  if arg == "" then
    Print(string.format("%s %s (default %s)", key, Core.FormatColor(Color(key)), default))
    return
  end
  local r, g, b = Core.ParseColor(arg)
  if not r or not SetColor(key, r, g, b) then
    Print(string.format("invalid %s %q: use #RRGGBB, e.g. /gfsnameplates %s %s; nothing changed", key, arg, key, default))
    return
  end
  Print(key .. " " .. Core.FormatColor(r, g, b))
end

-- FlagCommand: name is what the player types for the setting key.
local function FlagCommand(arg, name, key)
  if arg == "" then
    Print(string.format("%s %s (on or off, default %s)", name, OnOff(Flag(key)), OnOff(Core.BY_KEY[key].default)))
    return
  end
  if not SetFlag(key, arg) then
    Print(string.format("invalid %s %q: use /gfsnameplates %s on or /gfsnameplates %s off; nothing changed", name, arg,
      name, name))
    return
  end
  Print(string.format("%s %s", name, OnOff(Flag(key))))
end

function commands.level(arg)
  FlagCommand(arg, "level", "showlevel")
end

-- The settings by their key: every one of Core.SETTINGS but those above.
local KIND_COMMANDS = { factor = FactorCommand, color = ColorCommand, flag = FlagCommand }
for _, setting in ipairs(Core.SETTINGS) do
  local run, key = KIND_COMMANDS[setting.kind], setting.key
  if run and not commands[key] and key ~= "enabled" then
    commands[key] = function(arg)
      run(arg, key, key)
    end
  end
end

commands.npcplates = GameToggle("npcplates", NpcPlates.Get, NpcPlates.Set, NpcPlates.Refused, function()
  return "the game's friendly NPC nameplates setting"
end)
commands.enemyminions = GameToggle("enemyminions", EnemyMinions.Get, EnemyMinions.Set, EnemyMinions.Refused, function()
  return "the game's setting, " .. EnemyMinions.cvar
end)
commands.softinteract = GameToggle("softinteract", function()
  return (SoftInteract.Get())
end, SoftInteract.Set, SoftInteract.Refused, function()
  local _, raw = SoftInteract.Get()
  return string.format("the game's interaction soft target, %s %s", SoftInteract.cvar, tostring(raw))
end)
for _, setting in ipairs(GameBits.list) do
  local key, cvar = setting.key, setting.cvar
  commands[key] = GameToggle(key, function()
    return GameBits.Get(key)
  end, function(value)
    return GameBits.Set(key, value)
  end, function(why)
    return GameBits.Refused(key, why)
  end, function()
    return "the game's setting, " .. cvar
  end)
end

-- KindAndValue splits "enemy on" into "enemy" and "on"; nil and arg without a known kind.
local function KindAndValue(arg)
  local kind, value = arg:match("^(%a+)%s+(%a+)$")
  if kind == "friendly" or kind == "enemy" then
    return kind, value
  end
  return nil, arg
end

function commands.pets(arg)
  if arg ~= "" then
    local kind, value = KindAndValue(arg)
    for _, k in ipairs(kind and { kind } or { "friendly", "enemy" }) do
      local ok, why = Pets.Set(value, k)
      if not ok then
        Print(string.format("pets %q: %s", arg, Pets.Refused(why, k)))
      end
    end
  end
  Print(string.format("pet nameplates: friendly %s, enemy %s", OnOff(Pets.Get("friendly"), true),
    OnOff(Pets.Get("enemy"), true)))
end

function commands.stacking(arg)
  if arg == "" then
    Print(string.format("stacking %s (the game's nameplate stacking setting, %s)", Stacking.State(), Stacking.cvar))
    return
  end
  local kind, value = KindAndValue(arg)
  local ok, why = Stacking.Set(value, kind)
  if not ok then
    Print(string.format("stacking %q: %s; nothing changed", arg, Stacking.Refused(why)))
    return
  end
  Print("stacking " .. Stacking.State())
end

local function Slash(msg)
  msg = type(msg) == "string" and msg:gsub("^%s+", ""):gsub("%s+$", "") or ""
  local cmd, arg = msg:match("^(%S*)%s*(.-)$")
  cmd = (cmd or ""):lower():gsub("colour$", "color")
  if cmd == "debug" then
    SlashDebug(arg)
  elseif cmd == "names" then
    SlashNames()
  elseif not db then
    Print("not initialised yet")
  elseif commands[cmd] then
    commands[cmd](arg, cmd)
  else
    SlashStatus()
  end
end

SLASH_GFSNAMEPLATES1 = "/gfsnameplates"
if type(SlashCmdList) == "table" then
  SlashCmdList.GFSNAMEPLATES = function(msg)
    SafeCall("/gfsnameplates", Slash, msg)
  end
end
