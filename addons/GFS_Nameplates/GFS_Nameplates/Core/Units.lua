-- What the client says about a unit: group, friends, guild, class, pet's owner, level, totem, raid icon.

local _, ns = ...
local Core = ns.Core
local call, finite, isSecret, isUnit = ns.Ask.call, ns.Ask.finite, ns.Ask.isSecret, ns.Ask.isUnit
local known = ns.Ask.known

-- IsGroupMember is true when unit is another player in the player's party or raid. api
-- holds the injected WoW functions UnitIsPlayer, UnitInParty, UnitInRaid, UnitIsUnit and,
-- optionally, issecretvalue. A missing function, an error or a secret value counts as "no",
-- so the plate keeps its default look.
function Core.IsGroupMember(api, unit)
  if type(api) ~= "table" or type(unit) ~= "string" or unit == "" or isSecret(api, unit) then
    return false
  end
  if not call(api, "UnitIsPlayer", unit) then
    return false
  end
  -- Without UnitIsUnit the player cannot be told apart: no.
  if type(api.UnitIsUnit) ~= "function" then
    return false
  end
  local ok, self = pcall(api.UnitIsUnit, unit, "player")
  if not ok or isSecret(api, self) or self then
    return false
  end
  if call(api, "UnitInParty", unit) or call(api, "UnitInRaid", unit) then
    return true
  end
  return false
end

-- FriendLookup tells whether guid is a friend of the player: on the character friends list
-- (api.IsFriend(guid) == true, i.e. C_FriendList.IsFriend) or, only when bnet is true, the
-- character of a Battle.net friend (api.GetAccountInfoByGUID(guid) is a table whose isFriend
-- is true). It returns the answer and its source:
--   "list"    : on the character friends list;
--   "bnet"    : a Battle.net friend's character;
--   "none"    : not a friend (also when an API raises an error or returns a secret value);
--   "noguid"  : no readable GUID (not a friend);
--   "missing" : none of the APIs to ask exists on this client (not a friend).
-- Anything unknown counts as "not a friend".
function Core.FriendLookup(api, guid, bnet)
  if type(api) ~= "table" then
    return false, "missing"
  end
  local hasList = type(api.IsFriend) == "function"
  local hasBNet = bnet == true and type(api.GetAccountInfoByGUID) == "function"
  if not hasList and not hasBNet then
    return false, "missing"
  end
  if type(guid) ~= "string" or isSecret(api, guid) or guid == "" then
    return false, "noguid"
  end
  if hasList and call(api, "IsFriend", guid) == true then
    return true, "list"
  end
  if hasBNet then
    local account = call(api, "GetAccountInfoByGUID", guid)
    if type(account) == "table" then
      local ok, v = pcall(function() return account.isFriend end)
      if ok and not isSecret(api, v) and v == true then
        return true, "bnet"
      end
    end
  end
  return false, "none"
end

-- GuildLookup tells whether unit is in the player's guild. Only when api.IsInGuild() is true
-- (otherwise no guild API is called) it asks api.UnitIsInMyGuild(unit) and, when that function
-- does not exist, api.IsPlayerInGuildFromGUID(guid). It returns the answer and its source:
--   "unit"    : UnitIsInMyGuild answered;
--   "guid"    : IsPlayerInGuildFromGUID answered;
--   "none"    : not a guildmate (also when an API raises an error or returns a secret value);
--   "noguild" : the player is not in a guild (or that is unknown): nobody is a guildmate;
--   "noguid"  : only the GUID API exists and there is no readable GUID;
--   "missing" : none of the APIs to ask exists on this client.
-- Anything unknown counts as "not a guildmate".
function Core.GuildLookup(api, unit, guid)
  if type(api) ~= "table" then
    return false, "missing"
  end
  if call(api, "IsInGuild") ~= true then
    return false, "noguild"
  end
  if type(api.UnitIsInMyGuild) == "function" then
    if type(unit) == "string" and unit ~= "" and not isSecret(api, unit)
      and call(api, "UnitIsInMyGuild", unit) == true then
      return true, "unit"
    end
    return false, "none"
  end
  if type(api.IsPlayerInGuildFromGUID) == "function" then
    if type(guid) ~= "string" or isSecret(api, guid) or guid == "" then
      return false, "noguid"
    end
    if call(api, "IsPlayerInGuildFromGUID", guid) == true then
      return true, "guid"
    end
    return false, "none"
  end
  return false, "missing"
