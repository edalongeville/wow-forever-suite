-- Strings shown in game. English is the base; French overrides it on a French client.
-- Place names are not here: they come from the game (C_Map.GetAreaInfo), in the client's language.
local _, ns = ...

local L = setmetatable({}, { __index = function(_, k) return k end })
ns.L = L

local base = {
  ["Boat to %s"] = "Boat to %s",
  ["Zeppelin to %s"] = "Zeppelin to %s",
  ["Skycutter to %s"] = "Skycutter to %s",
  ["Portal to %s"] = "Portal to %s",
  ["%s zeppelin tower"] = "%s zeppelin tower",
  ["After %s: %s"] = "After %s: %s",
  ["Skyborne only"] = "Skyborne only",
  ["Boats"] = "Boats",
  ["Zeppelins"] = "Zeppelins",
  ["Skycutters"] = "Skycutters",
  ["Portals"] = "Portals",
  ["%s: %s."] = "%s: %s.",
  ["Transports"] = "Transports",
  ["Flight masters"] = "Flight masters",
  ["Flight master"] = "Flight master",
  ["Not discovered yet"] = "Not discovered yet",
  ["Data"] = "Data",
  ["Markers"] = "Markers",
  ["Ships"] = "Ships",
  ["Skyborne routes on every character"] = "Skyborne routes on every character",
  ["Settings reset."] = "Settings reset.",
  ["on"] = "on",
  ["off"] = "off",
  ["Neutral"] = "Neutral",
  ["Personal notes"] = "Personal notes",
  ["Note"] = "Note",
  ["Note name"] = "Note name",
  ["Delete the note \"%s\"?"] = "Delete the note \"%s\"?",
  ["Right-click to edit"] = "Right-click to edit",
  ["Alt+click: add a note"] = "Alt+click: add a note",
  ["Hide travels"] = "Hide travels",
  ["Show travels"] = "Show travels",
  ["Hide notes"] = "Hide notes",
  ["Show notes"] = "Show notes",
  ["Hide flight masters"] = "Hide flight masters",
  ["Show flight masters"] = "Show flight masters",
  ["Map markers"] = "Map markers",
  ["Markers size"] = "Markers size",
  ["Markers opacity"] = "Markers opacity",
  ["Factions shown (this character)"] = "Factions shown (this character)",
  ["Show on continent maps"] = "Show on continent maps",
  ["Show on regional maps"] = "Show on regional maps",
  ["Minimap"] = "Minimap",
  ["Markers on the minimap"] = "Markers on the minimap",
  ["Minimap markers size"] = "Minimap markers size",
  ["Minimap markers opacity"] = "Minimap markers opacity",
  ["OPTIONS_INTRO"] = "Useful places on your world map and minimap, and your own notes.",
  ["The settings page is not available."] = "The settings page is not available.",
  ["The settings page can't open during combat."] = "The settings page can't open during combat.",
  ["HELP"] = "/gfsmap: settings. /gfsmap <layer>: show or hide a layer (%s). /gfsmap transports: more options. "
    .. "/gfsmap reset: default settings.",
  ["FLIGHTS_HELP"] = "/gfsmap flights: show or hide the flight masters.",
  ["TRANSPORTS_HELP"] = "/gfsmap transports: show or hide. /gfsmap transports skyborne: Skyborne routes on every "
    .. "character. /gfsmap transports boat|zeppelin|skycutter|portal: show or hide a kind.",
}

local frFR = {
  ["Boat to %s"] = "Bateau vers %s",
  ["Zeppelin to %s"] = "Zeppelin vers %s",
  ["Skycutter to %s"] = "Navire volant vers %s",
  ["Portal to %s"] = "Portail vers %s",
  ["%s zeppelin tower"] = "Tour des zeppelins de %s",
  ["After %s: %s"] = "Après %s : %s",
  ["Skyborne only"] = "Éolides uniquement",
  ["Boats"] = "Bateaux",
  ["Zeppelins"] = "Zeppelins",
  ["Skycutters"] = "Navires volants",
  ["Portals"] = "Portails",
  ["%s: %s."] = "%s : %s.",
  ["Transports"] = "Transports",
  ["Flight masters"] = "Maîtres de vol",
  ["Flight master"] = "Maître de vol",
  ["Not discovered yet"] = "Pas encore découvert",
  ["Data"] = "Données",
  ["Markers"] = "Marqueurs",
  ["Ships"] = "Navires",
  ["Skyborne routes on every character"] = "Liaisons éolides sur tous les personnages",
  ["Settings reset."] = "Réglages réinitialisés.",
  ["on"] = "activé",
  ["off"] = "désactivé",
  ["Neutral"] = "Neutre",
  ["Personal notes"] = "Notes personnelles",
  ["Note"] = "Note",
  ["Note name"] = "Nom de la note",
  ["Delete the note \"%s\"?"] = "Supprimer la note \"%s\" ?",
  ["Right-click to edit"] = "Clic droit pour modifier",
  ["Alt+click: add a note"] = "Alt+clic : ajouter une note",
  ["Hide travels"] = "Masquer les voyages",
  ["Show travels"] = "Afficher les voyages",
  ["Hide notes"] = "Masquer les notes",
  ["Show notes"] = "Afficher les notes",
  ["Hide flight masters"] = "Masquer les maîtres de vol",
  ["Show flight masters"] = "Afficher les maîtres de vol",
  ["Map markers"] = "Marqueurs sur la carte",
  ["Markers size"] = "Taille des marqueurs",
  ["Markers opacity"] = "Opacité des marqueurs",
  ["Factions shown (this character)"] = "Factions affichées (ce personnage)",
  ["Show on continent maps"] = "Afficher sur les cartes des continents",
  ["Show on regional maps"] = "Afficher sur les cartes des régions",
  ["Minimap"] = "Minicarte",
  ["Markers on the minimap"] = "Marqueurs sur la minicarte",
  ["Minimap markers size"] = "Taille des marqueurs de la minicarte",
  ["Minimap markers opacity"] = "Opacité des marqueurs de la minicarte",
  ["OPTIONS_INTRO"] = "Les lieux utiles sur votre carte et votre minicarte, et vos propres notes.",
  ["The settings page is not available."] = "La page de réglages n'est pas disponible.",
  ["The settings page can't open during combat."] = "La page de réglages ne peut pas s'ouvrir en combat.",
  ["HELP"] = "/gfsmap : réglages. /gfsmap <calque> : afficher ou masquer un calque (%s). /gfsmap transports : plus "
    .. "d'options. /gfsmap reset : réglages par défaut.",
  ["FLIGHTS_HELP"] = "/gfsmap flights : afficher ou masquer les maîtres de vol.",
  ["TRANSPORTS_HELP"] = "/gfsmap transports : afficher ou masquer. /gfsmap transports skyborne : liaisons éolides sur "
    .. "tous les personnages. /gfsmap transports boat|zeppelin|skycutter|portal : afficher ou masquer un type.",
}

ns.Locales = { enUS = base, frFR = frFR }

function ns.SetLocale(locale)
  for k in pairs(L) do L[k] = nil end
  for k, v in pairs(base) do L[k] = v end
  for k, v in pairs(ns.Locales[locale] or {}) do L[k] = v end
end

ns.SetLocale(GetLocale and GetLocale() or "enUS")
