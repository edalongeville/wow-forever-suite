-- Strings shown in game. English is the base and the fallback for every other client language.
-- Every language has the same keys as English (the tests check it).
local _, ns = ...

local L = setmetatable({}, { __index = function(_, k) return k end })
ns.L = L

local enUS = {
  OPT_INTRO = "Sorts the bank's slots into collapsible categories, inside the game's own bank window.",
  OPT_ENABLED = "Sort the bank into categories (off: the game's own list)",
  OPT_SLOT_SIZE = "Slot size",
  NOT_IN_COMBAT = "Not possible in combat.",
  NO_FREE_SLOT = "No free slot in the bank.",
  COLLAPSE_ALL = "Collapse all",
  EXPAND_ALL = "Expand all",
  RESULTS = "Results",
  -- category titles
  ["Quest starters"] = "Quest starters",
  ["Usable quest items"] = "Usable quest items",
  ["Quest items"] = "Quest items",
  ["Bound gear"] = "Bound gear",
  ["Made by me"] = "Made by me",
  ["Tradable gear"] = "Tradable gear",
  ["Consumables"] = "Consumables",
  ["Materials"] = "Materials",
  ["Ammunition"] = "Ammunition",
  ["Other"] = "Other",
  ["Trash"] = "Trash",
  ["Empty slots"] = "Empty slots",
  ["Special bag"] = "Special bag",
  OPT_UNAVAILABLE = "The options page could not be opened.",
  OPT_COMBAT = "The options cannot be opened in combat.",
  HELP = "/gfsbank: options\n/gfsbank help: this help",
}

local frFR = {
  OPT_INTRO = "Trie les emplacements de la banque en catégories repliables, dans la fenêtre de banque du jeu.",
  OPT_ENABLED = "Trier la banque par catégories (décoché : la liste du jeu)",
  OPT_SLOT_SIZE = "Taille des emplacements",
  NOT_IN_COMBAT = "Impossible en combat.",
  NO_FREE_SLOT = "Aucun emplacement libre dans la banque.",
  COLLAPSE_ALL = "Tout replier",
  EXPAND_ALL = "Tout déplier",
  RESULTS = "Résultats",
  -- category titles
  ["Quest starters"] = "Débutent une quête",
  ["Usable quest items"] = "Objets de quête utilisables",
  ["Quest items"] = "Objets de quête",
  ["Bound gear"] = "Équipement lié",
  ["Made by me"] = "Fabriqué par moi",
  ["Tradable gear"] = "Équipement échangeable",
  ["Consumables"] = "Consommables",
  ["Materials"] = "Matériaux",
  ["Ammunition"] = "Munitions",
  ["Other"] = "Divers",
  ["Trash"] = "Camelote",
  ["Empty slots"] = "Emplacements libres",
  ["Special bag"] = "Sac spécial",
  OPT_UNAVAILABLE = "La page d'options n'a pas pu s'ouvrir.",
  OPT_COMBAT = "Les options ne peuvent pas s'ouvrir en combat.",
  HELP = "/gfsbank : options\n/gfsbank help : cette aide",
}

ns.Locales = { enUS = enUS, frFR = frFR }

for k, v in pairs(enUS) do L[k] = v end
local locale = type(GetLocale) == "function" and GetLocale() or "enUS"
if ns.Locales[locale] and locale ~= "enUS" then
  for k, v in pairs(ns.Locales[locale]) do L[k] = v end
end