end

-- GuildName returns the name of unit's guild (the first result of api.GetGuildInfo(unit)), or
-- nil when it has none or it cannot be read (missing function, error, secret value, empty).
function Core.GuildName(api, unit)
  if type(api) ~= "table" or type(unit) ~= "string" or unit == "" or isSecret(api, unit) then
    return nil
  end
  local name = call(api, "GetGuildInfo", unit)
  if type(name) ~= "string" or name == "" then
    return nil
  end
  return name
end

-- readRGB returns the r, g, b (numbers in 0..1, none secret) of a class colour c: a ColorMixin
-- (c:GetRGB()) or a table with fields r, g, b (RAID_CLASS_COLORS), or nil.
local function readRGB(api, c)
  if type(c) ~= "table" then
    return nil
  end
  local function valid(ok, r, g, b)
    if ok and isUnit(r) and isUnit(g) and isUnit(b) and not isSecret(api, r) and not isSecret(api, g)
      and not isSecret(api, b) then
      return r, g, b
    end
    return nil
  end
  local r, g, b = valid(pcall(function() return c:GetRGB() end))
  if r then
    return r, g, b
  end
  return valid(pcall(function() return c.r, c.g, c.b end))
end

-- ClassColor returns the class token of unit (the second result of api.UnitClass, e.g.
-- "MAGE") and its colour r, g, b in 0..1: api.GetClassColor(token) (C_ClassColor, a
-- ColorMixin), else api.RAID_CLASS_COLORS[token] (.r/.g/.b). The token is nil when it cannot
-- be read; r, g, b are nil when no colour is known (missing function or table, error, secret
-- value, unknown token). The colours are always the client's own, never a table of ours.
-- With source "UnitClassFromGUID", unit is a player's GUID instead.
function Core.ClassColor(api, unit, source)
  if type(api) ~= "table" or type(unit) ~= "string" or isSecret(api, unit) or unit == "" then
    return nil
  end
  local fn = api[source or "UnitClass"]
  if type(fn) ~= "function" then
    return nil
  end
  local ok, _, token = pcall(fn, unit)
  if not ok or type(token) ~= "string" or isSecret(api, token) or token == "" then
    return nil
  end
  local r, g, b = readRGB(api, call(api, "GetClassColor", token))
  if r then
    return token, r, g, b
  end
  local colors = api.RAID_CLASS_COLORS
  if type(colors) == "table" then
    local okColor, c = pcall(function() return colors[token] end)
    if okColor and not isSecret(api, c) then
      r, g, b = readRGB(api, c)
      if r then
        return token, r, g, b
      end
    end
  end
  return token
end

