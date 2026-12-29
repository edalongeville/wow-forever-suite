-- Strings shown in game. English is the base and the fallback for every other client language.
-- Every language has the same keys as English (the tests check it).
local _, ns = ...

local L = setmetatable({}, { __index = function(_, k) return k end })
ns.L = L

local enUS = {
  OPT_INTRO = "Casts your spells when you click the name or the bars of your frame, your party's and your focus's "
    .. "when it is an ally. A round button dispels: its spell lights up when it can remove a debuff. The round slots "
    .. "hold your class's buffs: blinking red when missing or not chosen, a click applies or chooses them.",
  OPTIONS = "Options",
  OPT_BARS = "Clicks on the name and the bars",
  OPT_LEFT = "Left click",
  OPT_RIGHT = "Right click",
  OPT_MIDDLE = "Middle click",
  NONE_LEFT = "Target",
  NONE_RIGHT = "Menu",
  NONE_MIDDLE = "Nothing",
  HIGHEST_RANK = "Highest rank",
  AFTER_COMBAT = "You are in combat: the change applies when it ends.",
  OPT_COMBAT = "The options cannot be opened in combat.",
  DISPEL = "Dispel",
  LEFT_CLICK = "Left click: %s",
  RIGHT_CLICK = "Right click: %s",
  BLESSING = "Blessing",
  BUFF = "Buff",
  NO_BUFF = "None",
  CHOOSE = "choose",
  OPT_PARTY = "Party frames",
  OPT_MODE = "Kind of frames",
  MODE_ORIGINAL = "Original",
  MODE_BARS = "Compact: bars",
  MODE_TILES = "Compact: tiles",
  OPT_BUFFS = "Buffs (bars)",
  BUFFS_RIGHT = "On the right of the bar",
  BUFFS_BELOW = "Under the bar",
  OPT_PORTRAIT = "Show the portraits (bars)",
  OPT_MINI = "Show the mini frames (Shift + left click to move them)",
  OPT_PREVIEW = "Show a sample party while you are alone, out of combat",
  OPT_SIZE_HINT = "Their size is a setting of the game: in Edit Mode, select the party frames and move \"Frame Size\".",
  OPT_ALERT = "Alert",
  OPT_SOUND = "Ring a bell for a debuff you can dispel in your party",
  OPT_SOUND_HINT = "In combat, the bell only rings for debuffs already seen out of combat or at the end of a fight, "
    .. "by any of your characters: the game does not show the others to addons.",
  OPT_UNAVAILABLE = "The options page could not be opened.",
  RANGE_LINE = "%s, click %d, %s: stopped %s, seen %s, in range %s",
  RANGE_NONE = "No click that casts a spell on screen.",
  CLICKS_LINE = "%.1f s into the fight, %s, %s: received %s, covered by %s, game says %s",
  CLICKS_NONE = "No click in combat on the bars or the dispel buttons yet.",
  HELP = "/gfsunitframes: options\n/gfsunitframes range: why a click is stopped\n/gfsunitframes clicks: what became of the last clicks in combat\n/gfsunitframes help: this help",
}

local frFR = {
  OPT_INTRO = "Lance vos sorts quand vous cliquez sur le nom ou les barres de votre cadre, de ceux de votre groupe et de votre "
    .. "focalisation si c'est un allié. Un bouton rond dissipe : son sort s'allume quand il peut retirer un affaiblissement. "
    .. "Les emplacements ronds portent les buffs de votre classe : rouges et clignotants quand ils manquent ou ne sont pas choisis, "
    .. "un clic les applique ou les choisit.",
  OPTIONS = "Options",
  OPT_BARS = "Clics sur le nom et les barres",
  OPT_LEFT = "Clic gauche",
  OPT_RIGHT = "Clic droit",
  OPT_MIDDLE = "Clic molette",
  NONE_LEFT = "Cibler",
  NONE_RIGHT = "Menu",
  NONE_MIDDLE = "Rien",
  HIGHEST_RANK = "Rang le plus élevé",
  AFTER_COMBAT = "Vous êtes en combat : le changement s'appliquera à la fin.",
  OPT_COMBAT = "Les options ne peuvent pas s'ouvrir en combat.",
  DISPEL = "Dissiper",
  LEFT_CLICK = "Clic gauche : %s",
  RIGHT_CLICK = "Clic droit : %s",
  BLESSING = "Bénédiction",
  BUFF = "Buff",
  NO_BUFF = "Aucun",
  CHOOSE = "choisir",
  OPT_PARTY = "Cadres du groupe",
  OPT_MODE = "Type de cadres",
  MODE_ORIGINAL = "Originaux",
  MODE_BARS = "Compacts : barres",
  MODE_TILES = "Compacts : tuiles",
  OPT_BUFFS = "Buffs (barres)",
  BUFFS_RIGHT = "À droite de la barre",
  BUFFS_BELOW = "Sous la barre",
  OPT_PORTRAIT = "Afficher les portraits (barres)",
  OPT_MINI = "Afficher les miniframes (Maj + clic gauche pour les déplacer)",
  OPT_PREVIEW = "Simuler un groupe quand vous êtes seul, hors combat",
  OPT_SIZE_HINT = "Leur taille est un réglage du jeu : en mode Édition, sélectionnez les cadres du groupe et changez leur taille.",
  OPT_ALERT = "Alerte",
  OPT_SOUND = "Sonner une cloche si vous pouvez dissiper un effet dans le groupe",
  OPT_SOUND_HINT = "En combat, la cloche ne sonne que pour les affaiblissements déjà vus hors combat ou à la fin d'un combat, "
    .. "par n'importe lequel de vos personnages : le jeu ne montre pas les autres aux addons.",
  OPT_UNAVAILABLE = "La page d'options n'a pas pu s'ouvrir.",
  RANGE_LINE = "%s, clic %d, %s : bloqué %s, visible %s, à portée %s",
  RANGE_NONE = "Aucun clic qui lance un sort à l'écran.",
  CLICKS_LINE = "%.1f s après le début du combat, %s, %s : reçu %s, couvert par %s, réponse du jeu %s",
  CLICKS_NONE = "Aucun clic en combat sur les barres ou les boutons de dissipation pour l'instant.",
  HELP = "/gfsunitframes : options\n/gfsunitframes range : pourquoi un clic est bloqué\n/gfsunitframes clicks : ce que sont devenus les derniers clics en combat\n/gfsunitframes help : cette aide",
}

ns.Locales = { enUS = enUS, frFR = frFR }

for k, v in pairs(enUS) do L[k] = v end
local locale = type(GetLocale) == "function" and GetLocale() or "enUS"
if ns.Locales[locale] and locale ~= "enUS" then
  for k, v in pairs(ns.Locales[locale]) do L[k] = v end
end
