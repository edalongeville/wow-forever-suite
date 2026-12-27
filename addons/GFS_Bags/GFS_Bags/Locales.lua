-- Strings shown in game. English is the base; French overrides it on a French client.
local _, ns = ...

local L = setmetatable({}, { __index = function(_, k) return k end })
ns.L = L

local base = {
  ["Total"] = "Total",
  ["Guild bank: %s"] = "Guild bank: %s",
  ["Gold of your characters"] = "Gold of your characters",
  ["OPT_INTRO"] = "Replaces the default bags with one window of sorted, collapsible categories, and shows in tooltips what all your characters own.",
  ["OPT_TOOLTIPS"] = "Show in item tooltips how many your characters have, and where",
  ["OPT_CHARACTERS"] = "Known characters",
  ["OPT_CHARACTERS_HELP"] = "A character is added when you log in with it, its bank when you open it. Forget the ones you deleted.",
  ["Forget"] = "Forget",
  ["OPT_UNAVAILABLE"] = "The settings page could not be opened.",
  ["Bags"] = "Bags",
  ["Locked"] = "Locked",
  ["Bigger slots"] = "Bigger slots",
  ["Smaller slots"] = "Smaller slots",
  ["Quests"] = "Quests",
  ["Keyring"] = "Keyring",
  ["Click to put it in a free slot"] = "Click to put it in a free slot",
  ["No free slot."] = "No free slot.",
  ["Not possible in combat."] = "Not possible in combat.",
  ["Collapse all"] = "Collapse all",
  ["Expand all"] = "Expand all",
  ["Results"] = "Results",
  ["Bank"] = "Bank",
  ["Other characters"] = "Other characters",
  ["Guild bank"] = "Guild bank",
  ["Sort bags"] = "Sort bags",
  ["SORT_HELP"] = "The game's bag cleanup, like the default bags' button: merges stacks and puts items in their special bags.",
  ["Quest starters"] = "Quest starters",
  ["Usable quest items"] = "Usable quest items",
  ["Sell all junk is blocked"] = "Sell all junk is blocked",
  ["SELL_JUNK_BLOCKED"] = "You carry a locked grey item (%s): selling all junk would sell it too. "
    .. "Unlock it, or sell the other grey items one by one.",
  ["Lock items"] = "Lock items",
  ["LOCK_HELP"] = "Click the lock, then click items to lock or unlock them. Locked items cannot be sold, "
    .. "traded, mailed or auctioned until unlocked. Click the lock again to finish.",
  ["Lock mode: click items to lock or unlock them."] = "Lock mode: click items to lock or unlock them.",
  ["%s is locked: unlock it to sell or trade it."] = "%s is locked: unlock it to sell or trade it.",
  ["Quest items"] = "Quest items",
  ["Bound gear"] = "Bound gear",
  ["Tradable gear"] = "Tradable gear",
  ["Made by me"] = "Made by me",
  ["Consumables"] = "Consumables",
  ["Materials"] = "Materials",
  ["Ammunition"] = "Ammunition",
  ["Other"] = "Other",
  ["Trash"] = "Trash",
  ["Empty slots"] = "Empty slots",
  ["Special bag"] = "Special bag",
  ["Free: %d/%d"] = "Free: %d/%d",
  ["Slot size set to %d."] = "Slot size set to %d.",
  ["Slot size must be between %d and %d."] = "Slot size must be between %d and %d.",
  ["Window position and size reset."] = "Window position and size reset.",
  ["Debug %s."] = "Debug %s.",
  ["The game blocked the function %s."] = "The game blocked the function %s.",
  ["on"] = "on",
  ["off"] = "off",
  ["HELP"] = "/gfsbags: open or close the bags. /gfsbags size <24-64>: preferred slot size. "
    .. "/gfsbags reset: reset the window's position and size. /gfsbags sort: sort and merge stacks. /gfsbags options: settings. /gfsbags status, /gfsbags dump: diagnostics. /gfsbags debug: toggle debug messages.",
}

