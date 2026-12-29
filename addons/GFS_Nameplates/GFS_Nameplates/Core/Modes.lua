-- How a plate is drawn, decided from what is known of its unit (Core.UnitInfo) and the settings.

local _, ns = ...
local Core = ns.Core
local call = ns.Ask.call

-- friendly is true when info (see UnitInfo) is known to be a friendly player who is neither a
-- group member nor the player (exact booleans only).
local function friendly(info)
  return info.member == false and info.player == true and info.self == false and info.friend == true
end

-- QuestHostile is true when the plate of the unit described by info (see UnitInfo) is a unit the
-- player can attack that is tied to one of the player's active quests, and the addon is on
-- (settings.enabled). Only exact boolean answers count.
function Core.QuestHostile(info, settings)
  if type(info) ~= "table" or type(settings) ~= "table" or settings.enabled ~= true then
    return false
  end
  return info.attackable == true and info.self ~= true and info.quest == true
end

-- Enemy is true when the plate of the unit described by info (see UnitInfo) is a unit the player
-- can attack (hostile or neutral, NPC or player), not the player, and the addon is on: its name
-- takes enemysize. Quest hostiles are marked before this applies (their own
-- sizes). Only exact boolean answers count.
function Core.Enemy(info, settings)
  if type(info) ~= "table" or type(settings) ~= "table" or settings.enabled ~= true then
    return false
  end
  return info.attackable == true and info.self ~= true
end

-- EnemyNameColor returns the colour of the name of the unmarked plate described by info (see
-- UnitInfo), whose name Blizzard draws in c ({ r, g, b, ... }): ENEMY_COLOR for a hostile unit
-- (Enemy, and info.enemy exactly true: not a neutral one), else c. Only a white name changes: the
-- game's modern plates leave every name white, while a colour of the game's own says something
-- (grey: dead or tapped by others; the reaction colours of its legacy plates).
function Core.EnemyNameColor(info, settings, c)
  local white = c[1] > 0.99 and c[2] > 0.99 and c[3] > 0.99
  if white and Core.Enemy(info, settings) and info.enemy == true then
    return Core.ENEMY_COLOR
  end
  return c
end

-- FriendlyNPC is true when info (see UnitInfo) is known to be a friendly NPC: not a player,
-- friendly, not attackable (exact booleans only).
function Core.FriendlyNPC(info)
  return type(info) == "table" and info.player == false and info.friend == true and info.attackable == false
end

-- ServiceNPC is true when the plate of the unit described by info (see UnitInfo) is a friendly
-- NPC (not a player, friendly, not attackable) the game shows a service cursor for (info.service,
-- see ServiceLookup), the addon is on and settings.npcicons is on. Only exact boolean answers count.
function Core.ServiceNPC(info, settings)
  if type(info) ~= "table" or type(settings) ~= "table" or settings.enabled ~= true or settings.npcicons ~= true then
    return false
  end
  return Core.FriendlyNPC(info) and info.service == true
end

-- NpcPlate is true when the addon has something to do on the plate of the friendly NPC described
-- by info (see FriendlyNPC): a service icon (ServiceNPC), compact plates (settings.npccompact) or a
-- name size other than 1 (settings.npcsize). Otherwise the plate stays Blizzard's.
function Core.NpcPlate(info, settings)
  if type(settings) ~= "table" or settings.enabled ~= true or not Core.FriendlyNPC(info) then
    return false
  end
  local size = settings.npcsize
  return Core.ServiceNPC(info, settings) or settings.npccompact == true
    or (Core.ValidFactor(size, "npcsize") and size ~= Core.DEFAULT_FACTOR)
end

-- PartyQuestHostile is true when the plate of the unit described by info (see UnitInfo) is a unit
-- the player can attack that is not tied to the player's own quests (QuestHostile wins) but to an
-- open objective of a party member, and the addon is on (settings.enabled). Only exact boolean
-- answers count.
function Core.PartyQuestHostile(info, settings)
  if type(info) ~= "table" or type(settings) ~= "table" or settings.enabled ~= true then
    return false
  end
  return info.attackable == true and info.self ~= true and info.quest ~= true and info.partyQuest == true
