# GFS Buffs: specification

A World of Warcraft: Forever addon (Interface 16001), part of Garzak's Forever Suite. It follows the suite's [charter](../../CHARTER.md).

One button that suggests the next buff to cast. The idea comes from the addon Manners; no code, data or media of it is used here.

## The button

- An icon, the spell's name, why it is suggested and on whom, how many other suggestions wait ("+2"), the key.
- **Left click, or its key**: casts it. One click, one spell; the addon never casts by itself.
- **Right click**: that suggestion stays away for five minutes.
- **Shift + left click**: moves the button. The place is saved for the account.
- Nothing to suggest: it stays on screen and says so, or is hidden if the option is off. A click or its key does nothing.
- **In combat** it is hidden and emptied as the fight starts: the game lets an addon neither read buffs nor change a button that casts. It comes back two seconds after the fight.
- The mouse over it shows the spell's own tooltip and what each click does.

## What it suggests, in this order

1. **A buff in return**: a player out of the group who gave the player a class buff in the last two minutes, while they are in sight (target or nameplate).
2. **The pet** (hunters): Call Pet when it is not there, unless the player dismissed it, or the game answered that there is none; Revive Pet when it is dead, its body gone included.
3. **The player's own missing buffs**: the class's own families, tracking, and the buffs the class gives to others.
4. **The group's missing buffs**, party or raid.
5. **Feed Pet**, while the pet is not happy and not already eating.
6. **Renewals**: the player's buffs, then the group's, in the last tenth of their duration, two minutes at most.
7. **Players around**, out of the group, who miss a buff. Only those in sight as above: the game tells addons nothing of a player whose nameplate is off.

After a click on a stranger, they are not offered again for ten seconds: the cast may have failed (a wall, a step away), and the next one gets their turn. Strangers get the buffs set to "me and my group".

### The player's own families

One spell of each at a time. See `Classes.lua` for the list.

- *Automatic* (default): any spell of the family is fine. With none on, the last one used is suggested, else the first known of the list. Aspect of the Cheetah and of the Pack are left alone while on, but never become the usual one.
- Tracking, Shadowform and Moonkin Form: nothing until the player has used one.
- Righteous Fury: never, until chosen in the options.
- A spell chosen in the options: only that one will do.
- An aura or aspect from another paladin or hunter is not the player's own.
- A weapon enchantment, whichever it is, counts as the shaman's.

### The others' buffs

- Arcane Intellect, Power Word: Fortitude, Divine Spirit, Mark of the Wild: the player and the group. Shadow Protection and Thorns: nobody, until the options say so. Mana buffs skip warriors and rogues.
- Any rank, any caster and the version for several people count as the buff being there.
- The rank is the highest that the ally's level can receive (ten levels under the rank's own, at most).
- **Blessings**: one per paladin on each ally. An ally with any blessing from the player is fine. Else, the last one the player gave them; else by class: Might then Kings for warriors, rogues and hunters, Wisdom then Kings for the others. One already there from another paladin is skipped. The options can choose one for all.
- Skipped: dead, offline, out of sight or range, or flagged for PvP while the player is not.

### Feeding

The food is one the game says the pet eats, not a quest item: the lowest item level that is at most ten under the pet's, plain food before raw meat and fish. A food the game refused is not suggested again until the pet gains a level.

### Quiet

Nothing at all while in combat, dead, feigning, on a taxi, in a vehicle, mounted, stealthed, casting or channelling (fishing included), eating or drinking, and for a few seconds after a loading screen (5), a mount (4) or a fight (2). In a city or an inn, only a buff in return, unless the option says otherwise. A spell the game says cannot be cast now (mana, rage, form) is not suggested, except for the pet.

## Not included

- Mend Pet: Forever hides health from addons, so a hurt pet cannot be told from a healthy one.
- Consumables, group versions of the buffs, resurrection, allies' pets: planned.
- Dispels: GFS UnitFrames has them.
- Messages to other players, automatic thanks, casts without a click: ruled out by the charter (§1).

## Options

A page in the game's Settings panel (Options → AddOns → GFS Buffs), also opened by `/gfsbuffs` and by the addon's entry in the game's add-on menu by the minimap (not in combat: the game blocks it). It starts with the suite's header (CHARTER.md §3): **GFS Buffs <version>**, a separator, what the addon does, a separator. Then:

- **What to suggest**, for the account: own buffs, pet (hunters), group, returns and players around (classes with a buff for others), cities and inns.
- **This character's buffs**: a menu for each buff given to others (me and my group, me only, never; for blessings: automatic, one, never) and for each own family (automatic, never, one).
- **The button**: show it even with nothing to suggest (on by default).

Saved in `GFS_BuffsDB` (account: `own`, `group`, `gifts`, `passers`, `pet`, `cities`, `empty`, `at`) and `GFS_BuffsCharDB` (character: `own`, `others`, the choices; `last`, the spell last used of each family; `blessed`, the last blessing given to each player; `pet`, `away`, `none`, `dead`).

## Commands

- `/gfsbuffs`: opens the options.
- `/gfsbuffs status`: what it suggests now, whether it is quiet, and what it believes of the pet.
- `/gfsbuffs help` (or anything else): shows the help.

## Strings

English and French, in `GFS_Buffs/Locales.lua`. Spell and item names come from the game.

## Implementation notes

- `Classes.lua`: the buffs of each class, as data. **A spell to add or fix goes there and nowhere else.** One ID per spell: every rank has the same name.
- `Book.lua`: the spells known, by name, and their ranks. `Auras.lua`: the buffs of a unit; a hidden value makes the whole unit unknown, and nothing is suggested for it.
- `Own.lua`, `Others.lua`, `Strangers.lua`, `Pet.lua`: each finds its suggestions. `Quiet.lua`: when there are none. `Offers.lua`: the order, and "not now".
- `Prompt.lua`: the secure button. Group members and the player are cast on by unit. Someone out of the group is targeted by name in a macro, then the player's target is given back; `[help]` keeps the spell off the enemy or oneself when they are gone.
- `Core.lua`: events. The button looks twice a second out of combat, for the game has no event for a range.
