# GFS Buffs: specification

A World of Warcraft: Forever addon (Interface 16001), part of Garzak's Forever Suite. It follows the suite's [charter](../../CHARTER.md).

One button that suggests the next buff to cast. The idea comes from the addon Manners; no code, data or media of it is used here.

## The button

- An icon; on the first line, the first name and surname of the one who gets the spell, in their class's colour (the player's own name included; the pet's); under it, smaller, the spell's name (or the item's: the pet's food, a consumable). Both shrink until they fit. Also how many other suggestions wait ("+2"), and the key.
- A gold frame with rounded corners, which lights up under the mouse; the content moves a little when pressed. The frame and the icon are grey when there is nothing to click.
- **Left click, or its key**: casts it. One click, one spell; the addon never casts by itself.
- **Right click**: that suggestion stays away for five minutes.
- **Shift + left click**: moves the button. The place is saved for the account. Until then it is **above the chat's tabs**, on the left, and follows the chat. `/gfsbuffs reset` puts it back there.
- Nothing to suggest: it stays on screen and says so, or is hidden if the option is off. A click or its key does nothing.
- **In combat** it is hidden and emptied as the fight starts: the game lets an addon neither read buffs nor change a button that casts. It comes back after the fight, its suggestions two seconds later.
- The mouse over it shows the spell's own tooltip, why it is suggested and what each click does.

## The icon beside the chat

In the bar that the suite's addons share (`Shared/ChatBar.lua`), in the top group, right under the dice of GFS Roll (order 30). Its image is the game's own for buffs, from the gamepad menu, without a square around it. A click shows or hides the button, for the account. While the button is hidden its key casts nothing, and the game's notification point shows on the icon when there is something to suggest: anything the button would suggest, players around included. No point in combat.

## What it suggests, in this order

1. **The dead**: group members, then strangers in sight, for a class that can raise them.
2. **A buff in return**: a player out of the group who gave the player a class buff in the last two minutes, while they are in sight (target or nameplate).
3. **The pet** (hunters): Call Pet when it is not there, unless the player dismissed it, or the game answered that there is none; Revive Pet when it is dead, its body gone included.
4. **The player's own missing buffs**: the class's own families, tracking, and the buffs the class gives to others.
5. **The group's missing buffs**, party or raid, with one cast for all when enough miss it.
6. **Feed Pet**, while the pet is not happy and not already eating.
7. **Consumables** the player has used before, once their effect is gone.
8. **Renewals**: the player's buffs, then the group's, in the last tenth of their duration, two minutes at most.
9. **Players around**, out of the group, who miss a buff: within about ten yards and not behind the camera, except the target. Only those with a nameplate or under the mouse: the game tells addons nothing of the others. Someone who goes out of sight stays offered, by name, for three seconds: nameplates come and go. It does not tell either who is behind a wall.

After a click on a stranger or a consumable, they are not offered again for ten seconds: the cast may have failed (a wall, a step away), and the next one gets their turn. Strangers get the buffs set to "me and my group".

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
- **Blessings**: one per paladin on each ally. An ally with any blessing from the player is fine. Else, the last one the player gave them; else by class: Might then Kings for warriors, rogues and hunters, Wisdom then Kings for the others. One already there from another paladin, in sight or not, is skipped. The options can choose one for all.
- Skipped: dead, offline, out of sight or range, or flagged for PvP while the player is not.

### One cast for several

Arcane Brilliance, Prayer of Fortitude, of Spirit and of Shadow Protection, Gift of the Wild and the Greater Blessings replace the single casts when **three people or more** in reach miss the buff, the player included, and the game says the spell can be cast, which takes its reagent in the bags. On Forever they reach the caster's whole party or raid; a Greater Blessing, everyone of the target's class there. So blessings are counted by class, and a class in which someone already has a blessing from the player keeps the single ones: the greater one would replace it. The rank is one that the lowest level among them can receive. Buffs that only end soon do not count. An option turns this off.

### The dead

Resurrection, Redemption, Ancestral Spirit and Forever's Revive, out of combat, the highest rank known. Not for those who released their spirit (the game does not tell where the body is), who are already being raised, feign death, or are out of reach. Strangers only when "the players near me" is on. Rebirth is for fights, where the button is hidden.

### Consumables

