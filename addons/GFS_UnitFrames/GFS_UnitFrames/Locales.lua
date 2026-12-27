-- Strings shown in game. English is the base and the fallback for every other client language.
-- Every language has the same keys as English (the tests check it).
local _, ns = ...

local L = setmetatable({}, { __index = function(_, k) return k end })
ns.L = L

local enUS = {
  OPT_INTRO = "Casts your spells when you click the name, health or mana of your frame, your party's "
    .. "and your focus's when it is an ally. "
    .. "Portraits keep the game's clicks. The round button on the bottom right corner dispels: its spell lights "
    .. "up when it can remove a debuff. The round slots hold your class's buffs: blinking red when missing "
    .. "or not chosen, a click applies or chooses them. Under your party's bars are the buffs you cast; those "
    .. "of the others show while the mouse is over the name or the bars.",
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
  OPT_SIZE = "Party frames' size",
  OPT_SIZE_HINT = "It is a setting of the game: in Edit Mode, select the party frames and move \"Frame Size\". "
    .. "The buttons and buffs follow.",
  OPT_ALERT = "Alert",
  OPT_SOUND = "Ring a bell when you or a party member gets a debuff you can dispel",
  OPT_SOUND_HINT = "In combat, the bell only rings for debuffs already seen out of combat or at the end of a fight, "
    .. "by any of your characters: the game does not show the others to addons.",
  OPT_UNAVAILABLE = "The options page could not be opened.",
  RANGE_LINE = "%s, click %d, %s: stopped %s, seen %s, in range %s",
  RANGE_NONE = "No click that casts a buff on screen.",
  CLICKS_LINE = "%.1f s into the fight, %s, %s: received %s, covered by %s, game says %s",
  CLICKS_NONE = "No click in combat on the bars or the dispel buttons yet.",
  HELP = "/gfsunitframes: options\n/gfsunitframes range: why a buff is out of range\n/gfsunitframes clicks: what became of the last clicks in combat\n/gfsunitframes help: this help",
}

local frFR = {
  OPT_INTRO = "Lance vos sorts quand vous cliquez sur le nom, la vie ou le mana de votre cadre, de ceux "
    .. "de votre groupe et de votre focalisation si c'est un allié. Les portraits gardent les clics du jeu. Le bouton rond en bas à droite dissipe : son "
    .. "sort s'allume quand il peut retirer un affaiblissement. Les emplacements ronds "
    .. "portent les buffs de votre classe : rouges et clignotants quand ils manquent ou ne sont pas choisis, un clic les applique ou les choisit. "
    .. "Sous les barres du groupe se trouvent les buffs que vous lancez ; ceux des autres se montrent quand la souris est sur le nom ou les barres.",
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
  OPT_SIZE = "Taille des cadres du groupe",
  OPT_SIZE_HINT = "C'est un réglage du jeu : en mode Édition, sélectionnez les cadres du groupe et changez leur taille. "
    .. "Les boutons et les buffs suivent.",
  OPT_ALERT = "Alerte",
  OPT_SOUND = "Sonner une cloche quand vous ou un membre du groupe recevez un affaiblissement que vous pouvez dissiper",
  OPT_SOUND_HINT = "En combat, la cloche ne sonne que pour les affaiblissements déjà vus hors combat ou à la fin d'un combat, "
    .. "par n'importe lequel de vos personnages : le jeu ne montre pas les autres aux addons.",
  OPT_UNAVAILABLE = "La page d'options n'a pas pu s'ouvrir.",
  RANGE_LINE = "%s, clic %d, %s : bloqué %s, visible %s, à portée %s",
  RANGE_NONE = "Aucun clic qui lance un buff à l'écran.",
  CLICKS_LINE = "%.1f s après le début du combat, %s, %s : reçu %s, couvert par %s, réponse du jeu %s",
  CLICKS_NONE = "Aucun clic en combat sur les barres ou les boutons de dissipation pour l'instant.",
  HELP = "/gfsunitframes : options\n/gfsunitframes range : pourquoi un buff est hors de portée\n/gfsunitframes clicks : ce que sont devenus les derniers clics en combat\n/gfsunitframes help : cette aide",
}

ns.Locales = { enUS = enUS, frFR = frFR }

for k, v in pairs(enUS) do L[k] = v end
local locale = type(GetLocale) == "function" and GetLocale() or "enUS"
if ns.Locales[locale] and locale ~= "enUS" then
  for k, v in pairs(ns.Locales[locale]) do L[k] = v end
end