-- PetOwner tells how the player relates to the owner of the friendly non-player unit when a player
-- controls it (pet, demon, guardian, totem, ...): "own" (the player's), "member" (the group's),
-- "friend" (settings.bnetfriends as in FriendLookup), "guild" or "stranger", and the owner's GUID
-- when it is readable. An owner whose GUID cannot be read counts as a stranger. nil: not a
-- player's, or the client does not say whether it is the player's or the group's.
function Core.PetOwner(api, unit, bnet)
  local ok, v = known(api, "UnitPlayerControlled", unit)
  if not ok or not v then
    return nil
  end
  local owner = call(api, "UnitOwnerGUID", unit)
  if type(owner) ~= "string" or isSecret(api, owner) or owner == "" then
    owner = nil
  end
  ok, v = known(api, "UnitIsUnit", unit, "pet")
  if not ok then
    return nil
  end
  if v or (owner and owner == call(api, "UnitGUID", "player")) then
    return "own", owner
  end
  for _, name in ipairs({ "UnitPlayerOrPetInParty", "UnitPlayerOrPetInRaid" }) do
    ok, v = known(api, name, unit)
    if not ok then
      return nil
    end
    if v then
      return "member", owner
    end
  end
  if owner and Core.FriendLookup(api, owner, bnet) then
    return "friend", owner
  end
  if owner and call(api, "IsInGuild") == true and call(api, "IsPlayerInGuildFromGUID", owner) == true then
    return "guild", owner
  end
  return "stranger", owner
end

-- UnitInfo gathers what PlateMode needs about unit. api holds the injected WoW functions of
-- IsGroupMember plus UnitIsFriend, UnitCanAttack, UnitGUID and those of FriendLookup,
-- GuildLookup, QuestLookup and ClassColor. Each of member, player, self (the unit is the player),
-- friend (UnitIsFriend("player", unit)), attackable (UnitCanAttack("player", unit): hostile and
-- neutral units alike), enemy (UnitIsEnemy("player", unit):
-- hostile units only) and target (UnitIsUnit(unit, "target")) is true, false or nil (unknown:
-- missing function, error or secret value). quest is true only for an attackable unit that
-- QuestLookup says is tied to an active quest, and questSource is its source ("skipped" when the
-- unit is not known to be attackable: the quest API is then not asked); for such a unit, questKill,
-- questLoot, questKindSource, partyKill and partyLoot are QuestKindLookup's answer (asked for every
-- attackable unit), and an open objective of the player's own in its tooltip also makes quest true
-- (questSource "tooltip"), as UnitIsRelatedToActiveQuest does not cover every quest. partyQuest is true only
-- for an attackable unit not tied to the player's own quests that PartyQuestLookup says is tied to
-- a party member's open objective, and partyQuestSource is its source ("skipped" when the unit is
-- not known to be attackable or is tied to the player's own quests). listed is true only when FriendLookup says
-- the unit's GUID is a friend (Battle.net friends only with settings.bnetfriends), and source is
-- its source; guild and guildSource are GuildLookup's answer and source. petOwner is
-- PetOwner's answer, asked for friendly non-players only. Only with
-- settings.classcolor: class is the class token and classColor { r, g, b } its colour (nil
-- when unknown), a pet's being its owner's; without the setting the class is never asked.
function Core.UnitInfo(api, unit, settings)
  local info = { listed = false, source = "missing", guild = false, guildSource = "missing", quest = false,
    questSource = "skipped", partyQuest = false, partyQuestSource = "skipped" }
  if type(api) ~= "table" or type(unit) ~= "string" or unit == "" or isSecret(api, unit) then
    return info
  end
  local ok, v = known(api, "UnitIsPlayer", unit)
  if ok then
    info.player = v
  end
  ok, v = known(api, "UnitIsUnit", unit, "player")
  if ok then
    info.self = v
  end
  ok, v = known(api, "UnitIsUnit", unit, "target")
  if ok then
    info.target = v
  end
  ok, v = known(api, "UnitIsFriend", "player", unit)
  if ok then
    info.friend = v
  end
  ok, v = known(api, "UnitCanAttack", "player", unit)
  if ok then
    info.attackable = v
  end
  ok, v = known(api, "UnitIsEnemy", "player", unit)
  if ok then
    info.enemy = v
  end
  if info.attackable == true then
    info.quest, info.questSource = Core.QuestLookup(api, unit)
    local mineOpen
    info.questKill, info.questLoot, info.questKindSource, info.partyKill, info.partyLoot, mineOpen =
      Core.QuestKindLookup(api, unit)
    -- UnitIsRelatedToActiveQuest said no to a mob whose tooltip lists an open objective of the
    -- player's (seen in game on WoW: Forever for an item to loot from it): the tooltip wins.
    if info.quest ~= true and mineOpen == true then
      info.quest, info.questSource = true, "tooltip"
    end
    -- Dungeons: the tooltip's texts are secret, so nothing was typed; the quest log's open
    -- objectives on the map decide when they are all of one type (a guess, see QuestLogGuess).
    if info.quest == true and info.questSource == "unit" and info.questKindSource == "none" then
      local guess = Core.QuestLogGuess(api, unit)
      if guess == "monster" then
        info.questKill, info.questKindSource = true, "guessed from the quest log"
      elseif guess == "item" then
        info.questLoot, info.questKindSource = true, "guessed from the quest log"
      end
    end
    if info.quest ~= true then
      info.partyQuest, info.partyQuestSource = Core.PartyQuestLookup(api, unit)
    end
  end
  if Core.IsGroupMember(api, unit) then
    info.member = true
  else
    -- "Not a member" only when every answer behind it is known; an unknown membership must
    -- never make a member's plate compact.
    local okParty = known(api, "UnitInParty", unit)
    local okRaid = known(api, "UnitInRaid", unit)
    local allKnown = info.player ~= nil and info.self ~= nil and okParty and okRaid
    if info.player == false or info.self == true or allKnown then
      info.member = false
    end
  end
  local bnet = type(settings) == "table" and settings.bnetfriends == true
  local guid = call(api, "UnitGUID", unit)
  info.listed, info.source = Core.FriendLookup(api, guid, bnet)
  info.guild, info.guildSource = Core.GuildLookup(api, unit, guid)
  if type(settings) == "table" and settings.npcicons == true and info.player == false and info.friend == true
    and info.attackable == false then
    info.service, info.serviceSource = Core.ServiceLookup(api, unit)
  end
  local ownerGUID
  if Core.FriendlyNPC(info) then
    info.petOwner, ownerGUID = Core.PetOwner(api, unit, bnet)
  end
  if type(settings) == "table" and settings.classcolor == true then
    local token, r, g, b
    if not info.petOwner then
      token, r, g, b = Core.ClassColor(api, unit)
    elseif info.petOwner == "own" then
      token, r, g, b = Core.ClassColor(api, "player")
    elseif ownerGUID then
      token, r, g, b = Core.ClassColor(api, ownerGUID, "UnitClassFromGUID")
    end
    info.class = token
    if r then
      info.classColor = { r, g, b }
    end
  end
  return info
