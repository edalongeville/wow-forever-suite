-- Every boat, zeppelin, skycutter and portal stop, and where each one goes.
--
-- A stop: {
--   map   = uiMapID of the zone the stop is in,
--   x, y  = its position on that map, in percent,
--   kind  = "boat", "zeppelin", "skycutter" or "portal",
--   side  = "A" Alliance, "H" Horde, "N" both,
--   area  = AreaTable ID of the place (its name comes from the game, in the client's language),
--   name  = English fallback for the place, used when the game has no name for `area`,
--   to    = { { area, name, map }, ... } the places it goes to (one per route leaving from here),
--   next  = { area, name } the stop after `to` on a circuit boat (Auberdine, Menethil, Southshore),
--   tower = true for a zeppelin tower (one stop for several landing spots),
--   skyborne = true when only Skyborne characters can use it,
--   new   = true for a route added in WoW: Forever,
-- }
--
-- Sources: the classic stops agree, within a few tenths of a percent, between two independent
-- public addons' data and the game's own transport paths. The stops new in WoW: Forever come from
-- recorded rides; `new` stops are checked in game before each release (SPEC.md, "Data").
local _, ns = ...

ns.DATA = ns.DATA or {}
ns.DATA.transports = {
  -- Eastern Kingdoms -------------------------------------------------------------------------
  { map = 1453, x = 22.09, y = 56.42, kind = "boat", side = "A", area = 17203, name = "Stormwind Harbor",
    to = { { area = 442, name = "Auberdine", map = 1439 } }, new = true },
  { map = 1437, x = 4.75, y = 63.76, kind = "boat", side = "A", area = 150, name = "Menethil Harbor",
    to = { { area = 513, name = "Theramore Isle", map = 1445 } } },
  { map = 1437, x = 4.50, y = 56.66, kind = "boat", side = "A", area = 150, name = "Menethil Harbor",
    to = { { area = 271, name = "Southshore", map = 1424 } }, next = { area = 442, name = "Auberdine" }, new = true },
  { map = 1424, x = 50.61, y = 69.97, kind = "boat", side = "A", area = 271, name = "Southshore",
    to = { { area = 442, name = "Auberdine", map = 1439 } }, next = { area = 150, name = "Menethil Harbor" }, new = true },
  { map = 1434, x = 25.68, y = 73.08, kind = "boat", side = "N", area = 35, name = "Booty Bay",
    to = { { area = 392, name = "Ratchet", map = 1413 } } },
  { map = 1434, x = 31.33, y = 29.78, kind = "zeppelin", side = "H", area = 117, name = "Grom'gol Base Camp",
    to = { { area = 1637, name = "Orgrimmar", map = 1411 }, { area = 1497, name = "Undercity", map = 1420 } }, tower = true },
  { map = 1420, x = 61.29, y = 58.92, kind = "zeppelin", side = "H", area = 1497, name = "Undercity",
    to = { { area = 1637, name = "Orgrimmar", map = 1411 }, { area = 117, name = "Grom'gol Base Camp", map = 1434 } },
    tower = true },
  { map = 1416, x = 12.65, y = 51.23, kind = "skycutter", side = "A", area = 279, name = "Dalaran",
    to = { { area = 16638, name = "Valanaar", map = 2521 } }, new = true },
  { map = 1416, x = 15.11, y = 55.60, kind = "portal", side = "A", area = 279, name = "Dalaran",
    to = { { name = "The Violet Citadel", map = 1416 } }, new = true },
  { map = 1416, x = 12.11, y = 56.45, kind = "portal", side = "A", area = 279, name = "The Violet Citadel",
    to = { { area = 1519, name = "Stormwind City", map = 1453 } }, skyborne = true, new = true },

  -- Kalimdor ---------------------------------------------------------------------------------
  { map = 1439, x = 30.42, y = 40.88, kind = "boat", side = "A", area = 442, name = "Auberdine",
    to = { { area = 17203, name = "Stormwind Harbor", map = 1453 } }, new = true },
  { map = 1439, x = 32.34, y = 44.13, kind = "boat", side = "A", area = 442, name = "Auberdine",
    to = { { area = 150, name = "Menethil Harbor", map = 1437 } }, next = { area = 271, name = "Southshore" }, new = true },
  { map = 1439, x = 33.31, y = 39.82, kind = "boat", side = "A", area = 442, name = "Auberdine",
    to = { { area = 702, name = "Rut'theran Village", map = 1438 } } },
  { map = 1438, x = 54.82, y = 97.22, kind = "boat", side = "A", area = 702, name = "Rut'theran Village",
    to = { { area = 442, name = "Auberdine", map = 1439 } } },
  { map = 1445, x = 71.74, y = 56.66, kind = "boat", side = "A", area = 513, name = "Theramore Isle",
    to = { { area = 150, name = "Menethil Harbor", map = 1437 } } },
  { map = 1413, x = 63.80, y = 38.75, kind = "boat", side = "N", area = 392, name = "Ratchet",
    to = { { area = 35, name = "Booty Bay", map = 1434 } } },
  { map = 1411, x = 50.73, y = 13.30, kind = "zeppelin", side = "H", area = 1637, name = "Orgrimmar",
    to = { { area = 1497, name = "Undercity", map = 1420 }, { area = 117, name = "Grom'gol Base Camp", map = 1434 } },
    tower = true },
  { map = 1444, x = 31.01, y = 39.51, kind = "boat", side = "A", area = 1116, name = "Feathermoon Stronghold",
    to = { { area = 1108, name = "The Forgotten Coast", map = 1444 } } },
  { map = 1444, x = 43.13, y = 42.76, kind = "boat", side = "A", area = 1108, name = "The Forgotten Coast",
    to = { { area = 1116, name = "Feathermoon Stronghold", map = 1444 } } },
  { map = 1446, x = 68.47, y = 23.06, kind = "boat", side = "N", area = 977, name = "Steamwheedle Port",
    to = { { area = 16727, name = "Powderfuse Port", map = 2548 } }, new = true },
  { map = 2548, x = 80.43, y = 54.60, kind = "boat", side = "N", area = 16727, name = "Powderfuse Port",
    to = { { area = 977, name = "Steamwheedle Port", map = 1446 } }, new = true },
  { map = 1412, x = 34.64, y = 25.85, kind = "skycutter", side = "H", area = 17045, name = "Skywatcher Plateau",
    to = { { area = 16638, name = "Valanaar", map = 2521 } }, new = true },

  -- Zephras Isle -----------------------------------------------------------------------------
  { map = 2521, x = 65.84, y = 83.73, kind = "skycutter", side = "A", area = 16628, name = "Valanaar Skydocks",
    to = { { area = 279, name = "Dalaran", map = 1416 } }, new = true },
  { map = 2521, x = 58.07, y = 81.30, kind = "skycutter", side = "H", area = 16628, name = "Valanaar Skydocks",
    to = { { area = 17045, name = "Skywatcher Plateau", map = 1412 } }, new = true },
}
