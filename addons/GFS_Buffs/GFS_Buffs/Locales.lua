-- Strings shown in game. English is the base and the fallback for every other client language.
-- Every language has the same keys as English (the tests check it).
local _, ns = ...

local L = setmetatable({}, { __index = function(_, k) return k end })
ns.L = L

local enUS = {
  OPT_INTRO = "One button that suggests the next buff to cast: on you, your pet, your group, or the players "
    .. "around. You click, or press its key, and it is cast.",
  OPT_UNAVAILABLE = "The options page could not be opened.",
  OPT_COMBAT = "The options cannot be opened in combat.",
  OPT_WHAT = "What to suggest",
  OPT_OWN = "My own missing buffs",
  OPT_PET = "My pet: call it, revive it, feed it",
  OPT_GROUP = "The buffs my group is missing",
  OPT_GIFTS = "A buff in return for a player who gives me one",
  OPT_PASSERS = "The players around me, if their nameplate shows",
  OPT_CITIES = "In cities and inns too (a buff in return always is)",
  OPT_SPELLS = "This character's buffs",
  OPT_BUTTON = "The button",
  OPT_EMPTY = "Show it even when there is nothing to suggest",
  OPT_HINT = "Shift + left click moves the button. Its key is chosen in the game's options, under Keybindings, GFS Buffs. "
    .. "The game does not let an addon change what a button casts in combat: it hides during fights.",
  AUTO = "Automatic: the last one used",
  AUTO_LAST = "Automatic: once I have used one",
  AUTO_CLASS = "Automatic: the last given, else by class",
  NONE = "Never",
  FOR_GROUP = "Me and my group",
  FOR_SELF = "Me only",
  BLESSING = "Blessing",
  OWN_ARMOR = "Armor", OWN_INNERFIRE = "Inner Fire", OWN_FORM = "Form", OWN_OMEN = "Omen of Clarity",
  OWN_AURA = "Aura", OWN_FURY = "Righteous Fury", OWN_SHOUT = "Battle Shout", OWN_ASPECT = "Aspect",
  OWN_TRUESHOT = "Trueshot Aura", OWN_SHIELD = "Shield", OWN_WEAPON = "Weapon", OWN_TRACKING = "Tracking",
  BINDING = "Cast the suggested buff",
  YOU = "you",
  SOMEONE = "Someone",
  EMPTY = "Nothing to suggest",
  REASON_OWN = "Missing on %s",
  REASON_GROUP = "Missing on %s",
  REASON_SOON = "Ends soon on %s",
  REASON_GIFT = "%s gave you a buff",
  REASON_PASSER = "Near you: %s",
  REASON_PET_CALL = "Your pet is not with you",
  REASON_PET_REVIVE = "Your pet is dead",
  REASON_PET_FEED = "Give: %s",
  TIP_CAST = "Left click: cast on %s",
  TIP_LATER = "Right click: not for the next 5 minutes",
  TIP_MOVE = "Shift + left click: move the button",
  STATUS = "%s, quiet: %s, resting: %s, my buffs readable: %s, suggestions: %d",
  STATUS_PET = "Pet: %s",
  HELP = "/gfsbuffs: options\n/gfsbuffs status: what it suggests and why\n/gfsbuffs help: this help",
}

local frFR = {
  OPT_INTRO = "Un bouton qui propose le prochain buff à lancer : sur vous, votre familier, votre groupe, ou les "
    .. "joueurs autour. Vous cliquez, ou appuyez sur sa touche, et le sort part.",
  OPT_UNAVAILABLE = "La page d'options n'a pas pu s'ouvrir.",
  OPT_COMBAT = "Les options ne peuvent pas s'ouvrir en combat.",
  OPT_WHAT = "Ce qui est proposé",
  OPT_OWN = "Mes propres buffs manquants",
  OPT_PET = "Mon familier : l'appeler, le ressusciter, le nourrir",
  OPT_GROUP = "Les buffs qui manquent à mon groupe",
  OPT_GIFTS = "Un buff en retour au joueur qui m'en donne un",
  OPT_PASSERS = "Les joueurs autour de moi, si leur barre de nom est affichée",
  OPT_CITIES = "Aussi dans les villes et les auberges (un buff en retour l'est toujours)",
  OPT_SPELLS = "Les buffs de ce personnage",
  OPT_BUTTON = "Le bouton",
  OPT_EMPTY = "L'afficher même quand il n'y a rien à proposer",
  OPT_HINT = "Maj + clic gauche déplace le bouton. Sa touche se choisit dans les options du jeu, sous Raccourcis, GFS Buffs. "
    .. "Le jeu interdit à un addon de changer ce que lance un bouton en combat : il se cache pendant les combats.",
  AUTO = "Automatique : le dernier utilisé",
  AUTO_LAST = "Automatique : dès que j'en ai utilisé un",
  AUTO_CLASS = "Automatique : la dernière donnée, sinon selon la classe",
  NONE = "Jamais",
  FOR_GROUP = "Moi et mon groupe",
  FOR_SELF = "Moi seulement",
  BLESSING = "Bénédiction",
  OWN_ARMOR = "Armure", OWN_INNERFIRE = "Feu intérieur", OWN_FORM = "Forme", OWN_OMEN = "Augure de clarté",
  OWN_AURA = "Aura", OWN_FURY = "Fureur vertueuse", OWN_SHOUT = "Cri de guerre", OWN_ASPECT = "Aspect",
  OWN_TRUESHOT = "Aura de précision", OWN_SHIELD = "Bouclier", OWN_WEAPON = "Arme", OWN_TRACKING = "Pistage",
  BINDING = "Lancer le buff proposé",
  YOU = "vous",
  SOMEONE = "Quelqu'un",
  EMPTY = "Rien à proposer",
  REASON_OWN = "Manque sur %s",
  REASON_GROUP = "Manque sur %s",
  REASON_SOON = "Bientôt fini sur %s",
  REASON_GIFT = "%s vous a donné un buff",
  REASON_PASSER = "Près de vous : %s",
  REASON_PET_CALL = "Votre familier n'est pas là",
  REASON_PET_REVIVE = "Votre familier est mort",
  REASON_PET_FEED = "Donner : %s",
  TIP_CAST = "Clic gauche : lancer sur %s",
  TIP_LATER = "Clic droit : pas dans les 5 prochaines minutes",
  TIP_MOVE = "Maj + clic gauche : déplacer le bouton",
  STATUS = "%s, silencieux : %s, au repos : %s, mes buffs lisibles : %s, propositions : %d",
  STATUS_PET = "Familier : %s",
  HELP = "/gfsbuffs : options\n/gfsbuffs status : ce qui est proposé et pourquoi\n/gfsbuffs help : cette aide",
}

ns.Locales = { enUS = enUS, frFR = frFR }

for k, v in pairs(enUS) do L[k] = v end
local locale = type(GetLocale) == "function" and GetLocale() or "enUS"
if ns.Locales[locale] and locale ~= "enUS" then
  for k, v in pairs(ns.Locales[locale]) do L[k] = v end
end
