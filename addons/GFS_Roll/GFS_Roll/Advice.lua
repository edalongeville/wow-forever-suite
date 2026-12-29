-- Recommendation: Need or Greed for your own character, shown as a glow on
-- the matching button of each roll window. Built from what the game tells addons about you (class, level,
-- professions, the gear you wear) and the spec you pick in the options, since
-- Forever may not give addons your talents.
--
--   * Can't use it (armour or weapon your class can't use, a lighter armour
--     type than yours): Greed. Gear above your level is judged like the rest
--     (keeping gear for later is common) and says from which level.
--   * Gear: a score for the item (each stat times what your spec values it)
--     against the score of what you wear in that slot. Better: Need.
--   * A recipe or a material for one of your professions: Need.
--   * Anything else: Greed.
--
-- The stat values are rough levelling values written for this addon, not a
-- simulation. /gfsroll advice [item] prints the working in the chat.
local _, ns = ...
local L, Try = ns.L, ns.Try
local STAT_KEYS, SPECS, SLOTS = ns.STAT_KEYS, ns.SPECS, ns.SLOTS
local ARMOR_BEST, ARMOR_EXTRA, WEAPONS, DUAL_WIELD = ns.ARMOR_BEST, ns.ARMOR_EXTRA, ns.WEAPONS, ns.DUAL_WIELD
local PROFESSIONS, MATERIALS, RECIPES = ns.PROFESSIONS, ns.MATERIALS, ns.RECIPES
local CLASS_WEAPON, CLASS_ARMOR, CLASS_TRADEGOODS, CLASS_RECIPE = 2, 4, 7, 9
local RANGED_SLOT = 18

local UPGRADE_MIN = 2 -- % better than what you wear to call it an upgrade

-- name, quality, minLevel, equipLoc, classID, subclassID (nil until the game has the item)
local function ItemFacts(link)
  local get = (C_Item and C_Item.GetItemInfo) or GetItemInfo
  local name, _, quality, _, minLevel, _, _, _, equipLoc, _, _, classID, subclassID = Try(get, link)
  if not name then return nil end
  return { name = name, quality = quality or 1, minLevel = minLevel or 0, equipLoc = equipLoc or "",
    classID = classID, subclassID = subclassID }
end

local function ItemStats(link)
  local get = (C_Item and C_Item.GetItemStats) or GetItemStats
  return Try(get, link) or {}
end

local function Stat(stats, key)
  local total = 0
  for _, name in ipairs(STAT_KEYS[key]) do total = total + (tonumber(stats[name]) or 0) end
  return total
end

-- Your professions, as a set of skill lines.
local function MyProfessions()
  local mine = {}
  if type(GetProfessions) == "function" then
    for _, index in pairs({ Try(GetProfessions) }) do
      if index then
        local skillLine = select(7, Try(GetProfessionInfo, index))
        if skillLine then mine[skillLine] = true end
      end
    end
    if next(mine) then return mine end
  end
  -- older API: the skill list, matched by name
  local count = Try(GetNumSkillLines) or 0
  for i = 1, count do
    local name = Try(GetSkillLineInfo, i)
    for id, names in pairs(PROFESSIONS) do
      if name == names[1] or name == names[2] then mine[id] = true end
    end
  end
  return mine
end

local function ProfessionName(id)
  local names = PROFESSIONS[id]
  if not names then return "?" end
  return (GetLocale and GetLocale() == "frFR") and names[2] or names[1]
end

---------------------------------------------------------------------------
-- Spec, saved per character
---------------------------------------------------------------------------
local function CharKey()
  local name, realm = UnitName("player"), (GetRealmName and GetRealmName()) or ""
  return (name or "?") .. "-" .. realm
end

function ns.MyClass()
  return select(2, UnitClass("player"))
end

-- index of your spec in SPECS[class], and whether you picked it
function ns.GetSpec()
  local specs = SPECS[ns.MyClass() or ""]
  local saved = GFS_RollDB.specs and GFS_RollDB.specs[CharKey()]
  if specs and saved and specs[saved] then return saved, true end
  return 1, false
end

function ns.SetSpec(index)
  GFS_RollDB.specs = GFS_RollDB.specs or {}
  GFS_RollDB.specs[CharKey()] = index
  ns.RefreshAdvice()
  ns.FeedRefresh()
end

function ns.SpecName(class, index)
  local spec = SPECS[class] and SPECS[class][index]
  return spec and (L["SPEC_" .. spec[1]] or spec[1]) or "?"
end

---------------------------------------------------------------------------
-- The verdict
---------------------------------------------------------------------------
local function Score(stats, weights, ranged)
  local total = 0
  for key, w in pairs(weights) do
    if key ~= "DPS" and key ~= "RDPS" then total = total + w * Stat(stats, key) end
  end
  local dps = Stat(stats, "DPS")
  total = total + dps * ((ranged and weights.RDPS or weights.DPS) or 0)
  return total
end

local function EquippedScore(slot, weights)
  local link = Try(GetInventoryItemLink, "player", slot)
  if not link then return 0, nil end
  return Score(ItemStats(link), weights, slot == RANGED_SLOT), link
end