There is **no list of items**: the addon learns from the player. When they use something from their bags, out of combat, and a buff of ten minutes or more of their own appears within forty seconds (food takes its time), or the enchantment of a weapon changes, that effect is kept for the character, with what gave it. From then on it is suggested whenever it is missing and there is more of it in the bags. If several items gave the same effect (food, ranks of a scroll), the one used last comes first.

- Short buffs (most potions) are never kept. Nor are buffs from others or from the player's own spells.
- An effect that another one replaced while it had time left is forgotten: two flasks would chase each other.
- Oils, stones and poisons go to the hand they were used on. Never on a fishing pole, whose lures are not learned either.
- Food is not suggested on the move: it would be wasted.
- After three clicks without effect it is left alone until the next loading of the interface or until the effect is on: a stronger buff is there.
- No renewals: only once it is gone.

### Feeding

The food is one the game says the pet eats, not a quest item: the lowest item level that is at most ten under the pet's, plain food before raw meat and fish. A food the game refused is not suggested again until the pet gains a level.

### Quiet

Nothing at all while in combat, dead, feigning, on a taxi, in a vehicle, mounted, stealthed, casting or channelling (fishing included), eating or drinking, and for a few seconds after a loading screen (5), a mount (4) or a fight (2). In a city or an inn, only a buff in return, unless the option says otherwise. A spell the game says cannot be cast now (mana, rage, form) is not suggested, except for the pet.

## Not included

- Mend Pet: Forever hides health from addons, so a hurt pet cannot be told from a healthy one.
- Allies' pets: planned.
- Dispels: GFS UnitFrames has them.
- Messages to other players, automatic thanks, casts without a click: ruled out by the charter (§1).

## Options

A page in the game's Settings panel (Options → AddOns → GFS Buffs), also opened by `/gfsbuffs` and by the addon's entry in the game's add-on menu by the minimap (not in combat: the game blocks it). It starts with the suite's header (CHARTER.md §3): **GFS Buffs <version>**, a separator, what the addon does, a separator. Then:

- **What to suggest**, for the account: own buffs, pet (hunters), group, its versions for everyone and returns (classes with a buff for others), the dead (classes that can raise them), players around, consumables, cities and inns. The page scrolls.
- **This character's buffs**: a menu for each buff given to others (me and my group, me only, never; for blessings: automatic, one, never) and for each own family (automatic, never, one); the consumables learned, each of which can be unticked.
- **The button**: show it (the same as the icon beside the chat); show it even with nothing to suggest (on by default).

Saved in `GFS_BuffsDB` (account: `own`, `group`, `gifts`, `passers`, `pet`, `items`, `raise`, `together`, `cities`, `empty`, `shown`, `at`) and `GFS_BuffsCharDB` (character: `own`, `others`, the choices; `last`, the spell last used of each family; `blessed`, the last blessing given to each player; `pet`, `away`, `none`, `dead`; `items`, by effect, `spells`, what gave it, the last one first, and `off`).

## Commands

- `/gfsbuffs`: opens the options.
- `/gfsbuffs reset`: puts the button back above the chat.
- `/gfsbuffs status`: up to twelve strangers in sight left out, with the reason; what it suggests now, whether it is quiet, what it believes of the pet, and the consumables learned.
- `/gfsbuffs help` (or anything else): shows the help.

## Strings

English and French, in `GFS_Buffs/Locales.lua`. Spell and item names come from the game.

## Implementation notes

- `Classes.lua`: the buffs of each class, as data. **A spell to add or fix goes there and nowhere else.** One ID per spell: every rank has the same name.
- `Book.lua`: the spells known, by name, and their ranks. `Auras.lua`: the buffs of a unit; while the game hides every buff, a unit is unknown and nothing is suggested for it; one hidden buff among others is skipped. A buff without a caster is from someone out of sight, never the player's.
- `Own.lua`, `Others.lua`, `Strangers.lua`, `Raise.lua`, `Items.lua`, `Pet.lua`: each finds its suggestions. `Quiet.lua`: when there are none. `Offers.lua`: the order, and "not now".
- `BarButton.lua`: the icon beside the chat. `Prompt.lua`: the secure button, never anchored to the chat: the game would then lock the chat too in combat. Group members and the player are cast on by unit. Someone out of the group is targeted by name in a macro, then the player's target is given back; `[help]` keeps the spell off the enemy or oneself when they are gone.
- `Core.lua`: events. The button looks twice a second out of combat, for the game has no event for a range.
