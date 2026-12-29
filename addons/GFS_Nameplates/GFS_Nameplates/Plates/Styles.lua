-- The looks of a marked plate.

local _, ns = ...
local Core = ns.Core
local P = ns.Plate

local Color, Factor, Flag, QuestMarks = P.Color, P.Factor, P.Flag, P.QuestMarks

-- Styles of a marked plate (see Mark):
--   kind    : "member", "friend" / "class" (full plate) or "friendcompact" / "classcompact"
--             (with compact mode), "quest" (a hostile unit tied to a quest);
--   r, g, b : the name and chevron colour;
--   chevron : whether the chevron is shown (single: the hostiles' single "V", not the double one);
--   outlinesize : the thickness of the chevron's black outline (memberoutlinesize,
--             hostileoutlinesize; 0 = none);
--   size    : the scale of our name frame;
--   scales  : whether the member size (barsize) applies;
--   bar     : the health bar scale (otherbarsize) of another friendly player's full plate, or nil
--             (members use barsize; compact plates are scaled by Compact);
--   level   : the level shown after the name (friendly non-members on compact plates only, see
--             Level and FollowBar), or nil;
--   gap     : the name's gap above Blizzard's name position.
-- A friend's or guildmate's full plate is Blizzard's default plate plus the colour and the
-- chevron, with its own name and health bar sizes (friendsize / friendbarsize, guildsize /
-- guildbarsize), compact (set by Compact) or full. The class colour (classcolor)
-- gives other friendly players the same look as a friend, without the chevron.

local function MemberStyle()
  local r, g, b = Color("color")
  return {
    kind = "member", r = r, g = g, b = b, chevron = Flag("memberchevron"), size = Factor("textsize"), scales = true,
    gap = Core.NAME_GAP, outlinesize = Factor("memberoutlinesize"), chevsize = "chevsize",
  }
end

-- PlayerStyle is the look every friendly player outside the group shares, in the colour r, g, b: kind
-- on a full plate or kind .. "compact", its name at sizeKey and, on a full plate, its health bar at
-- barKey.
local function PlayerStyle(kind, r, g, b, sizeKey, barKey, compact, level)
  return {
    kind = compact and (kind .. "compact") or kind, r = r, g = g, b = b, chevron = false,
    size = Factor(sizeKey), scales = false, bar = not compact and Factor(barKey) or nil,
    level = level, gap = Core.NAME_GAP,
  }
end

-- RelationStyle returns the style of a friend or guildmate plate (relation "friend" or "guild"): its
-- own colour, sizes and chevron.
local function RelationStyle(relation, compact, level)
  local r, g, b = Color(relation .. "color")
  local style = PlayerStyle(relation, r, g, b, relation .. "size", relation .. "barsize", compact, level)
  style.chevron, style.chevsize = Flag(relation .. "chevron"), "chevsize"
  style.outlinesize = Factor("memberoutlinesize")
  return style
end

-- ClassStyle is the look of a friendly player's name in the class colour c ({ r, g, b }):
-- like a friend's, without the chevron.
local function ClassStyle(c, compact, level)
  return PlayerStyle("class", c[1], c[2], c[3], "othersize", "otherbarsize", compact, level)
end

-- HostileStyle is the look of a hostile unit tied to a quest: its full plate as Blizzard draws it,
-- with our name in the hostile colour at hostilesize and a single chevron
-- (hostilechevsize) in the same colour. With party (a unit tied to a party member's quest): the
-- same look in the party quest colour at partyquestsize and partyquestchevsize.
-- info (Core.UnitInfo) says what is left to do to the unit (QuestMarks.Colors): the chevron gives
-- way to the kill and / or loot icons (QuestMarks) at the same size and outline; neither known (an
-- object or event objective, an unreadable tooltip, combat): the generic quest icon (an open book);
-- the single chevron only when the icon textures cannot be loaded.
local function HostileStyle(party, info)
  local prefix = party and "partyquest" or "hostile"
  local r, g, b = Color(prefix .. "color")
  return {
    kind = party and "partyquest" or "quest", r = r, g = g, b = b, chevron = true, single = true,
    size = Factor(prefix .. "size"), scales = false, gap = Core.NAME_GAP,
    outlinesize = Factor(prefix .. "outlinesize"), chevsize = prefix .. "chevsize",
    quest = QuestMarks.Colors(party, info),
  }
end

-- NpcStyle is the look of a friendly NPC: "<name> (<level>)" in the colour c ({ r, g, b }: the
-- game's reaction colour, Core.ReactionColor), at npcsize (its height fixed: compact or not), the level always shown
-- (keeplevel; level nil: not readable, the name alone), its subtitle on a line below the name, in
-- angle brackets like the game's own ("<Maître des gryphons>"; nil: none), and, when icon is its
-- unit token (nil: no icon), the game's cursor icon for it above the name (npciconsize).
local function NpcStyle(icon, compact, level, subtitle, c)
  return {
    kind = compact and "npccompact" or "npc", r = c[1], g = c[2], b = c[3], chevron = false, icon = icon,
    size = Factor("npcsize"), scales = false, gap = compact and Core.DEFAULT_NPC_GAP or Core.NPC_FULL_GAP,
    level = level, keeplevel = true,
    subtitle = subtitle and ("<" .. subtitle .. ">") or nil, low = compact,
  }
end

P.ClassStyle = ClassStyle
P.HostileStyle = HostileStyle
P.MemberStyle = MemberStyle
P.NpcStyle = NpcStyle
P.RelationStyle = RelationStyle
