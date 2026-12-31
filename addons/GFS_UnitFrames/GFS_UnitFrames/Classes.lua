-- What each class can do for its allies: the only place to edit when a spell changes. Spell IDs
-- are Forever's (build 1.60.1); names, ranks and icons are read from the game.
--
-- dispels: the clicks of the dispel button.
--   spells: spell IDs, the best first; the first one known is used.
--   types: the debuff types of that click, when the class has a second one. Without types, it is
--     every other debuff that the game says the player can remove.
--   pet: the spell belongs to the pet, for which the game says nothing: types is then required.
--
-- buffs: the buff slots, at most three. A slot holds buffs of which an ally needs one at a time.
--   key: names the slot in the saved variables. title: the key of its title in Locales.lua.
--   buffs: key, ids (every rank), group (the versions that cover a group or a class: they count as
--     the buff being there).
--   wanted: the buff everyone gets until the player chooses otherwise; without it the slot starts
--     empty. manaOnly: not for the classes without mana.
--   needed: every ally should have one of the slot's buffs, so choosing none still blinks.
--   onSelf: cast on the player, it covers the group around.
--   own: the slot is on the player's frames only.
--   anyOf: any of the slot's buffs, cast by the player, counts as the buff being there; the slot shows
--     the one that is. Until wanted is known, the first known one is wanted.
--
-- underBars: the game shows something under the player's bars (pet, totems, mana in a form): the slots
--   of the player's own frame stay around the portrait.
--
-- focus: the buff kept on one ally at a time, watched on the focus frame. ids: every rank.
local _, ns = ...