local frFR = {
  ["Total"] = "Total",
  ["Guild bank: %s"] = "Banque de guilde : %s",
  ["Gold of your characters"] = "Or de vos personnages",
  ["OPT_INTRO"] = "Remplace les sacs par défaut par une fenêtre unique, triée en catégories repliables, et indique dans les infobulles ce que possèdent tous vos personnages.",
  ["OPT_TOOLTIPS"] = "Indiquer dans les infobulles d'objets combien vos personnages en ont, et où",
  ["OPT_CHARACTERS"] = "Personnages connus",
  ["OPT_CHARACTERS_HELP"] = "Un personnage est ajouté quand vous vous connectez avec lui, sa banque quand vous l'ouvrez. Oubliez ceux que vous avez supprimés.",
  ["Forget"] = "Oublier",
  ["OPT_UNAVAILABLE"] = "La page de réglages n'a pas pu être ouverte.",
  ["Bags"] = "Sacs",
  ["Locked"] = "Verrouillés",
  ["Bigger slots"] = "Emplacements plus grands",
  ["Smaller slots"] = "Emplacements plus petits",
  ["Quests"] = "Quêtes",
  ["Click to put it in a free slot"] = "Cliquez pour le poser dans un emplacement libre",
  ["No free slot."] = "Aucun emplacement libre.",
  ["Not possible in combat."] = "Impossible en combat.",
  ["Collapse all"] = "Tout replier",
  ["Expand all"] = "Tout déplier",
  ["Results"] = "Résultats",
  ["Bank"] = "Banque",
  ["Other characters"] = "Autres personnages",
  ["Guild bank"] = "Banque de guilde",
  ["Sort bags"] = "Trier les sacs",
  ["SORT_HELP"] = "Le rangement du jeu, comme le bouton des sacs par défaut : regroupe les piles et range les objets dans leurs sacs spéciaux.",
  ["Quest starters"] = "Débutent une quête",
  ["Usable quest items"] = "Objets de quête utilisables",
  ["Sell all junk is blocked"] = "Vente de la camelote bloquée",
  ["SELL_JUNK_BLOCKED"] = "Vous portez un objet gris verrouillé (%s) : tout vendre le vendrait aussi. "
    .. "Déverrouillez-le, ou vendez les autres objets gris un par un.",
  ["Lock items"] = "Verrouiller des objets",
  ["LOCK_HELP"] = "Cliquez sur le cadenas, puis sur des objets pour les verrouiller ou les déverrouiller. Un objet "
    .. "verrouillé ne peut être ni vendu, ni échangé, ni envoyé par courrier, ni mis aux enchères. "
    .. "Cliquez de nouveau sur le cadenas pour terminer.",
  ["Lock mode: click items to lock or unlock them."] = "Mode verrouillage : cliquez sur les objets.",
  ["%s is locked: unlock it to sell or trade it."] = "%s est verrouillé : déverrouillez-le pour le vendre ou l'échanger.",
  ["Quest items"] = "Objets de quête",
  ["Bound gear"] = "Équipement lié",
  ["Tradable gear"] = "Équipement échangeable",
  ["Made by me"] = "Fabriqué par moi",
  ["Consumables"] = "Consommables",
  ["Materials"] = "Matériaux",
  ["Keyring"] = "Trousseau",
  ["Ammunition"] = "Munitions",
  ["Other"] = "Divers",
  ["Trash"] = "Camelote",
  ["Empty slots"] = "Emplacements libres",
  ["Special bag"] = "Sac spécial",
  ["Free: %d/%d"] = "Libres : %d/%d",
  ["Slot size set to %d."] = "Taille des emplacements : %d.",
  ["Slot size must be between %d and %d."] = "La taille des emplacements doit être comprise entre %d et %d.",
  ["Window position and size reset."] = "Position et taille de la fenêtre réinitialisées.",
  ["Debug %s."] = "Débogage %s.",
  ["The game blocked the function %s."] = "Le jeu a bloqué la fonction %s.",
  ["on"] = "activé",
  ["off"] = "désactivé",
  ["HELP"] = "/gfsbags : ouvrir ou fermer les sacs. /gfsbags size <24-64> : taille souhaitée des emplacements. "
    .. "/gfsbags reset : réinitialiser la position et la taille de la fenêtre. /gfsbags sort : trier et regrouper les piles. /gfsbags options : réglages. /gfsbags status, /gfsbags dump : diagnostic. /gfsbags debug : messages de débogage.",
}

for k, v in pairs(base) do L[k] = v end
ns.Locales = { enUS = base, frFR = frFR } -- every language has the same keys (spec checks it)

local locale = type(GetLocale) == "function" and GetLocale() or "enUS"
if locale == "frFR" then
  for k, v in pairs(frFR) do L[k] = v end
end
