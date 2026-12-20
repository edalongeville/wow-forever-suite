-- Strings shown in game. English is the base and the fallback for every other client language.
-- Every language has the same keys as English (the tests check it).
local _, ns = ...

local L = setmetatable({}, { __index = function(_, k) return k end })
ns.L = L

local enUS = {
  HELP = "/gfs__LOWER__: this help",
}

local frFR = {
  HELP = "/gfs__LOWER__ : cette aide",
}

ns.Locales = { enUS = enUS, frFR = frFR }

for k, v in pairs(enUS) do L[k] = v end
local locale = type(GetLocale) == "function" and GetLocale() or "enUS"
if ns.Locales[locale] and locale ~= "enUS" then
  for k, v in pairs(ns.Locales[locale]) do L[k] = v end
end