end

-- Relation returns how the player relates to the unit described by info (see UnitInfo), in
-- priority order: "member" (group member), "friend" (a friendly player on the friends list,
-- not a member, not the player; a Battle.net friend only with settings.bnetfriends), or nil.
-- Only exact boolean answers count. A lower relation (e.g. guildmates) goes after "friend".
function Core.Relation(info, settings)
  if type(info) ~= "table" then
    return nil
  end
  if info.member == true then
    return "member"
  end
  local bnetOK = info.source ~= "bnet" or (type(settings) == "table" and settings.bnetfriends == true)
  if friendly(info) and info.listed == true and bnetOK then
    return "friend"
  end
  if info.member == false and info.player == true and info.self == false and info.friend == true
    and info.guild == true then
    return "guild"
  end
  return nil
end

-- NameColor returns which colour the name of the plate described by info (see UnitInfo) gets,
-- from its relation (see Relation) and settings, in priority order:
--   "member" : the member colour (relation "member"; the class colour never applies);
--   "friend" : the friend colour (relation "friend");
--   "guild"  : the guild colour (relation "guild": a guildmate who is not a friend);
--   "class"  : the class colour info.classColor: settings.enabled and settings.classcolor
--              are on, the unit is a friendly player who is neither a member nor the player
--              (target or not, compact or not), and its class colour is known;
--   nil      : Blizzard's colour.
function Core.NameColor(info, settings, relation)
  if relation == "member" or relation == "friend" or relation == "guild" then
    return relation
  end
  if type(info) == "table" and type(settings) == "table" and settings.enabled == true
    and settings.classcolor == true and friendly(info) and Core.ValidColor(info.classColor) then
    return "class"
  end
  return nil
end

-- PlateMode decides how a nameplate is drawn, from info (see UnitInfo) and settings (the
-- saved db: enabled, compact, bnetfriends, classcolor). It returns the mode and the relation
-- (see Relation; nil when the plate is not marked):
--   "member"  : a group member: pink name and chevron (relation "member"); with compact on, the
--               health bar only while hurt (the glue decides), else the full plate;
--   "friend"  : a friend outside the group, with compact off:
--               full plate, name in the friend colour, optional chevron (relation "friend");
--   "compact" : a friendly player who is not a member and not the player, the target included,
--               with compact on: name only at full health (relation "friend" for a friend: the name
--               in the friend colour with the optional chevron, else nil: the name in the
--               class colour when NameColor says "class", else in Blizzard's);
--   "class"   : another friendly player (not a friend), with compact
--               off, whose name gets the class colour (NameColor "class"): full plate, name in
--               the class colour, no chevron (relation nil);
--   "quest"   : a hostile (attackable) unit tied to one of the player's active quests
--               (QuestHostile): full plate, name in the hostile colour, single chevron; no
--               relation (nil). Such a unit is never a member, friend or friendly player.
--   "partyquest" : a hostile (attackable) unit tied to a party member's open objective and not
--               to the player's own quests (PartyQuestHostile): full plate, name in the party
--               quest colour, single chevron; no relation (nil).
--   "npc"     : a friendly NPC the addon has something to do on (NpcPlate): the name in
--               Blizzard's colour at npcsize, the game's cursor icon above it when it has one
--               (ServiceNPC), name only when settings.npccompact is on (the glue decides); no
--               relation (nil). Such a unit is never a player.
--   "default" : everything else (addon off, compact off, other enemies, NPCs,
--               anything unknown): the plate as the game draws it.
-- Only the exact boolean answers count, so an unknown or secret value gives "default".
function Core.PlateMode(info, settings)
  if type(info) ~= "table" or type(settings) ~= "table" or settings.enabled ~= true then
    return "default", nil
  end
  if Core.QuestHostile(info, settings) then
    return "quest", nil
  end
  if Core.PartyQuestHostile(info, settings) then
    return "partyquest", nil
  end
  if Core.NpcPlate(info, settings) then
    return "npc", nil
  end
  local relation = Core.Relation(info, settings)
  if relation == "member" then
    return "member", relation
  end
  if relation == "friend" or relation == "guild" then
    if settings.compact == true then
      return "compact", relation
    end
    return "friend", relation
  end
  if not friendly(info) then
    return "default", nil
  end
  if settings.compact == true then
    return "compact", nil
  end
  if Core.NameColor(info, settings, nil) == "class" then
    return "class", nil
  end
  return "default", nil
end

-- ShowsLevel is true when the plate of the unit described by info (see UnitInfo) shows the
-- unit's level after its name: the addon is on, settings.showlevel is not false, and the unit is
-- a friendly player (friends included) who is known not to be a group member and not the
-- player. Only exact boolean answers count. The caller shows it on compact plates only, and only
-- while their health bar is hidden (LevelSuffix): a full plate's bar shows Blizzard's level.
function Core.ShowsLevel(info, settings)
  if type(info) ~= "table" or type(settings) ~= "table" or settings.enabled ~= true
    or settings.showlevel == false then
    return false
  end
  return info.member == false and info.player == true and info.self == false and info.friend == true
end

-- OtherSizes is true when the friendlies' sizes (othersize for the name, otherbarsize for the
-- health bar) apply to the plate of the unit described by info (see UnitInfo): the addon is on
-- and the unit is a friendly player (friends, guildmates and class-coloured players included)
-- who is known not to be a group member and not the player. Compact mode and the target state
-- do not matter, so the name keeps its size when the player is targeted or untargeted. Only
-- exact boolean answers count.
function Core.OtherSizes(info, settings)
  if type(info) ~= "table" or type(settings) ~= "table" or settings.enabled ~= true then
    return false
  end
  return friendly(info)
