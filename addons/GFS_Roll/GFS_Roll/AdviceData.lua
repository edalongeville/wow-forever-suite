-- The recommendation's tables (Advice.lua): what each spec values, what each class can use, where items
-- go, and what each profession uses. Written for this addon.
local _, ns = ...

-- Stat names the game uses in GetItemStats, grouped under short keys.
ns.STAT_KEYS = {
  STR = { "ITEM_MOD_STRENGTH_SHORT" },
  AGI = { "ITEM_MOD_AGILITY_SHORT" },
  STA = { "ITEM_MOD_STAMINA_SHORT" },
  INT = { "ITEM_MOD_INTELLECT_SHORT" },
  SPI = { "ITEM_MOD_SPIRIT_SHORT" },
  AP = { "ITEM_MOD_ATTACK_POWER_SHORT", "ITEM_MOD_MELEE_ATTACK_POWER_SHORT" },
  RAP = { "ITEM_MOD_RANGED_ATTACK_POWER_SHORT" },
  SP = { "ITEM_MOD_SPELL_POWER_SHORT", "ITEM_MOD_SPELL_DAMAGE_DONE_SHORT" },
  HEAL = { "ITEM_MOD_SPELL_HEALING_DONE_SHORT" },
  CRIT = { "ITEM_MOD_CRIT_RATING_SHORT", "ITEM_MOD_CRIT_MELEE_RATING_SHORT", "ITEM_MOD_CRIT_RANGED_RATING_SHORT" },
  HIT = { "ITEM_MOD_HIT_RATING_SHORT", "ITEM_MOD_HIT_MELEE_RATING_SHORT", "ITEM_MOD_HIT_RANGED_RATING_SHORT" },
  SPCRIT = { "ITEM_MOD_CRIT_SPELL_RATING_SHORT" },
  SPHIT = { "ITEM_MOD_HIT_SPELL_RATING_SHORT" },
  MP5 = { "ITEM_MOD_MANA_REGENERATION_SHORT", "ITEM_MOD_POWER_REGEN0_SHORT" },
  DEF = { "ITEM_MOD_DEFENSE_SKILL_RATING_SHORT" },
  ARMOR = { "RESISTANCE0_NAME" },
  DPS = { "ITEM_MOD_DAMAGE_PER_SECOND_SHORT" },
}

-- What each spec values, per point. DPS is a melee weapon's damage per second, RDPS a ranged
-- one's (or a wand's).
local MELEE = { STR = 1, AGI = 0.7, STA = 0.5, AP = 0.5, CRIT = 12, HIT = 10, ARMOR = 0.02, DPS = 5 }
local TANK = { STA = 1, STR = 0.6, AGI = 0.6, DEF = 1.2, ARMOR = 0.1, HIT = 4, DPS = 2 }
local HEALER = { INT = 1, SPI = 0.6, STA = 0.3, HEAL = 0.9, SP = 0.4, MP5 = 2, SPCRIT = 8, ARMOR = 0.01, RDPS = 1 }
local CASTER = { INT = 0.9, SPI = 0.5, STA = 0.5, SP = 1, SPCRIT = 10, SPHIT = 10, MP5 = 1, ARMOR = 0.01, RDPS = 3 }

