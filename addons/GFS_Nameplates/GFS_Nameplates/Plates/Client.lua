-- The client seen from the addon: chat messages, protected calls, and the WoW functions handed to
-- Core. Creates ns.Plate, the table through which the files of the addon share what they need.

local _, ns = ...

local P = { onReady = {} } -- onReady: called with the saved variables on ADDON_LOADED
ns.Plate = P

local reportedErrors = {} -- where -> true, once per session
local noticeShown = {} -- message key -> true, once per session

ns.TITLE = "GFS Nameplates" -- the name players see: Settings pages, chat prefix
local PREFIX = "|cffffd100" .. ns.TITLE .. "|r: "

-- ---------------------------------------------------------------------------------------
-- Helpers

local function Print(msg)
  if type(print) == "function" then
    print(PREFIX .. tostring(msg))
  end
end

local function NoticeOnce(key, msg)
  if not noticeShown[key] then
    noticeShown[key] = true
    Print(msg)
  end
end

-- SafeCall runs fn(...) under pcall, never re-raises, and reports the first error of each
-- `where` once per session.
local function SafeCall(where, fn, ...)
  local ok, err = pcall(fn, ...)
  if not ok and not reportedErrors[where] then
    reportedErrors[where] = true
    pcall(Print, "error in " .. tostring(where) .. " (reported once): " .. tostring(err))
  end
end

-- Readable returns v, or nil if the client marks it as a secret value.
local function Readable(v)
  if type(issecretvalue) == "function" then
    local ok, secret = pcall(issecretvalue, v)
    if not ok or secret then
      return nil
    end
  end
  return v
end

-- Try calls fn(...) if it is a function and returns its first result if readable, else nil.
local function Try(fn, ...)
  if type(fn) ~= "function" then
    return nil
  end
  local ok, v = pcall(fn, ...)
  if not ok then
    return nil
  end
  return Readable(v)
end

-- Field returns t[k] if it can be read (a forbidden frame raises on any access) and is not
-- secret, else nil.
local function Field(t, k)
  if type(t) ~= "table" then
    return nil
  end
  local ok, v = pcall(function() return t[k] end)
  if not ok then
    return nil
  end
  return Readable(v)
end

local function Pack(ok, ...)
  if not ok then
    return nil
  end
  local out = { n = select("#", ...) }
  for i = 1, out.n do
    out[i] = Readable((select(i, ...)))
  end
  return out
end

-- Results returns obj:method(...)'s results as { n = count, ... } (secret values replaced by
-- nil), or nil when the method is missing or raises an error (e.g. a forbidden frame).
local function Results(obj, method, ...)
  local fn = Field(obj, method)
  if type(fn) ~= "function" then
    return nil
  end
  return Pack(pcall(fn, obj, ...))
end

-- Method calls obj:method(...) safely and returns its first readable result, or nil.
local function Method(obj, method, ...)
  local out = Results(obj, method, ...)
  return out and out[1]
end

