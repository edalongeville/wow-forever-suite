-- Friendly NPCs: the game's service cursor for them, their subtitle and their name's colour.

local _, ns = ...
local Core = ns.Core
local call, finite, isSecret, isUnit = ns.Ask.call, ns.Ask.finite, ns.Ask.isSecret, ns.Ask.isUnit

-- ---------------------------------------------------------------------------------------
-- Service NPCs: friendly NPCs the game shows a service cursor for (flight master, innkeeper,
-- vendor, repairer, trainer, quest giver...) get that icon above their name.
--
-- The client tells it itself: SetUnitCursorTexture(texture, unit, style, includeLowPriority,
-- preferGamepadIcon) puts on texture the icon of the cursor the game shows over unit and returns
-- true, or false when it shows none (UnitDocumentation.lua of the Forever client 1.60.1, build
-- 71139; Blizzard_NamePlates.lua draws the gamepad soft target's icon with it, with
-- preferGamepadIcon true). The addon does not know the role behind the icon, only that there is
-- one: the client picks the picture (an NPC with two services shows one, the game's choice).

-- Skipped cursors give no icon. Generic ones: the game shows them over NPCs that offer no service
-- (seen in game: a guard got the gauntlet, the interact cursor, from the
-- low-priority call). Quest ones ("?" and "!", seen in game too): the quest giver already has the
-- game's own quest mark, so the icon would double it. A cursor whose texture or atlas name
-- contains one of these words (any case) gives no icon. The exact names were not seen yet:
-- /gfsnameplates debug prints them.
Core.GENERIC_CURSORS = { "interact", "speak", "point", "quest" }

-- CursorName returns the names tex was painted with, lowercased: every readable string that
-- tex:GetTexture() and tex:GetAtlas() return, joined by spaces ("" when none). Seen in game:
-- GetTexture printed "Cursor Crosshair_UnableTaxi_64" for a flight master.
function Core.CursorName(api, tex)
  local parts = {}
  for _, method in ipairs({ "GetTexture", "GetAtlas" }) do
    local okField, fn = pcall(function() return tex[method] end)
    if okField and type(fn) == "function" then
      local res = { pcall(fn, tex) }
      if res[1] then
        for i = 2, #res do
          local v = res[i]
          if type(v) == "string" and not isSecret(api, v) then
            parts[#parts + 1] = v:lower()
          end
        end
      end
    end
  end
  return table.concat(parts, " ")
end

-- GenericCursor is true when the cursor name (see CursorName) contains a GENERIC_CURSORS word.
function Core.GenericCursor(name)
  if type(name) ~= "string" then
    return false
  end
  name = name:lower()
  for _, word in ipairs(Core.GENERIC_CURSORS) do
    if name:find(word, 1, true) then
      return true
    end
  end
  return false
end

-- AskCursor calls api.SetUnitCursorTexture(tex, unit, nil, lowPriority, true) under pcall and
-- returns whether the answer was an exact, non-secret true, and the cursor name it painted.
function Core.AskCursor(api, tex, unit, lowPriority)
  local ok, has = pcall(api.SetUnitCursorTexture, tex, unit, nil, lowPriority, true)
  if not ok or isSecret(api, has) or has ~= true then
    return false, ""
  end
  return true, Core.CursorName(api, tex)
end

-- ColorCursor turns the grey "unable" cursor tex was painted with into its coloured version. Seen
-- in game: out of interaction range the game gives the unable cursor
-- ("Crosshair_UnableTaxi_64", grey), in range the coloured one, and a plate keeps the one it got
-- when drawn. For every name GetAtlas or GetTexture returns that contains "unable" (any case),
-- the same name without that word is tried: as an atlas when api.GetAtlasInfo knows it, else as a
-- texture path when the name is one. It also calls tex:SetDesaturated(false), in case the game
-- greys the picture that way. It returns the name put on tex, or nil when nothing was swapped.
-- Not verified in game yet: which of these the client needs.
local UNABLE = "[Uu][Nn][Aa][Bb][Ll][Ee]"

function Core.ColorCursor(api, tex)
  if type(tex) ~= "table" then
    return nil
  end
  local function method(name)
    local ok, fn = pcall(function() return tex[name] end)
    return ok and type(fn) == "function" and fn or nil
  end
  local desaturate = method("SetDesaturated")
  if desaturate then
    pcall(desaturate, tex, false)
  end
  local names = {}
  for _, getter in ipairs({ "GetAtlas", "GetTexture" }) do
    local fn = method(getter)
    if fn then
      local res = { pcall(fn, tex) }
      if res[1] then
        for i = 2, #res do
          local v = res[i]
          if type(v) == "string" and not isSecret(api, v) and v:find(UNABLE) then
            names[#names + 1] = v
          end
        end
      end
    end
  end
  local getInfo = type(api) == "table" and type(api.GetAtlasInfo) == "function" and api.GetAtlasInfo or nil
  local setAtlas, setTexture = method("SetAtlas"), method("SetTexture")
  for _, unable in ipairs(names) do
    local colored = unable:gsub(UNABLE, "")
    -- "Cursor Crosshair_UnableTaxi_64" was printed: try the whole string and its last word.
    local candidates = { colored }
    local last = colored:match("(%S+)$")
    if last and last ~= colored then
      candidates[#candidates + 1] = last
    end
    for _, name in ipairs(candidates) do
      if setAtlas and getInfo then
        local ok, info = pcall(getInfo, name)
        if ok and type(info) == "table" and not isSecret(api, info) then
          local done, loaded = pcall(setAtlas, tex, name)
          if done and loaded ~= false then
            return name
          end
        end
      end
      if setTexture and name:find("[/\\]") then
        local done, loaded = pcall(setTexture, tex, name)
        if done and loaded ~= false then
          return name
        end
      end
    end
  end
  return nil
end

-- CursorIcon puts on tex the icon of the game's cursor for unit and returns true; false when unit
-- has none, only a generic one (GenericCursor), or it cannot be asked (missing function, error,
-- secret value, any answer but true). It asks api.SetUnitCursorTexture(tex, unit, nil, nil, true)
-- first, as Blizzard's nameplates do (default style, the gamepad icon), then again with
-- includeLowPriority true: seen in game, a flight master out of interaction range
-- answers false the first way and true the second, with the "unable" taxi cursor
-- (Crosshair_UnableTaxi_64). Blizzard never needs it: its soft target is always in range.
function Core.CursorIcon(api, tex, unit)
  if type(api) ~= "table" or type(api.SetUnitCursorTexture) ~= "function" or tex == nil or type(unit) ~= "string"
    or unit == "" or isSecret(api, unit) then
    return false
  end
  for _, lowPriority in ipairs({ false, true }) do
    local has, name = Core.AskCursor(api, tex, unit, lowPriority or nil)
    if has and not Core.GenericCursor(name) then
      Core.ColorCursor(api, tex)
      return true
    end
  end
  return false
end

-- TooltipSubtitle returns the second line of unit's tooltip (api.GetTooltipUnit(unit), i.e.
-- C_TooltipInfo.GetUnit: { lines = { { leftText = name }, { leftText = subtitle or level } } }),
-- or nil when it cannot be read (missing function, error, secret value, not a string).
function Core.TooltipSubtitle(api, unit)
  if type(api) ~= "table" or type(unit) ~= "string" or unit == "" or isSecret(api, unit) then
    return nil
  end
  local data = call(api, "GetTooltipUnit", unit)
  if type(data) ~= "table" then
    return nil
  end
  local ok, text = pcall(function() return data.lines[2].leftText end)
  if not ok or isSecret(api, text) or type(text) ~= "string" or text == "" then
    return nil
  end
  return text
end

-- DEFAULT_NPC_COLOR is the friendly NPCs' name colour when the client gives none (a plain
-- green, close to the game's own friendly name colour).
Core.DEFAULT_NPC_COLOR = { 0.1, 1, 0.1 }

-- PET_COLOR replaces the pure blue the client gives friendly units controlled by a player (pets,
-- demons, guardians), which cannot be read on a dark ground: a light blue, apart from the friends'
-- colour and from the shaman's and mage's class colours.
Core.PET_COLOR = { 0.6, 0.7, 1 }

-- ReactionColor returns the colour the client gives unit for selection (api.UnitSelectionColor:
-- green for friendly, yellow for neutral), as r, g, b in 0..1, or nil when it cannot be read
-- (missing function, error, secret value, not a colour). The client's pure blue becomes PET_COLOR.
function Core.ReactionColor(api, unit)
  if type(api) ~= "table" or type(api.UnitSelectionColor) ~= "function" or type(unit) ~= "string" or unit == ""
    or isSecret(api, unit) then
    return nil
  end
  local ok, r, g, b = pcall(api.UnitSelectionColor, unit)
  if not ok or isSecret(api, r) or isSecret(api, g) or isSecret(api, b) or not isUnit(r) or not isUnit(g)
    or not isUnit(b) then
    return nil
  end
  if b > 0.5 and r < 0.2 and g < 0.2 then
    return unpack(Core.PET_COLOR)
  end
  return r, g, b
end

-- SubtitleLine returns the tooltip's second line (see TooltipSubtitle) when it is an NPC's
-- subtitle ("Maître des gryphons"), or nil when it is the level line an NPC without a subtitle
-- has there instead ("Level 12 Humanoid", "Niveau ?? Élite"): a line holding the NPC's level as a
-- number of its own, or "??", is the level line. level is the NPC's level (Core.UnitLevel), or nil.
function Core.SubtitleLine(text, level)
  if type(text) ~= "string" or text == "" then
    return nil
  end
  if text:find("??", 1, true) then
    return nil
  end
  if finite(level) and level >= 1 and text:find("%f[%d]" .. string.format("%d", level) .. "%f[%D]") then
    return nil
  end
  return text
end

-- ServiceLookup tells whether the game shows a service cursor for the NPC unit (CursorIcon, on
-- the hidden probe texture api.GetCursorProbe() returns, so that the answer is known before the
-- plate is drawn). It returns true or false and the source:
--   "cursor"  : the client has a cursor icon for unit;
--   "none"    : it has none (also on an error or a secret value);
--   "missing" : no SetUnitCursorTexture or no probe texture on this client.
function Core.ServiceLookup(api, unit)
  if type(api) ~= "table" or type(api.SetUnitCursorTexture) ~= "function" then
    return false, "missing"
  end
  local probe = call(api, "GetCursorProbe")
  if probe == nil then
    return false, "missing"
  end
  if Core.CursorIcon(api, probe, unit) then
    return true, "cursor"
  end
  return false, "none"
end
