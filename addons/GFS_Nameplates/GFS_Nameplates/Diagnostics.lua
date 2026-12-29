-- What /gfsnameplates debug and names print, to find out in game what the client answers and what the
-- addon drew. Nothing here changes a plate.

local _, ns = ...
local Core = ns.Core
local P = ns.Plate

local MAX_DEPTH, Color, CompactParts, ContentWidth = P.MAX_DEPTH, P.Color, P.CompactParts, P.ContentWidth
local Covered, driverHooks, Enabled, fadedNames = P.Covered, P.driverHooks, P.Enabled, P.fadedNames
local Field, FindName, Flag, HealthAlpha = P.Field, P.FindName, P.Flag, P.HealthAlpha
local HealthBarParts, hidden, Info, IsMember, labels = P.HealthBarParts, P.hidden, P.Info, P.IsMember, P.labels
local marks, Method, Mode, ModeSettings, nameFails = P.marks, P.Method, P.Mode, P.ModeSettings, P.nameFails
local PendingNames, PlateForUnit, PlateUnit, Print = P.PendingNames, P.PlateForUnit, P.PlateUnit, P.Print
local RaidIcon, Results, TextWidth, Try, unitAPI = P.RaidIcon, P.Results, P.TextWidth, P.Try, P.unitAPI
local UnitFrameOf = P.UnitFrameOf

-- OnOff writes a boolean for the chat; with maybe, nil is "unknown".
local function OnOff(v, maybe)
  if maybe and v == nil then
    return "unknown"
  end
  return v and "on" or "off"
end

-- SOURCE_NAMES are the friend sources of Core.FriendLookup, as /gfsnameplates prints them.
local SOURCE_NAMES = {
  list = "character list",
  bnet = "Battle.net",
  none = "none",
  noguid = "no readable GUID",
  missing = "API missing",
}

-- FriendText says whether unit counts as a friend outside the group, and which source
-- answered, e.g. "target friend: yes (character list)".
local function FriendText(unit, what)
  local info = Info(unit)
  local yes = Core.Relation(info, ModeSettings()) == "friend"
  return string.format("%s friend: %s (%s)", what, yes and "yes" or "no",
    SOURCE_NAMES[info.source] or tostring(info.source))
end

-- GUILD_SOURCE_NAMES are the sources of Core.GuildLookup, as /gfsnameplates prints them.
local GUILD_SOURCE_NAMES = {
  unit = "UnitIsInMyGuild",
  guid = "IsPlayerInGuildFromGUID",
  none = "none",
  noguild = "not in a guild",
  noguid = "no readable GUID",
  missing = "API missing",
}

-- GuildText says whether unit counts as a guildmate (outside the group, not a friend), and
-- which API answered, e.g. "target guildmate: yes (UnitIsInMyGuild)".
local function GuildText(unit, what)
  local info = Info(unit)
  local yes = Core.Relation(info, ModeSettings()) == "guild"
  return string.format("%s guildmate: %s (%s)", what, yes and "yes" or "no",
    GUILD_SOURCE_NAMES[info.guildSource] or tostring(info.guildSource))
end

-- QUEST_SOURCE_NAMES are the sources of Core.QuestLookup, as /gfsnameplates prints them.
local QUEST_SOURCE_NAMES = {
  unit = "UnitIsRelatedToActiveQuest",
  tooltip = "an open objective of yours in the unit's tooltip",
  none = "none",
  missing = "API missing",
  skipped = "not asked: not known to be attackable",
}

-- PartyQuestText says whether unit counts as a hostile unit tied to a party member's quest, and
-- which answer it comes from, e.g. "target party quest hostile: yes (C_TooltipInfo.GetUnit)".
local function PartyQuestText(unit, what)
  local sources = {
    tooltip = "C_TooltipInfo.GetUnit",
    none = "none",
    nogroup = "not in a group",
    missing = "API missing",
    skipped = "not asked: not known to be attackable, or tied to your own quests",
  }
  local info = Info(unit)
  return string.format("%s party quest hostile: %s (%s)", what,
    Core.PartyQuestHostile(info, ModeSettings()) and "yes" or "no",
    sources[info.partyQuestSource] or tostring(info.partyQuestSource))