ns.SPECS = {
  WARRIOR = {
    { "ARMS", MELEE },
    { "FURY", MELEE },
    { "PROTECTION", TANK },
  },
  PALADIN = {
    { "HOLY", { INT = 1, SPI = 0.4, STA = 0.3, HEAL = 0.9, SP = 0.6, MP5 = 2, SPCRIT = 10, ARMOR = 0.01 } },
    { "PROTECTION", { STA = 1, STR = 0.6, AGI = 0.5, INT = 0.4, SP = 0.5, DEF = 1.2, ARMOR = 0.1, DPS = 2 } },
    { "RETRIBUTION", { STR = 1, AGI = 0.6, STA = 0.5, INT = 0.3, AP = 0.5, CRIT = 12, HIT = 10, ARMOR = 0.02, DPS = 6 } },
  },
  HUNTER = {
    { "BEAST_MASTERY", { AGI = 1, STA = 0.4, INT = 0.3, RAP = 0.5, AP = 0.1, CRIT = 12, HIT = 12, ARMOR = 0.01, RDPS = 4, DPS = 0.5 } },
    { "MARKSMANSHIP", { AGI = 1, STA = 0.3, INT = 0.3, RAP = 0.5, AP = 0.1, CRIT = 12, HIT = 12, ARMOR = 0.01, RDPS = 5, DPS = 0.5 } },
    { "SURVIVAL", { AGI = 1, STA = 0.5, INT = 0.3, RAP = 0.5, AP = 0.2, CRIT = 12, HIT = 12, ARMOR = 0.01, RDPS = 4, DPS = 1 } },
  },
  ROGUE = {
    { "ASSASSINATION", { AGI = 1, STR = 0.5, STA = 0.4, AP = 0.5, CRIT = 12, HIT = 12, ARMOR = 0.01, DPS = 6 } },
    { "COMBAT", { AGI = 1, STR = 0.5, STA = 0.4, AP = 0.5, CRIT = 12, HIT = 12, ARMOR = 0.01, DPS = 6 } },
    { "SUBTLETY", { AGI = 1, STR = 0.5, STA = 0.4, AP = 0.5, CRIT = 12, HIT = 12, ARMOR = 0.01, DPS = 6 } },
  },
  PRIEST = {
    { "DISCIPLINE", HEALER },
    { "HOLY", HEALER },
    { "SHADOW", { INT = 0.8, SPI = 0.6, STA = 0.5, SP = 1, SPCRIT = 8, SPHIT = 10, MP5 = 1.5, ARMOR = 0.01, RDPS = 3 } },
  },
  SHAMAN = {
    { "ELEMENTAL", { INT = 1, SPI = 0.3, STA = 0.4, SP = 1, SPCRIT = 10, SPHIT = 10, MP5 = 2, ARMOR = 0.01 } },
    { "ENHANCEMENT", { STR = 1, AGI = 0.8, STA = 0.5, INT = 0.3, AP = 0.5, CRIT = 12, HIT = 10, ARMOR = 0.02, DPS = 6 } },
    { "RESTORATION", { INT = 1, SPI = 0.4, STA = 0.3, HEAL = 0.9, SP = 0.3, MP5 = 2.5, SPCRIT = 6, ARMOR = 0.01 } },
  },
  MAGE = {
    { "ARCANE", CASTER },
    { "FIRE", CASTER },
    { "FROST", CASTER },
  },
  WARLOCK = {
    { "AFFLICTION", { STA = 0.7, INT = 0.7, SPI = 0.5, SP = 1, SPCRIT = 6, SPHIT = 10, ARMOR = 0.01, RDPS = 3 } },
    { "DEMONOLOGY", { STA = 0.8, INT = 0.7, SPI = 0.5, SP = 1, SPCRIT = 6, SPHIT = 10, ARMOR = 0.01, RDPS = 3 } },
    { "DESTRUCTION", { STA = 0.6, INT = 0.7, SPI = 0.4, SP = 1, SPCRIT = 10, SPHIT = 10, ARMOR = 0.01, RDPS = 3 } },
  },
  DRUID = {
    { "BALANCE", { INT = 1, SPI = 0.5, STA = 0.4, SP = 1, SPCRIT = 10, SPHIT = 10, MP5 = 1.5, ARMOR = 0.01 } },
    { "FERAL", { AGI = 1, STR = 0.9, STA = 0.6, AP = 0.5, CRIT = 12, HIT = 10, ARMOR = 0.05, DPS = 0.2 } },
    { "RESTORATION", { INT = 1, SPI = 0.8, STA = 0.3, HEAL = 0.9, SP = 0.3, MP5 = 2, SPCRIT = 6, ARMOR = 0.01 } },
  },
}