end

-- DungeonEnemy is true when the player is in a dungeon or raid (api.IsInInstance's type "party" or
-- "raid") and can attack unit. A missing function, an error or a secret value counts as "no".
function Core.DungeonEnemy(api, unit)
  if type(api) ~= "table" or type(api.IsInInstance) ~= "function" then
    return false
  end
  local ok, _, kind = pcall(api.IsInInstance)
  if not ok or isSecret(api, kind) or (kind ~= "party" and kind ~= "raid") then
    return false
  end
  return call(api, "UnitCanAttack", "player", unit) == true
end

-- UnitLevel returns api.UnitLevel(unit) when it is a readable integer number other than 0, else
-- nil (missing function, error, secret value, non-number, NaN, fraction or 0: the level is not
-- readable). -1 or less means "unknown to the client" (e.g. a much higher level) and is kept.
function Core.UnitLevel(api, unit)
  if type(api) ~= "table" or type(unit) ~= "string" or unit == "" or isSecret(api, unit) then
    return nil
  end
  local level = call(api, "UnitLevel", unit)
  if not finite(level) or level == 0 or level ~= math.floor(level) then
    return nil
  end
  return level
end

-- TOTEM_SPELLS: the first rank of each shaman totem spell. A totem is recognised by its name, which
-- is the spell's in the client's language (plus a rank numeral): no names or creature IDs to keep.
Core.TOTEM_SPELLS = { 2484, 5730, 8071, 8075, 8143, 3599, 1535, 8190, 8227, 8181, 5394, 5675, 16190, 8166,
  8170, 8184, 8177, 10595, 8512, 8835, 15107, 6495, 25908 }
