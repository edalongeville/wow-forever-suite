-- The buffs of each class: the only place to edit when a spell changes.
--
-- One spell ID per buff is enough: names, ranks and icons are read from the game, and every rank has
-- the same name.
--
-- own: what the player keeps on, one spell of each family at a time.
--   key: names the family in the saved variables; its title in Locales.lua is OWN_<KEY>.
--   spells: { key, id }, the one suggested first while the player has never used any at the top.
--     travel: never remembered as the player's usual one.
--   learned: nothing is suggested until the player has used one.
--   off: nothing is suggested until the player asks for it in the options.
--   kind: "weapon" for an enchantment of the main hand, "tracking" for the minimap's; else an aura.
--
-- others: what the class puts on its allies, itself included.
--   buffs: { key, id, group }, group being the version for several people: it counts as the buff, and is
--     suggested when enough of them miss it.
--   manaOnly: not for the classes without mana. off: nobody until the player asks for it.
--   blessing: one per paladin on each ally, chosen by class (ns.BLESSINGS).
local _, ns = ...

-- The player's.
function ns.Class()
  local _, class = ns.Read(UnitClass, "player")
  return ns.Classes[class or ""] or {}
end

ns.Classes = {
  MAGE = {
    own = {
      { key = "armor", spells = { { "ice", 7302 }, { "frost", 168 }, { "mage", 6117 } } },
    },
    others = {
      { key = "intellect", manaOnly = true, buffs = { { "intellect", 1459, 23028 } } },
    },
  },
  PRIEST = {
    own = {
      { key = "innerfire", spells = { { "innerfire", 588 } } },
      { key = "form", learned = true, spells = { { "shadowform", 15473 } } },
    },
    others = {
      { key = "fortitude", buffs = { { "fortitude", 1243, 21562 } } },
      { key = "spirit", manaOnly = true, buffs = { { "spirit", 14752, 27681 } } },
      { key = "shadow", off = true, buffs = { { "shadow", 976, 27683 } } },
    },
  },
  DRUID = {
    own = {
      { key = "omen", spells = { { "omen", 16864 } } },
      { key = "form", learned = true, spells = { { "moonkin", 24858 } } },
    },
    others = {
      { key = "mark", buffs = { { "mark", 1126, 21849 } } },
      { key = "thorns", off = true, buffs = { { "thorns", 467 } } },
    },
  },
  PALADIN = {
    own = {
      { key = "aura", spells = {
        { "devotion", 465 }, { "retribution", 7294 }, { "concentration", 19746 }, { "shadow", 19876 },
        { "frost", 19888 }, { "fire", 19891 }, { "sanctity", 20218 },
      } },
      { key = "fury", off = true, spells = { { "fury", 25780 } } },
    },
    others = {
      { key = "blessing", blessing = true, buffs = {
        { "might", 19740, 25782 }, { "wisdom", 19742, 25894 }, { "kings", 20217, 25898 },
      } },
    },
  },
  WARLOCK = {
    own = {
      { key = "armor", spells = { { "demonarmor", 706 }, { "demonskin", 687 } } },
    },
  },
  WARRIOR = {
    own = {
      { key = "shout", spells = { { "shout", 6673 } } },
    },
  },
  HUNTER = {
    own = {
      { key = "aspect", spells = {
        { "hawk", 13165 }, { "monkey", 13163 }, { "beast", 13161 }, { "wild", 20043 },
        { "cheetah", 5118, travel = true }, { "pack", 13159, travel = true },
      } },
      { key = "trueshot", spells = { { "trueshot", 19506 } } },
    },
  },
  SHAMAN = {
    own = {
      { key = "shield", spells = { { "lightning", 324 }, { "water", 408510 } } },
      { key = "weapon", kind = "weapon", spells = {
        { "rockbiter", 8017 }, { "flametongue", 8024 }, { "frostbrand", 8033 }, { "windfury", 8232 },
      } },
    },
  },
  ROGUE = {}, -- poisons are items: Items.lua
}

-- Every class and race may have some of these.
ns.TRACKING = { key = "tracking", kind = "tracking", learned = true, spells = {
  { "herbs", 2383 }, { "minerals", 2580 }, { "treasure", 2481 }, { "beasts", 1494 },
  { "humanoids", 19883 }, { "undead", 19884 }, { "hidden", 19885 }, { "elementals", 19880 },
  { "demons", 19878 }, { "giants", 19882 }, { "dragonkin", 19879 }, { "druid", 5225 },
} }

ns.NO_MANA = { WARRIOR = true, ROGUE = true }

-- The blessings by class, the best first.
ns.BLESSINGS = {
  WARRIOR = { "might", "kings" }, ROGUE = { "might", "kings" },
  HUNTER = { "might", "kings", "wisdom" },
}
ns.BLESSINGS_ELSE = { "wisdom", "kings" }

-- Bringing back the dead, out of combat and without a cooldown.
ns.RAISE = { PRIEST = 2006, PALADIN = 7328, SHAMAN = 2008, DRUID = 437138 }

ns.PET = { call = 883, revive = 982, dismiss = 2641, feed = 6991, fed = 1539 }
ns.FOOD, ns.DRINK = 433, 430
