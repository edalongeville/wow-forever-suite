-- Which look each plate gets, and refreshing them.

local _, ns = ...
local Core = ns.Core
local P = ns.Plate

local BarPart, bars, ClassStyle, Color, Compact = P.BarPart, P.bars, P.ClassStyle, P.Color, P.Compact
local Enabled, Factor, Field, FindName, Flag = P.Enabled, P.Factor, P.Field, P.FindName, P.Flag
local FloatingNames, hidden, HideFullName = P.FloatingNames, P.hidden, P.HideFullName
local HostileStyle, IsNameplateUnit, labels, Level = P.HostileStyle, P.IsNameplateUnit, P.labels, P.Level
local Mark, marks, MemberStyle, Mode, ModeSettings = P.Mark, P.marks, P.MemberStyle, P.Mode, P.ModeSettings
local nameFails, NpcStyle, PlateForUnit, PlateUnit = P.nameFails, P.NpcStyle, P.PlateForUnit, P.PlateUnit
local ReadColor, RelationStyle, RestoreBar = P.ReadColor, P.RelationStyle, P.RestoreBar
local RestoreFadedNames, SafeCall, ScaleBar = P.RestoreFadedNames, P.SafeCall, P.ScaleBar
local ShowFullName, SyncName, Try, Uncompact = P.ShowFullName, P.SyncName, P.Try, P.Uncompact
local unitAPI, UnitFrameOf, Unmark = P.unitAPI, P.UnitFrameOf, P.Unmark

