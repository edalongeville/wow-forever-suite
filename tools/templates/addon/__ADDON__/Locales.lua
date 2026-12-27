-- Strings shown in game. English is the base and the fallback for every other client language.
-- Every language has the same keys as English (the tests check it).
local _, ns = ...

local L = setmetatable({}, { __index = function(_, k) return k end })
ns.L = L

local enUS = {
  OPT_INTRO = "TODO: what the addon does, in one or two sentences.",
  OPT_UNAVAILABLE = "The options page could not be opened.",
  OPT_COMBAT = "The options cannot be opened in combat.",
  HELP = "/gfs__LOWER__: options\n/gfs__LOWER__ help: this help",
}

local frFR = {
  OPT_INTRO = "TODO : ce que fait l'addon, en une ou deux phrases.",
  OPT_UNAVAILABLE = "La page d'options n'a pas pu s'ouvrir.",
  OPT_COMBAT = "Les options ne peuvent pas s'ouvrir en combat.",
  HELP = "/gfs__LOWER__ : options\n/gfs__LOWER__ help : cette aide",
}

ns.Locales = { enUS = enUS, frFR = frFR }

for k, v in pairs(enUS) do L[k] = v end
local locale = type(GetLocale) == "function" and GetLocale() or "enUS"
if ns.Locales[locale] and locale ~= "enUS" then
  for k, v in pairs(ns.Locales[locale]) do L[k] = v end
end