ns.Classes = {
  PALADIN = {
    dispels = { left = { spells = { 4987, 1152 } } }, -- Cleanse, Purify
    buffs = {
      -- one per paladin. Salvation, Light and Sanctuary are gone from Forever.
      { key = "blessing", title = "BLESSING", needed = true, buffs = {
        { key = "might", ids = { 19740, 19834, 19835, 19836, 19837, 19838, 25291 }, group = { 25782, 25916 } },
        { key = "wisdom", ids = { 19742, 19850, 19852, 19853, 19854, 25290 }, group = { 25894, 25918 } },
        { key = "kings", ids = { 20217 }, group = { 25898 } },
      } },
    },
    focus = { ids = { 1328548 } }, -- Oath of Light, a talent
  },

  PRIEST = {
    dispels = {
      left = { spells = { 988, 527 } }, -- Dispel Magic
      right = { spells = { 552, 528 }, types = { Disease = true } }, -- Abolish, Cure Disease
    },
    buffs = {
      { key = "fortitude", wanted = "fortitude", buffs = {
        { key = "fortitude", ids = { 1243, 1244, 1245, 2791, 10937, 10938 }, group = { 21562, 21564 } },
      } },
      { key = "spirit", wanted = "spirit", manaOnly = true, buffs = {
        { key = "spirit", ids = { 14752, 14818, 14819, 27841 }, group = { 27681 } },
      } },
      { key = "shadow", buffs = { -- Shadow Protection
        { key = "shadow", ids = { 976, 10957, 10958 }, group = { 27683 } },
      } },
    },
  },

  DRUID = {
    underBars = true,
    dispels = {
      left = { spells = { 2782 } }, -- Remove Curse
      right = { spells = { 2893, 8946 }, types = { Poison = true } }, -- Abolish, Cure Poison
    },
    buffs = {
      { key = "mark", wanted = "mark", buffs = { -- Mark, Gift of the Wild
        { key = "mark", ids = { 1126, 5232, 6756, 5234, 8907, 9884, 9885 }, group = { 21849, 21850 } },
      } },
      { key = "thorns", buffs = {
        { key = "thorns", ids = { 467, 782, 1075, 8914, 9756, 9910 } },
      } },
    },
  },

  SHAMAN = {
    underBars = true,
    dispels = {
      left = { spells = { 526 } }, -- Cure Poison
      right = { spells = { 2870 }, types = { Disease = true } }, -- Cure Disease
    },
    buffs = {
      { key = "water", buffs = {
        { key = "breathing", ids = { 131 } }, -- Water Breathing
        { key = "walking", ids = { 546 } }, -- Water Walking
      } },
    },
  },

  MAGE = {
    dispels = { left = { spells = { 475 } } }, -- Remove Lesser Curse
    buffs = {
      { key = "intellect", wanted = "intellect", manaOnly = true, buffs = {
        { key = "intellect", ids = { 1459, 1460, 1461, 10156, 10157 }, group = { 23028 } },
      } },
      { key = "magic", buffs = { -- one replaces the other
        { key = "amplify", ids = { 1008, 8455, 10169, 10170 } },
        { key = "dampen", ids = { 604, 8450, 8451, 10173, 10174 } },
      } },
    },
  },

  WARLOCK = {
    underBars = true,
    dispels = { -- the felhunter's Devour Magic
      left = { spells = { 19736, 19734, 19731, 19505 }, types = { Magic = true }, pet = true },
    },
    buffs = {
      { key = "warlock", buffs = {
        { key = "breath", ids = { 5697 } }, -- Unending Breath
        { key = "invisibility", ids = { 132, 2970, 11743 } }, -- Detect Invisibility
      } },
    },
  },

  WARRIOR = {
    buffs = {
      { key = "shout", wanted = "shout", buffs = { -- Battle Shout
        { key = "shout", ids = { 6673, 5242, 6192, 11549, 11550, 11551, 25289 }, onSelf = true },
      } },
    },
  },

  HUNTER = {
    underBars = true,
    buffs = {
      -- one at a time. First, and known long before the aura below: it never changes place.
      { key = "aspect", title = "ASPECT", own = true, anyOf = true, wanted = "hawk", buffs = {
        { key = "hawk", ids = { 13165, 14318, 14319, 14320, 14321, 14322, 25296 }, onSelf = true },
        { key = "monkey", ids = { 13163 }, onSelf = true },
        { key = "beast", ids = { 13161, 1299445, 1299446, 1299447 }, onSelf = true },
        { key = "cheetah", ids = { 5118 }, onSelf = true },
        { key = "pack", ids = { 13159 }, onSelf = true },
        { key = "wild", ids = { 20043, 20190 }, onSelf = true },
      } },
      { key = "trueshot", wanted = "trueshot", buffs = { -- Trueshot Aura
        { key = "trueshot", ids = { 1299346, 1299348, 19506, 20905, 20906 }, onSelf = true },
      } },
    },
  },

  ROGUE = {}, -- nothing to cast on an ally
}

-- The debuff types each dispel removes, for the alert sound: one line per spell of the dispels above.
-- Forever's new types are not here: the addon notes them when the game says they can be removed.
ns.CURES = {
  [4987] = { "Magic", "Poison", "Disease" }, [1152] = { "Poison", "Disease" },
  [988] = { "Magic" }, [527] = { "Magic" }, [552] = { "Disease" }, [528] = { "Disease" },
  [2782] = { "Curse" }, [2893] = { "Poison" }, [8946] = { "Poison" },
  [526] = { "Poison" }, [2870] = { "Disease" },
  [475] = { "Curse" },
  [19736] = { "Magic" }, [19734] = { "Magic" }, [19731] = { "Magic" }, [19505] = { "Magic" },
}

ns.NO_MANA = { WARRIOR = true, ROGUE = true }

-- Spells that heal an ally or hurt an enemy: the game does not call them helpful. One rank of each,
-- the others have the same name.
ns.HEAL_OR_HARM = { 20473, 402174 } -- Holy Shock, Penance

-- Helpful spells with a range that only work on the player's own pet, one rank of each.
ns.PET_ONLY = { 136, 982, 2641, 6991, 755 } -- Mend, Revive, Dismiss, Feed Pet; Health Funnel
