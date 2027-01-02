-- The level range of each region of WoW: Forever, by uiMapID: { lowest, highest }.
-- The game has none to give (C_Map.GetMapLevels answers 0 on Forever). How these were chosen:
-- SPEC.md, "Region levels". Cities and Moonglade have no range.
local _, ns = ...

ns.ZONE_LEVELS = {
  -- Eastern Kingdoms
  [1416] = { 27, 39 }, -- Alterac Mountains
  [1417] = { 30, 40 }, -- Arathi Highlands
  [1418] = { 36, 45 }, -- Badlands
  [1419] = { 45, 55 }, -- Blasted Lands
  [1420] = { 1, 12 }, -- Tirisfal Glades
  [1421] = { 10, 20 }, -- Silverpine Forest
  [1422] = { 50, 57 }, -- Western Plaguelands
  [1423] = { 54, 60 }, -- Eastern Plaguelands
  [1424] = { 20, 31 }, -- Hillsbrad Foothills
  [1425] = { 41, 50 }, -- The Hinterlands
  [1426] = { 1, 12 }, -- Dun Morogh
  [1427] = { 45, 50 }, -- Searing Gorge
  [1428] = { 50, 59 }, -- Burning Steppes
  [1429] = { 1, 10 }, -- Elwynn Forest
  [1430] = { 55, 60 }, -- Deadwind Pass
  [1431] = { 20, 30 }, -- Duskwood
  [1432] = { 10, 18 }, -- Loch Modan
  [1433] = { 15, 25 }, -- Redridge Mountains
  [1434] = { 30, 45 }, -- Stranglethorn Vale
  [1435] = { 36, 43 }, -- Swamp of Sorrows
  [1436] = { 10, 18 }, -- Westfall
  [1437] = { 20, 30 }, -- Wetlands
  [2548] = { 36, 44 }, -- Riverglades (new in Forever)
  -- Kalimdor
  [1411] = { 1, 10 }, -- Durotar
  [1412] = { 1, 10 }, -- Mulgore
  [1413] = { 10, 25 }, -- The Barrens
  [1438] = { 1, 12 }, -- Teldrassil
  [1439] = { 11, 19 }, -- Darkshore
  [1440] = { 19, 30 }, -- Ashenvale
  [1441] = { 25, 35 }, -- Thousand Needles
  [1442] = { 15, 25 }, -- Stonetalon Mountains
  [1443] = { 30, 39 }, -- Desolace
  [1444] = { 41, 50 }, -- Feralas
  [1445] = { 35, 45 }, -- Dustwallow Marsh
  [1446] = { 40, 50 }, -- Tanaris
  [1447] = { 45, 55 }, -- Azshara
  [1448] = { 48, 55 }, -- Felwood
  [1449] = { 48, 55 }, -- Un'Goro Crater
  [1451] = { 55, 60 }, -- Silithus
  [1452] = { 54, 60 }, -- Winterspring
  [2482] = { 55, 60 }, -- Mount Hyjal (new in Forever)
  [2652] = { 38, 45 }, -- Shen'dralas (new in Forever)
  -- its own map
  [2521] = { 1, 12 }, -- Zephras Isle (new in Forever)
}
