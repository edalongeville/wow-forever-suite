-- Strings shown in game. English is the base and the fallback for every other client language.
-- Every language has the same keys as English (the tests check it).
local _, ns = ...

local L = setmetatable({}, { __index = function(_, k) return k end })
ns.L = L

local enUS = {
  OPT_INTRO = "Shows the region and the place on two lines above the minimap, moves the clock to its bottom edge, and trims the empty space around it.",
  OPT_TIGHT = "Trim the empty space around the minimap",
  OPT_COORDS = "Show the player's coordinates",
  OPT_EDIT_MODE = "The minimap's size, rotation and icons, the header underneath, and the group finder's eye are set in the game's Edit Mode.",
  OPT_UNAVAILABLE = "The options page could not be opened.",
  OPT_COMBAT = "The options cannot be opened in combat.",
  HELP = "/gfsminimap: options\n/gfsminimap help: this help",
}

local frFR = {
  OPT_INTRO = "Affiche la région et le lieu sur deux lignes au-dessus de la minicarte, place l'heure sur son bord inférieur et réduit l'espace vide autour.",
  OPT_TIGHT = "Réduire l'espace vide autour de la minicarte",
  OPT_COORDS = "Afficher les coordonnées du joueur",
  OPT_EDIT_MODE = "La taille, la rotation et les icônes de la minicarte, l'en-tête en dessous et l'œil de la recherche de groupe se règlent dans le mode Édition du jeu.",
  OPT_UNAVAILABLE = "La page d'options n'a pas pu s'ouvrir.",
  OPT_COMBAT = "Les options ne peuvent pas s'ouvrir en combat.",
  HELP = "/gfsminimap : options\n/gfsminimap help : cette aide",
}

ns.Locales = { enUS = enUS, frFR = frFR }

for k, v in pairs(enUS) do L[k] = v end
local locale = type(GetLocale) == "function" and GetLocale() or "enUS"
if ns.Locales[locale] and locale ~= "enUS" then
  for k, v in pairs(ns.Locales[locale]) do L[k] = v end
end