-- The icon of a totem we do not know (a creature's, or one new to the client).
Core.TOTEM_FALLBACK = "Interface\\Icons\\Spell_Nature_StoneSkinTotem"
Core.TOTEM_TYPE_ID = 11
local TOTEM_TYPES = { ["Totem"] = true, ["Tótem"] = true, ["Totém"] = true, ["Тотем"] = true,
  ["토템"] = true, ["图腾"] = true, ["圖騰"] = true }

-- TotemKey is a totem or spell name as compared: without its rank numeral, lower case.
function Core.TotemKey(name)
  return (name:gsub("%s+[IVX]+$", "")):lower()
end

-- TotemIcon returns the icon to show for unit when it is a totem the player can attack, else nil.
-- A secret or missing answer counts as "no"; a totem whose name cannot be matched gets the fallback.
function Core.TotemIcon(api, unit)
  if type(api) ~= "table" or type(unit) ~= "string" or unit == "" or isSecret(api, unit) then
    return nil
  end
  if not call(api, "UnitCanAttack", "player", unit) or call(api, "UnitIsPlayer", unit) then
    return nil
  end
  if type(api.UnitCreatureType) ~= "function" then
    return nil
  end
  local ok, kind, id = pcall(api.UnitCreatureType, unit)
  if not ok then
    return nil
  end
  local isTotem = id ~= nil and not isSecret(api, id) and id == Core.TOTEM_TYPE_ID
  if not isTotem and (kind == nil or isSecret(api, kind) or not TOTEM_TYPES[kind]) then
    return nil
  end
  local name = call(api, "UnitName", unit)
  if type(name) == "string" then
    local key = Core.TotemKey(name)
    for _, spell in ipairs(Core.TOTEM_SPELLS) do
      local spellName = call(api, "GetSpellName", spell)
      if type(spellName) == "string" and Core.TotemKey(spellName) == key then
        return call(api, "GetSpellTexture", spell) or Core.TOTEM_FALLBACK
      end
    end
  end
  return Core.TOTEM_FALLBACK
end

-- RAID_TARGET_TEXTURE is the game's sheet of the eight raid target icons (4 x 4 cells of 64 x 64,
-- star first, skull eighth), the one Blizzard's own SetRaidTargetIconTexture uses.
Core.RAID_TARGET_TEXTURE = "Interface\\TargetingFrame\\UI-RaidTargetingIcons"

-- RaidTargetIndex returns the raid target icon set on unit (GetRaidTargetIndex: 1 star ... 8 skull),
-- or nil: none, a missing function, an error, a secret value or anything but a whole number from 1
-- to 8.
function Core.RaidTargetIndex(api, unit)
  if type(api) ~= "table" or type(unit) ~= "string" or unit == "" or isSecret(api, unit) then
    return nil
  end
  local index = call(api, "GetRaidTargetIndex", unit)
  if not finite(index) or index ~= math.floor(index) or index < 1 or index > 8 then
    return nil
  end
  return index
end

-- RaidTargetCoords returns the texture coordinates (left, right, top, bottom) of raid target icon
-- index (1 to 8) in RAID_TARGET_TEXTURE, or nil for any other index.
function Core.RaidTargetCoords(index)
  if not finite(index) or index ~= math.floor(index) or index < 1 or index > 8 then
    return nil
  end
  local col, row = (index - 1) % 4, math.floor((index - 1) / 4)
  return col * 0.25, (col + 1) * 0.25, row * 0.25, (row + 1) * 0.25
end