end

-- QuestText says whether unit counts as a hostile unit tied to a quest, and which answer it comes
-- from, e.g. "target quest hostile: yes (UnitIsRelatedToActiveQuest, attackable true); kill yes,
-- loot no (tooltip)": what is left to do to it (Core.QuestKindLookup), asked only for a quest hostile.
local function QuestText(unit, what)
  local info = Info(unit)
  local kinds = ""
  if info.questKindSource ~= nil then
    kinds = string.format("; kill %s, loot %s, party kill %s, party loot %s (%s)", info.questKill and "yes" or "no",
      info.questLoot and "yes" or "no", info.partyKill and "yes" or "no", info.partyLoot and "yes" or "no",
      tostring(info.questKindSource))
  end
  return string.format("%s quest hostile: %s (%s, attackable %s)%s", what,
    Core.QuestHostile(info, ModeSettings()) and "yes" or "no",
    QUEST_SOURCE_NAMES[info.questSource] or tostring(info.questSource), tostring(info.attackable), kinds)
end

-- SERVICE_SOURCE_NAMES are the sources of Core.ServiceLookup, as /gfsnameplates prints them.
local SERVICE_SOURCE_NAMES = {
  cursor = "the game has a cursor icon for it",
  none = "the game has no cursor icon for it",
  missing = "no SetUnitCursorTexture on this client",
}

-- ServiceText says whether unit counts as a service NPC and why, e.g. "target service NPC: yes
-- (the game has a cursor icon for it)".
local function ServiceText(unit, what)
  local info = Info(unit)
  local yes = Core.ServiceNPC(info, ModeSettings())
  return string.format("%s service NPC: %s (%s)", what, yes and "yes" or "no",
    SERVICE_SOURCE_NAMES[info.serviceSource] or "not asked")
end

-- CursorIconText describes what the client answers for unit, both ways CursorIcon asks (on the
-- hidden probe texture), and whether an icon is shown, e.g. "cursor icon: yes; first ask: true,
-- cursor crosshair_taxi_64; low-priority ask: true, cursor crosshair_taxi_64". "(generic)" marks a
-- cursor that gives no icon (Core.GenericCursor).
local function CursorIconText(unit)
  local tex = unitAPI.GetCursorProbe()
  if tex == nil or type(unitAPI.SetUnitCursorTexture) ~= "function" then
    return "cursor icon: no (no SetUnitCursorTexture or probe)"
  end
  local parts = {}
  for _, ask in ipairs({ { "first ask", nil }, { "low-priority ask", true } }) do
    local has, name = Core.AskCursor(unitAPI, tex, unit, ask[2])
    parts[#parts + 1] = string.format("%s: %s%s", ask[1], tostring(has),
      has and (", cursor " .. (name ~= "" and name or "unreadable")
        .. (Core.GenericCursor(name) and " (generic)" or "")) or "")
  end
  local shown = Core.CursorIcon(unitAPI, tex, unit)
  return string.format("cursor icon: %s; %s%s", shown and "yes" or "no", table.concat(parts, "; "),
    shown and ("; shown as " .. (Core.CursorName(unitAPI, tex) ~= "" and Core.CursorName(unitAPI, tex)
      or "unreadable")) or "")
end