-- Friends: C_FriendList.IsFriend(guid) (character friends list) and
-- C_BattleNet.GetAccountInfoByGUID(guid) (Battle.net friends), unverified on the Forever client;
-- missing (nil) when the client does not have them, so every plate counts as "not a friend".
local unitAPI = {
  UnitIsPlayer = UnitIsPlayer,
  UnitInParty = UnitInParty,
  UnitInRaid = UnitInRaid,
  UnitIsUnit = UnitIsUnit,
  UnitIsFriend = UnitIsFriend,
  -- Hostiles: UnitCanAttack("player", unit), then C_QuestLog.UnitIsRelatedToActiveQuest(unit)
  -- (a boolean, documented for the Forever client 1.60.1); missing = no hostile is ever marked.
  UnitCanAttack = UnitCanAttack,
  -- Hostile, not neutral: red names (Core.EnemyNameColor); missing = Blizzard's colour stays.
  UnitIsEnemy = UnitIsEnemy,
  -- Enemy totem icons (Totems.lua): what the unit is, and its totem spell's name and icon.
  UnitCreatureType = UnitCreatureType,
  GetSpellName = Field(C_Spell, "GetSpellName"),
  GetSpellTexture = Field(C_Spell, "GetSpellTexture"),
  -- Whose pet a unit is, for the lighter plates in capitals (Core.PetOwner), and its
  -- owner's class, for its name's colour.
  UnitPlayerControlled = UnitPlayerControlled,
  UnitPlayerOrPetInParty = UnitPlayerOrPetInParty,
  UnitPlayerOrPetInRaid = UnitPlayerOrPetInRaid,
  UnitOwnerGUID = UnitOwnerGUID,
  UnitClassFromGUID = UnitClassFromGUID,
  -- The player's map, for the lighter plates in capitals (Core.InCapital).
  GetBestMapForUnit = Field(C_Map, "GetBestMapForUnit"),
  -- Smaller enemy plates in dungeons and raids (Core.DungeonEnemy).
  IsInInstance = IsInInstance,
  IsRelatedToActiveQuest = Field(C_QuestLog, "UnitIsRelatedToActiveQuest"),
  -- Party members' quests: the unit's tooltip data (GetTooltipUnit, below with the service NPCs)
  -- and its line types (Enum.TooltipDataLineType: QuestTitle, QuestPlayer, QuestObjective), read
  -- only in a group (IsInGroup); unverified on the Forever client, missing = no party quest
  -- hostile is marked.
  TooltipLineTypes = Field(Enum, "TooltipDataLineType"),
  -- Kill or loot (the quest hostiles' icons): the type of the objectives the unit's tooltip lists,
  -- from the quest log; missing = the single chevron, as before.
  GetQuestObjectives = Field(C_QuestLog, "GetQuestObjectives"),
  -- /gfsnameplates debug's quest log summary (Core.QuestLogSummary).
  GetNumQuestLogEntries = Field(C_QuestLog, "GetNumQuestLogEntries"),
  GetQuestLogInfo = Field(C_QuestLog, "GetInfo"),
  IsInGroup = IsInGroup,
  UnitName = UnitName,
  UnitGUID = UnitGUID,
  UnitHealth = UnitHealth,
  UnitHealthMax = UnitHealthMax,
  -- Secret-safe health (compact plates' health bar): UnitHealthPercent(unit, false, curve) with a
  -- C_CurveUtil colour curve; checked in game on the Forever client, missing = the
  -- UnitHealth / UnitHealthMax fallback.
  UnitHealthPercent = UnitHealthPercent,
  CreateColorCurve = Field(C_CurveUtil, "CreateColorCurve"),
  CreateColor = CreateColor,
  UnitLevel = UnitLevel,
  IsFriend = Field(C_FriendList, "IsFriend"),
  GetAccountInfoByGUID = Field(C_BattleNet, "GetAccountInfoByGUID"),
  -- Guild: IsInGuild, UnitIsInMyGuild(unit), else IsPlayerInGuildFromGUID(guid) (global or
  -- C_PlayerInfo); unverified on the Forever client, missing = nobody is a guildmate.
  IsInGuild = IsInGuild,
  UnitIsInMyGuild = UnitIsInMyGuild,
  IsPlayerInGuildFromGUID = IsPlayerInGuildFromGUID or Field(C_PlayerInfo, "IsPlayerInGuildFromGUID"),
  -- Class colours (classcolor): UnitClass's token, then C_ClassColor.GetClassColor(token), else
  -- RAID_CLASS_COLORS[token]; unverified on the Forever client, missing = no class colour.
  UnitClass = UnitClass,
  GetClassColor = Field(C_ClassColor, "GetClassColor"),
  RAID_CLASS_COLORS = type(RAID_CLASS_COLORS) == "table" and RAID_CLASS_COLORS or nil,
  -- Friendly NPCs' subtitle: C_TooltipInfo.GetUnit(unit), its second line; missing = no subtitle.
  GetTooltipUnit = Field(C_TooltipInfo, "GetUnit"),
  -- Whether an atlas exists, to swap a grey "unable" cursor for its coloured one (Core.ColorCursor).
  GetAtlasInfo = Field(C_Texture, "GetAtlasInfo"),
  -- Service NPCs' icon: the client's own cursor icon for the unit (documented for the Forever
  -- client 1.60.1); missing = no icon. GetCursorProbe (set below) gives Core.ServiceLookup a
  -- hidden texture to ask it on before the plate is drawn.
  SetUnitCursorTexture = SetUnitCursorTexture,
  -- Friendly NPCs' name colour (green friendly, yellow neutral); unverified on the Forever client,
  -- missing = Core.DEFAULT_NPC_COLOR.
  UnitSelectionColor = UnitSelectionColor,
  -- Players' guild line: GetGuildInfo(unit)'s guild name; missing = no guild line.
  GetGuildInfo = GetGuildInfo,
  -- Raid target icons drawn above the name: GetRaidTargetIndex(unit), 1 to 8; missing = none.
  GetRaidTargetIndex = GetRaidTargetIndex,
  issecretvalue = issecretvalue,
}

local function IsNameplateUnit(unit)
  return type(unit) == "string" and unit:sub(1, 9) == "nameplate"
end

local function PlateForUnit(unit)
  if type(C_NamePlate) ~= "table" then
    return nil
  end
  return Try(C_NamePlate.GetNamePlateForUnit, unit)
end

-- UnitFrameOf returns plate.UnitFrame, or nil (also for a forbidden plate, silently).
local function UnitFrameOf(plate)
  local uf = Field(plate, "UnitFrame")
  if type(uf) == "table" then
    return uf
  end
  return nil
end

-- PlateUnit returns the unit token ("nameplateN") a plate shows, or nil.
local function PlateUnit(plate)
  if type(plate) ~= "table" then
    return nil
  end
  local candidates = { Field(plate, "namePlateUnitToken"), Field(plate, "unitToken") }
  candidates[#candidates + 1] = Method(plate, "GetUnit")
  local uf = UnitFrameOf(plate)
  if uf then
    candidates[#candidates + 1] = Field(uf, "unit")
  end
  for i = 1, 4 do
    if IsNameplateUnit(candidates[i]) then
      return candidates[i]
    end
  end
  return nil
end

-- Fields of the nameplate's UnitFrame that may hold the name FontString, in order.
local NAME_FIELDS = { "name", "Name", "unitName" }

-- FindName returns the name FontString of a nameplate's UnitFrame and its field name.
local function FindName(uf)
  for _, field in ipairs(NAME_FIELDS) do
    local fs = Field(uf, field)
    if type(fs) == "table" and type(Field(fs, "SetTextColor")) == "function" then
      return fs, field
    end
  end
  return nil, nil
end

P.Field = Field
P.FindName = FindName
P.IsNameplateUnit = IsNameplateUnit
P.Method = Method
P.NoticeOnce = NoticeOnce
P.PlateForUnit = PlateForUnit
P.PlateUnit = PlateUnit
P.Print = Print
P.Readable = Readable
P.Results = Results
P.SafeCall = SafeCall
P.Try = Try
P.unitAPI = unitAPI
P.UnitFrameOf = UnitFrameOf
