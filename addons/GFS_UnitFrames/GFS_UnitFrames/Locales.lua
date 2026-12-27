-- Strings shown in game. English is the base and the fallback for every other client language.
-- Every language has the same keys as English (the tests check it).
local _, ns = ...

local L = setmetatable({}, { __index = function(_, k) return k end })
ns.L = L

local enUS = {
  OPT_INTRO = "Casts your spells when you click the health and mana bars of your frame and your "
    .. "party's. Portraits keep the game's clicks. The badge on a portrait dispels: a symbol "
    .. "appears in it when you can remove a debuff.",
  OPT_BARS = "Clicks on the bars",
  OPT_LEFT = "Left click",
  OPT_RIGHT = "Right click",
  OPT_MIDDLE = "Middle click",
  NONE_LEFT = "Target",
  NONE_RIGHT = "Menu",
  NONE_MIDDLE = "Nothing",
  HIGHEST_RANK = "Highest rank",
  AFTER_COMBAT = "You are in combat: the change applies when it ends.",
  OPT_COMBAT = "The options cannot be opened in combat.",
  BADGE = "Dispel",
  LEFT_CLICK = "Left click: %s",
  RIGHT_CLICK = "Right click: %s",
  OPT_UNAVAILABLE = "The options page could not be opened.",
  HELP = "/gfsunitframes: options\n/gfsunitframes help: this help",
}

local frFR = {
  OPT_INTRO = "Lance vos sorts quand vous cliquez sur les barres de vie et de mana de votre cadre et "
    .. "de ceux de votre groupe. Les portraits gardent les clics du jeu. La pastille d'un portrait "
    .. "sert à dissiper : un symbole y apparaît quand vous pouvez retirer un affaiblissement.",
  OPT_BARS = "Clics sur les barres",
  OPT_LEFT = "Clic gauche",
  OPT_RIGHT = "Clic droit",
  OPT_MIDDLE = "Clic milieu",
  NONE_LEFT = "Cibler",
  NONE_RIGHT = "Menu",
  NONE_MIDDLE = "Rien",
  HIGHEST_RANK = "Rang le plus élevé",
  AFTER_COMBAT = "Vous êtes en combat : le changement s'appliquera à la fin.",
  OPT_COMBAT = "Les options ne peuvent pas s'ouvrir en combat.",
  BADGE = "Dissiper",
  LEFT_CLICK = "Clic gauche : %s",
  RIGHT_CLICK = "Clic droit : %s",
  OPT_UNAVAILABLE = "La page d'options n'a pas pu s'ouvrir.",
  HELP = "/gfsunitframes : options\n/gfsunitframes help : cette aide",
}

ns.Locales = { enUS = enUS, frFR = frFR }

for k, v in pairs(enUS) do L[k] = v end
local locale = type(GetLocale) == "function" and GetLocale() or "enUS"
if ns.Locales[locale] and locale ~= "enUS" then
  for k, v in pairs(ns.Locales[locale]) do L[k] = v end
end