-- ClassText gives unit's class token and class colour, and the colour its name gets, e.g.
-- "class MAGE, class colour #3FC7EB (classcolor on), name colour: class #3FC7EB".
local function ClassText(unit)
  local token, r, g, b = Core.ClassColor(unitAPI, unit)
  local info = Info(unit)
  local settings = ModeSettings()
  local _, relation = Core.PlateMode(info, settings)
  local which = Core.NameColor(info, settings, relation)
  local name = "Blizzard's"
  if which == "member" then
    name = "member " .. Core.FormatColor(Color("color"))
  elseif which == "friend" then
    name = "friend " .. Core.FormatColor(Color("friendcolor"))
  elseif which == "guild" then
    name = "guild " .. Core.FormatColor(Color("guildcolor"))
  elseif which == "class" then
    name = "class " .. Core.FormatColor(unpack(info.classColor))
  end
  return string.format("class %s, class colour %s (classcolor %s), name colour: %s", token or "unknown",
    r and Core.FormatColor(r, g, b) or "none", OnOff(Flag("classcolor")), name)
end

-- PartLabel names a plate part for /gfsnameplates debug: its frame name, else the field that holds it
-- on one of tables (UnitFrame and the name's ancestors), else "(anonymous)".
local function PartLabel(part, tables)
  local name = Method(part, "GetName")
  if type(name) == "string" and name ~= "" then
    return name
  end
  for _, t in ipairs(tables) do
    local ok, key = pcall(function()
      for k, v in pairs(t) do
        if v == part and type(k) == "string" then
          return k
        end
      end
      return nil
    end)
    if ok and type(key) == "string" then
      return key
    end
  end
  return "(anonymous)"
end

-- NotDrawnText describes a plate whose name is not ours: "marked (<kind>)", or its mode (Mode:
-- "default" is the plate left to Blizzard's look) and the unit's relation when it has one.
local function NotDrawnText(uf, unit)
  if marks[uf] then
    return string.format("marked (%s)", tostring(marks[uf].kind))
  end
  local mode, relation = Mode(unit)
  return string.format("not marked (mode %s%s)", tostring(mode), relation and (", " .. tostring(relation)) or "")
end

-- SlashNames (/gfsnameplates names) lists, without changing anything or needing a target, every
-- visible plate whose Blizzard name is not visible (alpha below 1, or hidden) and not covered by
-- ours: its unit, the unit's name, the alpha, the shown state, and whether the addon still
-- remembers fading it. Then the driver hook counts and the failed restores.
local function SlashNames()
  local plates = type(C_NamePlate) == "table" and Try(C_NamePlate.GetNamePlates)
  if type(plates) ~= "table" then
    Print("names: no nameplates")
    return
  end
  local seen, missing, unsized = 0, 0, 0
  for _, plate in ipairs(plates) do
    local uf = UnitFrameOf(plate)
    local fs = uf and FindName(uf)
    if fs then
      seen = seen + 1
      local a, shown = Method(fs, "GetAlpha"), Method(fs, "IsShown")
      if not Covered(uf, fs) and ((type(a) == "number" and a < 0.99) or shown == false) then
        missing = missing + 1
        local unit = PlateUnit(plate)
        Print(string.format("names: %s %q alpha %s shown %s, remembered faded: %s", tostring(unit),
          tostring(unit and Try(UnitName, unit) or "?"), tostring(a), tostring(shown),
          fadedNames[fs] and "yes" or "no"))
      elseif Enabled() and not Covered(uf, fs) then
        -- Every plate's name is ours: Blizzard's is shown here, cut to the bar, with the
        -- reason of the last attempt (marked plates: coloured and chevroned at Blizzard's size).
        unsized = unsized + 1
        local unit = PlateUnit(plate)
        Print(string.format("names: %s %q %s, our own name not drawn: %s", tostring(unit),
          tostring(unit and Try(UnitName, unit) or "?"), NotDrawnText(uf, unit),
          nameFails[uf] or "never tried (no refresh since the plate appeared)"))
      end
    end
  end
  Print(string.format("names: %d plate(s), %d without a visible name, %d with Blizzard's name (ours not drawn); "
    .. "driver hooks: release %s (%d calls), added %s (%d calls); failed name restores: %d", seen, missing, unsized,
    OnOff(driverHooks.release),
    driverHooks.releaseCalls, OnOff(driverHooks.added), driverHooks.addedCalls, P.RestoreFailures()))
end

-- IsSecret is true when the client marks v as a secret value (or issecretvalue fails on it).
local function IsSecret(v)
  if type(issecretvalue) ~= "function" then
    return false
  end
  local ok, secret = pcall(issecretvalue, v)
  return not ok or secret == true
end

-- ValueText gives v for /gfsnameplates debug: "secret" for a secret value (never read: printing it could
-- raise an error), else tostring(v).
local function ValueText(v)
  if IsSecret(v) then
    return "secret"
  end
  local ok, s = pcall(tostring, v)
  return ok and type(s) == "string" and s or "?"
end

-- Raw calls fn(...) under pcall and returns ValueText of its first result ("error" when it
-- raises one, "missing" when fn is not a function), secret or not.
local function Raw(fn, ...)
  if type(fn) ~= "function" then
    return "missing"
  end
  local ok, v = pcall(fn, ...)
  if not ok then
    return "error"
  end
  return ValueText(v)
end

-- HealthDebug prints, for /gfsnameplates debug, unit's health as the client gives it (and whether each
-- value is secret), whether the health curve works, and the shown state and alpha of uf's
-- health bar parts. Nothing it prints is ever compared.
local function HealthDebug(unit, uf)
  Print(string.format("debug: UnitHealth %s, UnitHealthMax %s, UnitHealthPercent %s", Raw(UnitHealth, unit),
    Raw(UnitHealthMax, unit), Raw(UnitHealthPercent, unit)))
  local ok, alpha = HealthAlpha(unit)
  Print(string.format("debug: health curve: UnitHealthPercent %s, C_CurveUtil.CreateColorCurve %s, CreateColor %s, "
    .. "curve %s, alpha %s", type(unitAPI.UnitHealthPercent) == "function" and "yes" or "no",
    type(unitAPI.CreateColorCurve) == "function" and "yes" or "no",
    type(unitAPI.CreateColor) == "function" and "yes" or "no", P.HealthCurve() ~= nil and "built" or "not built",
    ok and ValueText(alpha) or "unavailable (fallback: UnitHealth / UnitHealthMax)"))
  local tables, barParts = { uf }, HealthBarParts(uf)
  if #barParts == 0 then
    Print("debug: no health bar part (HealthBarsContainer, healthBar) on this plate")
  end
  for _, part in ipairs(barParts) do
    Print(string.format("debug: health bar part %s: shown %s, alpha %s", PartLabel(part, tables),
      Raw(Field(part, "IsShown"), part), Raw(Field(part, "GetAlpha"), part)))
  end
end

local function SlashDebug(arg)
  -- ScaleDebug prints, for /gfsnameplates debug, the scales of the target's plate, its UnitFrame,
  -- Blizzard's name and our own name frame ("scale S eff E", plus "ignores parent" when it ignores
  -- its parent's scale), and both names' font object and size: run it near and far from the same
  -- unit to see which one changes with distance. Nothing it prints is ever compared.
  local function ScaleDebug(plate, uf, fs)
    local function ScaleText(obj)
      if type(obj) ~= "table" then
        return "-"
      end
      local out = string.format("scale %s eff %s", ValueText(Method(obj, "GetScale")),
        ValueText(Method(obj, "GetEffectiveScale")))
      if Method(obj, "IsIgnoringParentScale") == true then
        out = out .. " ignores parent"
      end
      return out
    end
    local function FontText(f)
      if type(f) ~= "table" then
        return "-"
      end
      local obj = Method(f, "GetFontObject")
      local objName = type(obj) == "table" and Method(obj, "GetName") or nil
      local font = Results(f, "GetFont")
      return string.format("font %s size %s", ValueText(objName), ValueText(font and font[2]))
    end
    local rec = labels[uf]
    Print(string.format("debug: scales: plate %s; UnitFrame %s; Blizzard name %s, %s", ScaleText(plate),
      ScaleText(uf), ScaleText(fs), FontText(fs)))
    -- Our name's width at scale 1 beside Blizzard's health bar width at size 1 (ContentWidth), both
    -- measured here, for debugging only: the name is never fitted to the bar.
    Print(string.format("debug: scales: our name frame %s, %s, width %s in a bar of %s", ScaleText(rec and rec.frame),
      FontText(rec and rec.text), ValueText(rec and TextWidth(rec.text)), ValueText(ContentWidth())))
    -- The name and the subtitle as drawn, each with its width.
    if rec then
      local function LineText(l)
        if type(l) ~= "table" or Method(l, "IsShown") == false then
          return "none"
        end
        return string.format("%q (width %s)", tostring(Method(l, "GetText")), ValueText(TextWidth(l)))
      end
      Print(string.format("debug: name lines: name %s, subtitle %s", LineText(rec.text), LineText(rec.sub)))
    end
  end
  -- /gfsnameplates debug all: the same lines for every visible plate the addon marked (not only the
  -- target: some changes only show on plates that are not targeted), with the mark's kind, the
  -- alpha and shown state of Blizzard's name and of each of our labels (name with level, name
  -- alone, subtitle line), to tell a font or scale change from two labels drawn over each other.
  if type(arg) == "string" and arg:lower() == "all" then
    local plates = type(C_NamePlate) == "table" and Try(C_NamePlate.GetNamePlates)
    if type(plates) ~= "table" then
      Print("debug all: no nameplates")
      return
    end
    local function Look(obj)
      if type(obj) ~= "table" then
        return "-"
      end
      return string.format("alpha %s shown %s", ValueText(Method(obj, "GetAlpha")), ValueText(Method(obj, "IsShown")))
    end
    local n = 0
    for _, p in ipairs(plates) do
      local u = UnitFrameOf(p)
      if u and marks[u] then
        n = n + 1
        local unit = PlateUnit(p)
        local rec = labels[u]
        local fs = FindName(u)
        Print(string.format("debug all: %s %q (%s), target %s", tostring(unit),
          tostring(unit and Try(UnitName, unit) or "?"), tostring(marks[u].kind),
          ValueText(unit and Try(UnitIsUnit, unit, "target"))))
        ScaleDebug(p, u, fs)
        Print(string.format("debug all: Blizzard name %s; ours: name %s, short %s, subtitle %s; frame %s",
          Look(fs), Look(rec and rec.text), Look(rec and rec.short), Look(rec and rec.sub), Look(rec and rec.frame)))
      end
    end
    Print(string.format("debug all: %d marked plate(s)", n))
    return
  end
  local plate = PlateForUnit("target")
  if type(plate) ~= "table" then
    Print("debug: no nameplate for the current target")
    return
  end
  local uf = UnitFrameOf(plate)
  if not uf then
    Print("debug: the target's nameplate has no UnitFrame")
    return
  end
  local fs0, field = FindName(uf)
  local unit = PlateUnit(plate)
  Print(string.format("debug: target plate unit %s, name field %s, group member: %s", tostring(unit),
    field and ("UnitFrame." .. field) or "not found", IsMember(unit) and "yes" or "no"))
  Print("debug: " .. FriendText(unit, "target"))
  Print("debug: " .. GuildText(unit, "target"))
  Print("debug: " .. QuestText(unit, "target"))
  -- A quest hostile whose icons could not be told (single chevron): say what its tooltip gave.
  local questInfo = Info(unit)
  if questInfo.questKindSource == "none" or questInfo.questKindSource == "missing"
    or questInfo.questKindSource == "guessed from the quest log" then
    for _, text in ipairs(Core.QuestKindTrace(unitAPI, unit)) do
      Print("debug: " .. text)
    end
    Print("debug: " .. Core.QuestLogSummary(unitAPI))
  end
  Print("debug: " .. PartyQuestText(unit, "target"))
  ScaleDebug(plate, uf, fs0)
  Print("debug: " .. ServiceText(unit, "target") .. "; " .. CursorIconText(unit))
  Print("debug: " .. ClassText(unit))
  -- The raid target icon: what the client answers, whether ours is drawn, Blizzard's frame.
  local raidIndex = Raw(GetRaidTargetIndex, unit)
  Print(string.format("debug: raid target %s, ours %s, Blizzard's frame %s", raidIndex,
    RaidIcon.high[uf] and Method(RaidIcon.high[uf], "IsShown") and "shown" or "not shown",
    type(Field(uf, "RaidTargetFrame")) == "table" and "found" or "not found"))
  Print(string.format("debug: totem: name %s, creature type %s, icon %s", Raw(UnitName, unit),
    Raw(UnitCreatureType, unit), tostring(Core.TotemIcon(unitAPI, unit))))
  Print(string.format("debug: focus's target %s", Raw(UnitIsUnit, unit, "focustarget")))
  -- Blizzard's name on this plate, and whether ours covers it (enemies without a name: Blizzard's
  -- alpha 0 and "covered: no" would be a fade we failed to give back).
  if fs0 then
    Print(string.format("debug: Blizzard name alpha %s, shown %s, covered by ours: %s, faded names pending: %d",
      tostring(Method(fs0, "GetAlpha")), tostring(Method(fs0, "IsShown")), Covered(uf, fs0) and "yes" or "no",
      PendingNames()))
    if Enabled() and not Covered(uf, fs0) then
      Print(string.format("debug: %s, our own name not drawn: %s (text %s)", NotDrawnText(uf, unit),
        nameFails[uf] or "never tried (no refresh since the plate appeared)", Raw(Field(fs0, "GetText"), fs0)))
    end
  end
  Print(string.format("debug: driver hooks: release %s (%d calls), added %s (%d calls); failed name restores: %d",
    OnOff(driverHooks.release), driverHooks.releaseCalls, OnOff(driverHooks.added),
    driverHooks.addedCalls, P.RestoreFailures()))
  HealthDebug(type(unit) == "string" and unit or "target", uf)
  -- Not a compact plate: also list what compact mode would hide on it:
  -- that is how the plate's parts on this client can be checked in game.
  local rec = hidden[uf]
  local parts, verb = rec and rec.list, "hidden"
  if not parts then
    parts, verb = CompactParts(uf), "compact would hide"
  end
  Print(string.format("debug: mode %s", Mode(unit)))
  local label = labels[uf]
  if label and label.low then
    -- Compact friendly NPC: which copy of the name FollowBar shows (curve: the client decides).
    Print(string.format("debug: NPC name place %s (low: the health bar's place, high: above it)",
      tostring(label.place or "not set")))
  end
  if not parts then
    Print("debug: compact cannot apply here (no name, or the name is not inside UnitFrame)")
    return
  end
  local tables = { uf }
  local fs = FindName(uf)
  local node = fs and Method(fs, "GetParent")
  for _ = 1, MAX_DEPTH do
    if type(node) ~= "table" or node == uf then
      break
    end
    tables[#tables + 1] = node
    node = Method(node, "GetParent")
  end
  Print(string.format("debug: %s %d part(s)", verb, #parts))
  for _, part in ipairs(parts) do
    Print(string.format("debug:   %s (%s)", PartLabel(part, tables), tostring(Method(part, "GetObjectType") or "?")))
  end
end

P.FriendText = FriendText
P.GuildText = GuildText
P.OnOff = OnOff
P.PartyQuestText = PartyQuestText
P.QuestText = QuestText
P.ServiceText = ServiceText
P.SlashDebug = SlashDebug
P.SlashNames = SlashNames
