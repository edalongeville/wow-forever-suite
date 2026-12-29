-- Pure logic, no WoW API: colours, size factors, fonts and the texts built from them. Every file of
-- Core/ adds its functions to the same table, ns.Core, and is unit-tested outside the game
-- (spec/nameplates_core_spec.lua).

local _, ns = ...
local finite, isUnit = ns.Ask.finite, ns.Ask.isUnit

local Core = { Locales = ns.Locales }
ns.Core = Core

-- DEFAULT_COLOR is #FF4FD8 (magenta pink), as r, g, b in 0..1.
Core.DEFAULT_COLOR = { 255 / 255, 79 / 255, 216 / 255 }
-- DEFAULT_FRIEND_COLOR is #3FA7FF (blue): friends outside the group.
Core.DEFAULT_FRIEND_COLOR = { 63 / 255, 167 / 255, 255 / 255 }
-- DEFAULT_GUILD_COLOR is #40FF40 (guild chat green): guildmates outside the group.
Core.DEFAULT_GUILD_COLOR = { 64 / 255, 255 / 255, 64 / 255 }
-- DEFAULT_HOSTILE_COLOR is #FFFF00 (yellow): hostile units tied to one of the player's quests.
Core.DEFAULT_HOSTILE_COLOR = { 255 / 255, 255 / 255, 0 / 255 }
-- ENEMY_COLOR is #FF2020 (the game's own RED_FONT_COLOR): the name of a hostile unit, player or NPC.
Core.ENEMY_COLOR = { 1, 32 / 255, 32 / 255 }
-- DEFAULT_PARTYQUEST_COLOR is #FFFFFF (white): hostile units tied to a party member's quest.
Core.DEFAULT_PARTYQUEST_COLOR = { 1, 1, 1 }
-- DEFAULT_FOCUS_COLOR is #FF8000 (orange): the marker of the focus's target.
Core.DEFAULT_FOCUS_COLOR = { 1, 128 / 255, 0 }

-- ParseColor parses "#RRGGBB" or "RRGGBB" (hex digits, any case, surrounding spaces ignored)
-- and returns r, g, b in 0..1, or nil for anything else.
function Core.ParseColor(s)
  if type(s) ~= "string" then
    return nil
  end
  local hex = s:match("^%s*#?(%x%x%x%x%x%x)%s*$")
  if not hex then
    return nil
  end
  return tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255
end

local function byte(v)
  if type(v) ~= "number" or v ~= v then
    v = 0
  end
  local n = math.floor(v * 255 + 0.5)
  if n < 0 then
    n = 0
  elseif n > 255 then
    n = 255
  end
  return n
end

-- FormatColor returns "#RRGGBB" (upper case) for r, g, b in 0..1 (clamped; non-numbers count
-- as 0).
function Core.FormatColor(r, g, b)
  return string.format("#%02X%02X%02X", byte(r), byte(g), byte(b))
end

-- ValidColor is true for a table { r, g, b } of numbers in 0..1.
function Core.ValidColor(c)
  return type(c) == "table" and isUnit(c[1]) and isUnit(c[2]) and isUnit(c[3])
end

-- Size factors of the chevron and of the name text: 1 (default) to 3, except the chevron sizes
-- (chevsize, and hostilechevsize / partyquestchevsize for the single chevron of the hostiles),
-- which go up to 5, and the health bars (barsize, friendbarsize, guildbarsize, otherbarsize), which go from 0.5 to 1.5.
Core.MIN_FACTOR = 1
-- The outline thicknesses start at 0: no outline. npciconalpha is the service NPC icon's opacity:
-- 0.1 (faint, never invisible) to 1 (opaque). A kind's own limits and default are in Core.SETTINGS;
-- DEFAULT_FACTOR also stays the "no scaling" value the plates compare against.
Core.DEFAULT_MAX_FACTOR = 3
Core.DEFAULT_FACTOR = 1

-- setting returns the Core.SETTINGS entry of key (below, with the settings), or an empty table.
local function setting(key)
  return Core.BY_KEY[key] or {}
end

-- DefaultFactor is the default of a factor kind: its setting's, else DEFAULT_FACTOR.
function Core.DefaultFactor(kind)
  local s = setting(kind)
  return s.kind == "factor" and s.default or Core.DEFAULT_FACTOR
end

-- MaxFactor is the largest accepted value of a factor kind (3 for every other or nil kind).
function Core.MaxFactor(kind)
  return setting(kind).max or Core.DEFAULT_MAX_FACTOR
end

-- MinFactor is the smallest accepted value of a factor kind (MIN_FACTOR for every other or nil kind).
function Core.MinFactor(kind)
  return setting(kind).min or Core.MIN_FACTOR
end

-- ValidFactor is true for a finite number from MinFactor(kind) to MaxFactor(kind).
function Core.ValidFactor(v, kind)
  return type(v) == "number" and v == v and v >= Core.MinFactor(kind) and v <= Core.MaxFactor(kind)
end

-- ParseFactor parses a decimal number such as "1", "3" or "1.25" (surrounding spaces ignored)
-- and returns it when it is within MinFactor(kind)..MaxFactor(kind). Anything else (text, empty, hex,
-- exponent, out of range) returns nil: there is no clamping.
function Core.ParseFactor(s, kind)
  if type(s) ~= "string" then
    return nil
  end
  local text = s:match("^%s*(%d+%.?%d*)%s*$")
  local n = text and tonumber(text)
  if Core.ValidFactor(n, kind) then
    return n
  end
  return nil
end