end

-- The capital cities' uiMapID: Stormwind, Orgrimmar, Ironforge, Thunder Bluff, Darnassus and
-- Undercity (Forever keeps the Classic IDs, as in GFS_Map's data).
Core.CAPITAL_MAPS = { [1453] = true, [1454] = true, [1455] = true, [1456] = true, [1457] = true, [1458] = true }
-- A lightened plate's name size (its opacity is the capitalalpha setting).
-- Turning one of these flags on turns the other off.
Core.EXCLUSIVE_FLAGS = { capitallight = "capitalhidden", capitalhidden = "capitallight" }
Core.CAPITAL_NAME_SIZE = 1

-- InCapital is true when the player's map (api.GetBestMapForUnit) is a capital city's. A missing
-- function, an error or a secret value counts as "no".
function Core.InCapital(api)
  if type(api) ~= "table" then
    return false
  end
  local map = call(api, "GetBestMapForUnit", "player")
  return map ~= nil and Core.CAPITAL_MAPS[map] == true
end

-- CapitalAlpha returns the opacity of the plate described by info (see UnitInfo) in a capital: 0
-- with capitalhidden, else capitalalpha with capitallight, or nil when the plate is left alone:
-- both off, the addon off, or a unit that is not a friendly player outside the group, the friends
-- list and the guild (see Relation), nor such a player's pet (PetOwner). The caller checks
-- InCapital.
function Core.CapitalAlpha(info, settings)
  if type(info) ~= "table" or type(settings) ~= "table" or settings.enabled ~= true then
    return nil
  end
  if info.petOwner ~= "stranger"
    and (not Core.OtherSizes(info, settings) or Core.Relation(info, settings) ~= nil) then
    return nil
  end
  if settings.capitalhidden == true then
    return 0
  end
  if settings.capitallight == true then
    local alpha = settings.capitalalpha
    return Core.ValidFactor(alpha, "capitalalpha") and alpha or Core.DefaultFactor("capitalalpha")
  end
  return nil
end