-- Armour (item class 4) subclasses: 0 misc, 1 cloth, 2 leather, 3 mail, 4 plate, 6 shield,
-- 7 libram, 8 idol, 9 totem. A class's best armour, as { below level 40, from level 40 }.
ns.ARMOR_BEST = {
  WARRIOR = { 3, 4 }, PALADIN = { 3, 4 }, HUNTER = { 2, 3 }, SHAMAN = { 2, 3 },
  ROGUE = { 2, 2 }, DRUID = { 2, 2 }, PRIEST = { 1, 1 }, MAGE = { 1, 1 }, WARLOCK = { 1, 1 },
}
ns.ARMOR_EXTRA = { -- shields and relics
  WARRIOR = { [6] = true }, PALADIN = { [6] = true, [7] = true }, SHAMAN = { [6] = true, [9] = true },
  DRUID = { [8] = true },
}

-- Weapon (item class 2) subclasses a class can learn: 0 1H axe, 1 2H axe, 2 bow, 3 gun,
-- 4 1H mace, 5 2H mace, 6 polearm, 7 1H sword, 8 2H sword, 10 staff, 13 fist, 15 dagger,
-- 16 thrown, 18 crossbow, 19 wand.
local function Set(...)
  local t = {}
  for _, v in ipairs({ ... }) do t[v] = true end
  return t
end
ns.WEAPONS = {
  WARRIOR = Set(0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 13, 15, 16, 18),
  PALADIN = Set(0, 1, 4, 5, 6, 7, 8),
  HUNTER = Set(0, 1, 2, 3, 6, 7, 8, 10, 13, 15, 16, 18),
  ROGUE = Set(2, 3, 4, 7, 13, 15, 16, 18),
  PRIEST = Set(4, 10, 15, 19),
  SHAMAN = Set(0, 1, 4, 5, 10, 13, 15),
  MAGE = Set(7, 10, 15, 19),
  WARLOCK = Set(7, 10, 15, 19),
  DRUID = Set(4, 5, 10, 13, 15),
}
ns.DUAL_WIELD = { WARRIOR = true, ROGUE = true, HUNTER = true }

-- Where an item goes: the slots it would replace.
ns.SLOTS = {
  INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_CHEST = { 5 },
  INVTYPE_ROBE = { 5 }, INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 },
  INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 }, INVTYPE_FINGER = { 11, 12 },
  INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 }, INVTYPE_WEAPON = { 16, 17 },
  INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 }, INVTYPE_WEAPONOFFHAND = { 17 },
  INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 }, INVTYPE_RANGED = { 18 },
  INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 }, INVTYPE_RELIC = { 18 },
}

-- Professions by skill line, with their names (for clients without GetProfessions).
ns.PROFESSIONS = {
  [171] = { "Alchemy", "Alchimie" }, [164] = { "Blacksmithing", "Forge" },
  [333] = { "Enchanting", "Enchantement" }, [202] = { "Engineering", "Ingénierie" },
  [182] = { "Herbalism", "Herboristerie" }, [165] = { "Leatherworking", "Travail du cuir" },
  [186] = { "Mining", "Minage" }, [393] = { "Skinning", "Dépeçage" },
  [197] = { "Tailoring", "Couture" }, [185] = { "Cooking", "Cuisine" },
  [129] = { "First Aid", "Secourisme" }, [356] = { "Fishing", "Pêche" },
  [755] = { "Jewelcrafting", "Joaillerie" },
}
-- Trade goods (item class 7) subclasses and the professions that use them.
ns.MATERIALS = {
  [1] = { 202 }, [2] = { 202 }, [3] = { 202 }, [5] = { 197, 129 }, [6] = { 165 },
  [7] = { 164, 202, 755 }, [8] = { 185 }, [9] = { 171 }, [10] = { 171, 164, 165, 197, 333, 202 },
  [12] = { 333 }, [4] = { 755 },
}
-- Recipes (item class 9) subclasses and their profession.
ns.RECIPES = {
  [1] = 165, [2] = 197, [3] = 202, [4] = 164, [5] = 185, [6] = 171, [7] = 129, [8] = 333,
  [9] = 356, [10] = 755,
}
