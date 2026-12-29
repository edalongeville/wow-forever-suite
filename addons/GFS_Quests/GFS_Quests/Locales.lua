-- Strings shown in game. English is the base and the fallback for every other client language.
-- Every language has the same keys as English (the tests check it).
local _, ns = ...

local L = setmetatable({}, { __index = function(_, k) return k end })
ns.L = L

local enUS = {
  OPT_INTRO = "Adds a button to the list of tracked quests that tracks the quests of the zone you are in, a scroll bar when the list is too long, and what a quest item is for in its tooltip.",
  OPT_UNAVAILABLE = "The settings could not be opened.",
  OPT_COMBAT = "The settings cannot be opened in combat.",
  OPT_AUTO = "Track the quests of the zone each time you change zone",
  OPT_TEXT_SIZE = "Text size of the list",
  OPT_TEXT_GAME = "the game's",
  OPT_ALPHA_REST = "Opacity of the list",
  OPT_ALPHA_HOVER = "Opacity under the mouse",
  BUTTON_TITLE = "Quests of the zone",
  BUTTON_LEFT = "Left click: track only the quests of this zone",
  BUTTON_RIGHT_ON = "Right click: turn on the automatic mode (at each change of zone)",
  BUTTON_RIGHT_OFF = "Right click: turn off the automatic mode",
  BUTTON_AUTO_ON = "Automatic mode: on",
  BUTTON_AUTO_OFF = "Automatic mode: off",
  AUTO_ON = "Automatic mode on: the tracked quests follow the zone you are in.",
  AUTO_OFF = "Automatic mode off.",
  TRACKED = "%s: %d quests tracked.",
  TRACKED_ONE = "%s: 1 quest tracked.",
  NO_QUEST = "%s: no quest to do here, your tracked quests stay as they are.",
  NO_ZONE = "The game does not say which zone you are in.",
  ITEM_USELESS = "USELESS ITEM: YOU CAN DESTROY IT",
  ITEM_QUEST = "Quest: %s",
  ITEM_STARTS = "Starts the quest: %s",
  STATUS_ACTIVE = "in progress",
  STATUS_READY = "ready to turn in",
  STATUS_DONE = "turned in",
  STATUS_NONE = "not in your quest log",
  HELP = "/gfsquests: settings\n/gfsquests zone: track only the quests of this zone\n/gfsquests auto: turn the automatic mode on or off\n/gfsquests status: what the addon sees, for a bug report",
}

local frFR = {
  OPT_INTRO = "Ajoute à la liste des quêtes suivies un bouton qui suit les quêtes de la zone où vous êtes, une barre de défilement quand la liste est trop longue, et à quoi sert un objet de quête dans son infobulle.",
  OPT_UNAVAILABLE = "Impossible d'ouvrir les options.",
  OPT_COMBAT = "Les options ne peuvent pas être ouvertes en combat.",
  OPT_AUTO = "Suivre les quêtes de la zone à chaque changement de zone",
  OPT_TEXT_SIZE = "Taille du texte de la liste",
  OPT_TEXT_GAME = "celle du jeu",
  OPT_ALPHA_REST = "Opacité de la liste",
  OPT_ALPHA_HOVER = "Opacité au survol de la souris",
  BUTTON_TITLE = "Quêtes de la zone",
  BUTTON_LEFT = "Clic gauche : ne suivre que les quêtes de cette zone",
  BUTTON_RIGHT_ON = "Clic droit : activer le mode automatique (à chaque changement de zone)",
  BUTTON_RIGHT_OFF = "Clic droit : couper le mode automatique",
  BUTTON_AUTO_ON = "Mode automatique : activé",
  BUTTON_AUTO_OFF = "Mode automatique : désactivé",
  AUTO_ON = "Mode automatique activé : les quêtes suivies changent avec la zone où vous êtes.",
  AUTO_OFF = "Mode automatique désactivé.",
  TRACKED = "%s : %d quêtes suivies.",
  TRACKED_ONE = "%s : 1 quête suivie.",
  NO_QUEST = "%s : aucune quête à faire ici, vos quêtes suivies ne changent pas.",
  NO_ZONE = "Le jeu ne dit pas dans quelle zone vous êtes.",
  ITEM_USELESS = "OBJET INUTILE : VOUS POUVEZ LE DÉTRUIRE",
  ITEM_QUEST = "Quête : %s",
  ITEM_STARTS = "Débute la quête : %s",
  STATUS_ACTIVE = "en cours",
  STATUS_READY = "à rendre",
  STATUS_DONE = "rendue",
  STATUS_NONE = "absente de votre journal",
  HELP = "/gfsquests : options\n/gfsquests zone : ne suivre que les quêtes de cette zone\n/gfsquests auto : activer ou couper le mode automatique\n/gfsquests status : ce que voit l'addon, pour signaler un bug",
}

ns.Locales = { enUS = enUS, frFR = frFR }

for k, v in pairs(ns.Locales[GetLocale()] or enUS) do L[k] = v end