-- SnapFactor rounds a slider value to the 0.05 step and returns it when it is a valid factor,
-- else nil (so float noise such as 1.2000000001 is saved as 1.2).
function Core.SnapFactor(v, kind)
  if type(v) ~= "number" or v ~= v then
    return nil
  end
  local snapped = math.floor(v * 20 + 0.5) / 20
  if Core.ValidFactor(snapped, kind) then
    return snapped
  end
  return nil
end

-- Name gaps: how far up (positive) or down (negative) our name label sits from where Blizzard
-- puts its name above the health bar, in whole UI points (the parent's units, not scaled by the
-- text size). None is a setting: NAME_GAP for players and attackable units; for friendly NPCs,
-- DEFAULT_NPC_GAP on compact plates (the name sits in the faded health bar's place, and the plate
-- is placed well above the model), NPC_FULL_GAP on full ones. NO_GAP is the layout without a gap.
Core.NO_GAP = 0
Core.NAME_GAP = 5
Core.NPC_FULL_GAP = 5
Core.DEFAULT_NPC_GAP = -20

-- NameOffset returns the y offset of our name label's anchor, in its own frame's units (the
-- frame is scaled by size): gap / size, gap in the parent's units. A gap that is not a finite
-- number counts as 0, a size that is not a positive finite number as 1.
function Core.NameOffset(gap, size)
  if not finite(gap) then
    gap = 0
  end
  if not finite(size) or size <= 0 then
    size = 1
  end
  return gap / size
end

-- FONTS are the fonts offered for the addon's own name labels, in menu order: key (saved in
-- db.font and used by /gfsnameplates font), label, and the name of a global font object of the client
-- (nil for "default": Blizzard's own name font, as before). Font objects, not file paths, so
-- the client's alphabet fallbacks (Cyrillic, Korean, Chinese) stay on our label.
Core.DEFAULT_FONT = "outline"
Core.FONTS = {
  { key = "default", label = "Blizzard's name font" },
  { key = "outline", label = "System (outline)", object = "SystemFont_Outline" },
  { key = "chat", label = "Chat", object = "ChatFontNormal" },
  { key = "large", label = "Large", object = "GameFontNormalLarge" },
  { key = "game13", label = "Game 13 (outline)", object = "Game13Font_o1" },
}

-- FindFont returns the FONTS entry of key, or nil.
function Core.FindFont(key)
  if type(key) == "string" then
    for _, f in ipairs(Core.FONTS) do
      if f.key == key then
        return f
      end
    end
  end
  return nil
end

-- ValidFont is true for the key of one of FONTS.
function Core.ValidFont(key)
  return Core.FindFont(key) ~= nil
end

-- ParseFont returns the key typed by the player (case and surrounding spaces ignored) when it
-- is one of FONTS, else nil.
function Core.ParseFont(s)
  if type(s) ~= "string" then
    return nil
  end
  local key = s:match("^%s*(%S+)%s*$")
  key = key and key:lower()
  return Core.ValidFont(key) and key or nil
end

-- NextFont returns the key after key in FONTS (the first after the last or an unknown key).
function Core.NextFont(key)
  for i, f in ipairs(Core.FONTS) do
    if f.key == key then
      return Core.FONTS[i % #Core.FONTS + 1].key
    end
  end
  return Core.FONTS[1].key
end

-- CLIENT_LOCALES lists every locale GetLocale() can return on the game client; each one has
-- texts in Locales.
Core.CLIENT_LOCALES = {
  "enUS", "enGB", "frFR", "deDE", "esES", "esMX", "itIT", "ptBR", "ruRU", "koKR", "zhCN", "zhTW",
}

-- Translate returns the text of key in locale, else its English text, else key itself. It
-- never errors, whatever locale and key are.
function Core.Translate(locale, key)
  local set = type(locale) == "string" and Core.Locales[locale] or nil
  local text = set and set[key]
  if type(text) ~= "string" then
    text = Core.Locales.enUS[key]
  end
  if type(text) ~= "string" then
    return tostring(key)
  end
  return text
end

-- ParseOnOff parses "on" or "off" (any case, surrounding spaces ignored) and returns true or
-- false; anything else returns nil.
function Core.ParseOnOff(s)
  if type(s) ~= "string" then
    return nil
  end
  local word = s:match("^%s*(%a+)%s*$")
  word = word and word:lower()
  if word == "on" then
    return true
  elseif word == "off" then
    return false
  end
  return nil
end

-- NameWithLevel returns "<name> (<level>)" for a level of 1 or more, "<name> (??)" for -1 or
-- less (unknown to the client), and name alone for anything else (nil, non-number, NaN, 0,
-- fraction: not readable). A name that is not a non-empty string is returned as it is.
-- secret: name is a secret value, which may be formatted but not compared.
function Core.NameWithLevel(name, level, secret)
  if type(name) ~= "string" or (not secret and name == "") or not finite(level) or level ~= math.floor(level) then
    return name
  end
  if level >= 1 then
    return string.format("%s (%d)", name, level)
  elseif level <= -1 then
    return name .. " (??)"
  end
  return name
end

-- BarOffsets returns the anchor offsets (x of the left anchor, x of the right anchor, y of both)
-- that make Blizzard's health bar f times its size about its centre, its bottom where Blizzard
-- put it. Blizzard stretches the bar between the left and right top corners of the cast bar
-- container (y = spacing), so SetScale alone only made it taller: width is the content width
-- (nameplate width minus both insets, the parent's units), scale the bar's own scale before
-- ours. Offsets are in the bar's own units once its scale is scale x f, hence the division.
-- nil for invalid input.
function Core.BarOffsets(width, spacing, scale, f)
  if not finite(width) or width <= 0 or not finite(spacing) or not finite(scale) or scale <= 0
    or not finite(f) or f <= 0 then
    return nil
  end
  local s = scale * f
  local dx = width * (f - 1) / 2
  return -dx / s, dx / s, spacing / f
end