-- ShowOtherName draws the name of an unmarked full plate (Blizzard's colour, or red for a hostile
-- unit whose name Blizzard leaves white: Core.EnemyNameColor, at size, gap above
-- Blizzard's place) with our own FontString, so every plate has the same font and a name that is
-- never cut; the rest of the plate stays Blizzard's. No level: the full plate's health bar shows
-- Blizzard's. Without a readable colour, Blizzard's name stays as it is (size 1).
local function ShowOtherName(uf, info, size, gap, subtitle)
  local fs = FindName(uf)
  local c = fs and ReadColor(fs)
  if c then
    c = Core.EnemyNameColor(info, ModeSettings(), c)
    ShowFullName(uf, fs, size, c[1], c[2], c[3], gap, nil, subtitle)
  else
    HideFullName(uf)
    nameFails[uf] = fs and "name colour unreadable" or "Blizzard's name not found"
  end
end

-- DefaultFullPlate draws every unmarked full plate's name with our own FontString (ShowOtherName):
-- enemies, neutral and friendly NPCs left to Blizzard's look, enemy players, and other friendly
-- players (compact off, or the target with compact on). Other friendly players (Core.OtherSizes)
-- get their name at othersize and the health bar at otherbarsize, never the level
-- (Blizzard's health bar shows it); every other plate gets its name at size 1 where Blizzard puts
-- it, and its original scales back, so a pooled UnitFrame never keeps a friendly's bar size.
-- Enemies (Core.Enemy: units you can attack, quest hostiles aside, which are marked) get their name
-- at enemysize.
-- subtitle (a friendly player's "<guild>") is drawn below the name; the other plates get none, as
-- Blizzard's. With the addon off, the plate is Blizzard's, name included.
local function DefaultFullPlate(uf, info, subtitle)
  if not Enabled() then
    RestoreBar(uf)
    HideFullName(uf)
    return
  end
  if not Core.OtherSizes(info, ModeSettings()) then
    RestoreBar(uf)
    if Core.Enemy(info, ModeSettings()) then
      ShowOtherName(uf, info, Factor("enemysize"), Core.NAME_GAP, nil)
    else
      ShowOtherName(uf, info, Core.DEFAULT_FACTOR, Core.NO_GAP, nil)
    end
    return
  end
  local bar = Factor("otherbarsize")
  ShowOtherName(uf, info, Factor("othersize"), Core.NAME_GAP, subtitle)
  if bar ~= Core.DEFAULT_FACTOR then
    ScaleBar(uf, BarPart(uf), bar)
  else
    RestoreBar(uf)
  end
end

-- GuildLine returns "<guild>", the second line of a player's name (Core.GuildName), or nil (not
-- a player, no guild, or the guild cannot be read).
local function GuildLine(unit, info)
  if type(info) ~= "table" or info.player ~= true then
    return nil
  end
  local name = Core.GuildName(unitAPI, unit)
  return name and ("<" .. name .. ">") or nil
end

-- WithGuild sets style's second line to guild ("<guild>" or nil) and returns style.
local function WithGuild(style, guild)
  style.subtitle = guild
  return style
end

-- NpcColor returns the colour { r, g, b } of a friendly NPC's name: the game's reaction colour; for
-- a player's pet, the colour its owner's name has: the group's, friends' or guild's, else the
-- owner's class colour (classcolor on and the class known).
local function NpcColor(unit, info)
  local key = ({ member = "color", friend = "friendcolor", guild = "guildcolor" })[info.petOwner or ""]
  if key then
    return { Color(key) }
  end
  if info.petOwner and Core.ValidColor(info.classColor) then
    return info.classColor
  end
  local r, g, b = Core.ReactionColor(unitAPI, unit)
  return r and { r, g, b } or Core.DEFAULT_NPC_COLOR
end

-- ApplyNpc draws a friendly NPC's (or pet's) plate: "<name> (<level>)", its subtitle below, the
-- game's cursor icon above when it has one (and npcicons is on); with npccompact, the health bar
-- only while hurt, the target included. light (see Compact) is a pet's opacity in a capital: always
-- compact, at CAPITAL_NAME_SIZE.
local function ApplyNpc(uf, unit, info, light)
  local compact = Flag("npccompact") or light ~= nil
  local icon = Core.ServiceNPC(info, ModeSettings()) and unit or nil
  local level = Core.UnitLevel(unitAPI, unit)
  local subtitle = Core.SubtitleLine(Core.TooltipSubtitle(unitAPI, unit), level)
  local style = NpcStyle(icon, compact, level, subtitle, NpcColor(unit, info))
  if light then
    style.size = Core.CAPITAL_NAME_SIZE
  end
  Mark(uf, style)
  if compact then
    Compact(uf, unit, nil, Core.DEFAULT_FACTOR, nil, light)
  else
    Uncompact(uf)
  end
end

-- Apply gives the UnitFrame uf (both the key of the records and the frame) the mode of unit.
-- restore is passed to Unmark: false when uf may now show another unit, whose colour Blizzard
-- has set or will set (never restore an older colour over it).
local function Apply(uf, unit, restore)
  local mode, relation, info = Mode(unit)
  local class = Core.NameColor(info, ModeSettings(), relation) == "class"
  local level = Level(unit, info)
  -- Players get their guild on a second line, whatever their look.
  local guild = GuildLine(unit, info)
  local light = Core.CapitalAlpha(info, ModeSettings())
  if light and Core.InCapital(unitAPI) then
    if info.petOwner then
      ApplyNpc(uf, unit, info, light)
      return
    end
    -- Another player in a capital: the name (and level) alone, smaller, no guild, faded or hidden.
    if class then
      local style = ClassStyle(info.classColor, true, level)
      style.size = Core.CAPITAL_NAME_SIZE
      Mark(uf, style)
      Compact(uf, unit, nil, nil, nil, light)
    else
      Unmark(uf, restore)
      Compact(uf, unit, level, nil, nil, light)
    end
  elseif mode == "member" then
    Mark(uf, WithGuild(MemberStyle(), guild))
    if ModeSettings().compact == true then
      Compact(uf, unit, nil, Factor("barsize"))
    else
      Uncompact(uf)
    end
  elseif mode == "quest" then
    -- A hostile unit tied to a quest: full plate, our name and single chevron in the hostile colour.
    Uncompact(uf)
    Mark(uf, HostileStyle(false, info))
  elseif mode == "partyquest" then
    -- A hostile unit tied to a party member's quest: the same, in the party quest colour.
    Uncompact(uf)
    Mark(uf, HostileStyle(true, info))
  elseif mode == "npc" then
    ApplyNpc(uf, unit, info)
  elseif mode == "friend" then
    -- Full plates never get the level: Blizzard's health bar shows it.
    Uncompact(uf)
    Mark(uf, WithGuild(RelationStyle(relation, false), guild))
  elseif mode == "class" then
    Uncompact(uf)
    Mark(uf, WithGuild(ClassStyle(info.classColor, false), guild))
  elseif mode == "compact" and (relation == "friend" or relation == "guild") then
    -- Compact plates: the level, which Compact (FollowBar) drops while the health bar shows.
    Mark(uf, WithGuild(RelationStyle(relation, true, level), guild))
    Compact(uf, unit, nil, Factor(relation == "guild" and "guildbarsize" or "friendbarsize"))
  elseif mode == "compact" and class then
    Mark(uf, WithGuild(ClassStyle(info.classColor, true, level), guild))
    Compact(uf, unit)
  elseif mode == "compact" then
    Unmark(uf, restore)
    Compact(uf, unit, level, nil, guild)
  else
    Unmark(uf, restore)
    Uncompact(uf)
    -- A friendly non-member's full plate (compact off, or the target): our name for othersize,
    -- otherbarsize on the health bar, never the level.
    DefaultFullPlate(uf, info, guild)
  end
end

-- Refresh applies the mode of unit to one plate. restore is passed to Unmark. A plate without
-- a readable UnitFrame (forbidden) is left in its default look, silently.
-- The records are keyed by UnitFrame (see chevrons above): uf is both the key and the frame.
-- ApplyAndSync applies the mode, then SyncName, which runs even when Apply raised an error
-- (the error is raised again afterwards for SafeCall to report): Blizzard's name never stays
-- faded on a plate we have just looked at unless our own name covers it.
local function ApplyAndSync(uf, unit, restore)
  local ok, err = pcall(Apply, uf, unit, restore)
  SyncName(uf)
  SafeCall("focus marker", P.AfterPlate, uf, unit)
  if not ok then
    error(err, 0)
  end
end

local function Refresh(plate, unit, restore)
  local uf = type(plate) == "table" and UnitFrameOf(plate)
  if not uf then
    -- No UnitFrame (not acquired yet, or forbidden): nothing of ours can be on it. A pooled
    -- UnitFrame is cleaned when it shows a unit again (OnUpdateName) or by RefreshAll.
    return
  end
  ApplyAndSync(uf, unit, restore)
end

-- Forget unmarks and uncompacts a UnitFrame that no longer shows anything of ours.
local function Forget(uf)
  local ok, err = pcall(function()
    Unmark(uf, true)
    Uncompact(uf)
    RestoreBar(uf)
  end)
  SyncName(uf)
  SafeCall("focus marker", P.AfterPlate, uf)
  if not ok then
    error(err, 0)
  end
end

-- RefreshAll refreshes every visible plate, and resets the plates no longer visible.
local function RefreshAll()
  SafeCall("floating names", FloatingNames.Sync)
  SafeCall("friendly bars", P.FriendlyBars.Sync)
  local seen = {}
  if type(C_NamePlate) == "table" then
    local plates = Try(C_NamePlate.GetNamePlates)
    if type(plates) == "table" then
      for _, plate in ipairs(plates) do
        local uf = UnitFrameOf(plate)
        if uf then
          seen[uf] = true
        end
        SafeCall("refresh plate", Refresh, plate, PlateUnit(plate), true)
      end
    end
  end
  -- UnitFrames not shown by any plate (back in Blizzard's pool) lose everything of ours.
  local stale = {}
  for _, tracked in ipairs({ marks, hidden, labels, bars }) do
    for uf in pairs(tracked) do
      if not seen[uf] then
        seen[uf] = true
        stale[#stale + 1] = uf
      end
    end
  end
  for _, uf in ipairs(stale) do
    SafeCall("unmark plate", Forget, uf)
  end
  SafeCall("restore names", RestoreFadedNames)
end

-- OnUpdateName re-applies the colour after Blizzard recoloured a group member's name, and
-- re-checks compact mode (parts may have appeared or been reset).
local function OnUpdateName(frame)
  if not Enabled() or type(frame) ~= "table" then
    return
  end
  local unit = Field(frame, "unit")
  if not IsNameplateUnit(unit) then
    return
  end
  local plate = PlateForUnit(unit)
  if type(plate) ~= "table" or UnitFrameOf(plate) ~= frame then
    return
  end
  -- Blizzard has just coloured this name: a marked plate gets our colour back, an unmarked
  -- one drops a leftover mark without restoring an older colour over it. Also what this
  -- UnitFrame may carry from its previous plate (it comes from a pool): Blizzard's name faded
  -- under our own, our chevron. The colour is Blizzard's new one.
  ApplyAndSync(frame, unit, false)
end

P.Forget = Forget
P.GuildLine = GuildLine
P.OnUpdateName = OnUpdateName
P.Refresh = Refresh
P.RefreshAll = RefreshAll
