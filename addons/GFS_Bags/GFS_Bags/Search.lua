-- The search beyond the bags: what the logged-in character has in its bank, what the player's other
-- characters own and what their guilds' banks hold (Characters.lua), as list rows below the results
-- of the bags. The game's bag search does not know these items: the text is looked for in their
-- names. No game API here: unit-tested in spec/search_spec.lua. The rows are drawn in Rows.lua.
local _, ns = ...

local Search = {}
ns.Search = Search

-- Accented letters to plain ones, capitals included: Lua's lower() only knows ASCII, and "peche"
-- should find "Pêche".
local PLAIN = {}
for plain, letters in pairs({
  a = "à á â ã ä å À Á Â Ã Ä Å", c = "ç Ç", e = "è é ê ë È É Ê Ë", i = "ì í î ï Ì Í Î Ï", n = "ñ Ñ",
  o = "ò ó ô õ ö Ò Ó Ô Õ Ö", u = "ù ú û ü Ù Ú Û Ü", y = "ý ÿ Ý Ÿ", oe = "œ Œ", ae = "æ Æ", ["'"] = "’",
}) do
  for letter in letters:gmatch("%S+") do PLAIN[letter] = plain end
end

function Search.Fold(text)
  return (text:gsub("[\194-\244][\128-\191]+", PLAIN):lower())
end

-- The folded item names, kept: the same ones are looked through at every letter typed.
local folded = {}
local function FoldName(name)
  local f = folded[name]
  if not f then
    f = Search.Fold(name)
    folded[name] = f
  end
  return f
end

local MIN_LENGTH = 2 -- one letter would list nearly everything the characters own

-- text: what is typed. nameOf(itemID): the item's name, nil when the game has not loaded it yet.
-- Returns the rows of the bank, of the other characters and of the guild banks, by item name then
-- owner, and whether names were missing. A row: { itemID, name, order (the folded name), owner (its
-- name), and entry (Characters.Owned; the bank's with that place only) or guild = { name, count } }.
function Search.Elsewhere(all, guilds, currentGUID, text, nameOf)
  local wanted, names, missing = Search.Fold(text), {}, false
  if #wanted < MIN_LENGTH then return {}, {}, {}, false end
  local function matching(itemID)
    if names[itemID] == nil then
      local name = nameOf(itemID)
      if not name then missing = true end
      names[itemID] = name and FoldName(name):find(wanted, 1, true) and name or false
    end
    return names[itemID]
  end

  local function row(itemID, owner)
    return { itemID = itemID, name = names[itemID], order = FoldName(names[itemID]), owner = owner or "" }
  end

  local bank, others, guild = {}, {}, {}
  for _, entry in ipairs(ns.Characters.List(all, currentGUID)) do
    local places = entry.current and { "bank" } or ns.Characters.PLACES
    local rows = entry.current and bank or others
    local seen = {}
    for _, place in ipairs(places) do
      for itemID in pairs(entry.char[place] or {}) do
        if not seen[itemID] and matching(itemID) then
          seen[itemID] = true
          local r = row(itemID, entry.char.name)
          r.entry = ns.Characters.Owned(entry, itemID, places)
          rows[#rows + 1] = r
        end
      end
    end
  end
  for _, g in ipairs(ns.Characters.Guilds(all, guilds, currentGUID)) do
    for itemID, n in pairs(ns.Characters.GuildItems(g)) do
      if matching(itemID) then
        local r = row(itemID, g.name)
        r.guild = { name = g.name, count = n }
        guild[#guild + 1] = r
      end
    end
  end

  local function order(a, b)
    if a.order ~= b.order then return a.order < b.order end
    if a.itemID ~= b.itemID then return a.itemID < b.itemID end
    return a.owner < b.owner
  end
  table.sort(bank, order)
  table.sort(others, order)
  table.sort(guild, order)
  return bank, others, guild, missing
end