local function CanUse(facts, class, level)
  if facts.classID == CLASS_ARMOR then
    local sub = facts.subclassID
    if sub == 0 or facts.equipLoc == "INVTYPE_CLOAK" then return true end
    if ARMOR_EXTRA[class] and ARMOR_EXTRA[class][sub] then return true end
    local best = ARMOR_BEST[class] and ARMOR_BEST[class][level >= 40 and 2 or 1]
    if not best or sub > 4 or sub > best then return false, L.ADV_CANT_WEAR end
    if sub < best then return false, L.ADV_LIGHTER end
    return true
  elseif facts.classID == CLASS_WEAPON then
    if not (WEAPONS[class] and WEAPONS[class][facts.subclassID]) then return false, L.ADV_CANT_WEAR end
    return true
  end
  return true
end

-- The score of the item and of what it would replace, for one set of stat weights. The slot it
-- replaces is the weaker of two (rings, trinkets, one-hand weapons when you can wield two), and
-- both hands for a two-hand weapon.
local function Compare(link, facts, slots, class, weights)
  local candidates = slots
  if facts.equipLoc == "INVTYPE_WEAPON" and not DUAL_WIELD[class] then candidates = { 16 } end
  local ranged = slots[1] == RANGED_SLOT
  local new = Score(ItemStats(link), weights, ranged)
  local old, oldLink
  for _, slot in ipairs(candidates) do
    local s, l = EquippedScore(slot, weights)
    if old == nil or s < old then old, oldLink = s, l end
  end
  if facts.equipLoc == "INVTYPE_2HWEAPON" then
    old = old + (EquippedScore(17, weights))
  end
  return new, old, oldLink
end

-- How much better new is than old, in %.
local function Gain(new, old)
  if old > 0 then return (new - old) / old * 100 end
  return new > 0 and 100 or 0
end

-- An upgrade for another spec of your class: its name and the gain, or nil.
local function OtherSpecUpgrade(link, facts, slots, class, specIndex)
  local bestName, bestGain
  for i, spec in ipairs(SPECS[class] or {}) do
    if i ~= specIndex then
      local new, old, oldLink = Compare(link, facts, slots, class, spec[2])
      local gain
      if oldLink or old > 0 then gain = Gain(new, old) end
      if gain and gain >= UPGRADE_MIN and (not bestGain or gain > bestGain) then
        bestName, bestGain = ns.SpecName(class, i), gain
      end
    end
  end
  return bestName, bestGain
end

-- What to pick on this item: { choice = "need" | "greed", reason = text, lines = { working } },
-- or nil while the game hasn't loaded the item yet.
function ns.Advise(link)
  if not link then return nil end
  local facts = ItemFacts(link)
  if not facts then return nil end
  local class, level = ns.MyClass(), Try(UnitLevel, "player") or 1
  local greed = function(reason, lines) return { choice = "greed", reason = reason, lines = lines or {} } end

  if facts.classID == CLASS_RECIPE then
    local prof = RECIPES[facts.subclassID]
    if prof and MyProfessions()[prof] then
      return { choice = "need", reason = L.ADV_RECIPE:format(ProfessionName(prof)), lines = {} }
    end
    return greed(L.ADV_NOT_FOR_YOU)
  end

  local slots = SLOTS[facts.equipLoc]
  if not slots then
    if facts.classID == CLASS_TRADEGOODS then
      for _, prof in ipairs(MATERIALS[facts.subclassID] or {}) do
        if MyProfessions()[prof] then
          return { choice = "need", reason = L.ADV_MATERIAL:format(ProfessionName(prof)), lines = {} }
        end
      end
    end
    return greed(L.ADV_NOT_GEAR)
  end
  if facts.quality == 0 then return greed(L.ADV_POOR) end

  -- gear for later counts: it's judged as you'll be when you can wear it (mail at 40, say)
  local later = facts.minLevel > level
  local ok, why = CanUse(facts, class, math.max(level, facts.minLevel))
  if not ok then return greed(why) end

  local specIndex = ns.GetSpec()
  local weights = SPECS[class] and SPECS[class][specIndex] and SPECS[class][specIndex][2]
  if not weights then return greed(L.ADV_NOT_FOR_YOU) end

  local new, old, oldLink = Compare(link, facts, slots, class, weights)

  local lines = {
    L.ADV_SPEC:format(ns.SpecName(class, specIndex)),
    L.ADV_SCORE_NEW:format(new),
    L.ADV_SCORE_OLD:format(old, oldLink or L.ADV_EMPTY),
  }
  if later then table.insert(lines, 1, L.ADV_LATER:format(facts.minLevel)) end
  local function need(reason, gain)
    if later then reason = reason .. " – " .. L.ADV_LEVEL:format(facts.minLevel) end
    return { choice = "need", reason = reason, lines = lines, gain = gain, later = later }
  end
  -- not for this spec: but maybe for another one of your class (worth keeping, or a second spec)
  local function notForYou(reason)
    local a = greed(reason, lines)
    local name, otherGain = OtherSpecUpgrade(link, facts, slots, class, specIndex)
    if name then
      a.other = { spec = name, gain = otherGain }
      table.insert(lines, L.ADV_OTHER_SPEC:format(name, otherGain))
    end
    return a
  end
  if not oldLink and old == 0 then
    if new > 0 then return need(L.ADV_EMPTY_SLOT) end
    return notForYou(L.ADV_NO_USEFUL_STATS)
  end
  local gain = Gain(new, old)
  if gain >= UPGRADE_MIN then return need(L.ADV_UPGRADE:format(gain), gain) end
  return notForYou(L.ADV_NO_UPGRADE:format(gain))
end
