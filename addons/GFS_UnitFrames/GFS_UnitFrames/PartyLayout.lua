-- Where everything is on the party's frames once the addon has enlarged them: the only place to edit to
-- move or resize something there.
--
-- From the frame's top left corner, x to the right. y is downwards for the bars and the art; upwards,
-- as in the game's SetPoint, for what is written { x, y, ... } with a negative y.
local _, ns = ...

local Layout = {}
ns.PartyLayout = Layout

-- The size of the edges, next to the player's frame, whose art it is.
Layout.EDGES = 0.9

-- The bars, of the same height. In the game the health bar is 70 long; "Cover Copperhead" fits in the
-- name's box at this length. The line between the two is 3.3 thick on the player's frame.
local bars = { left = 64, right = 181, tall = 15.3, health = 13 }
bars.mana = bars.health + bars.tall + 3.3 * Layout.EDGES
Layout.bars = bars

-- The box around the name and the bars. panel: its left end, behind the ring.
Layout.box = { top = -5, bottom = bars.mana + bars.tall, panel = 42 }

-- The portrait's ring, as large next to the bars as on the player's frame.
Layout.ring = { x = 31.8, y = 22.5, radius = 30.8 }

Layout.name = { bars.left + 1, 2.5, width = 102 }
Layout.nameClick = 16 -- how far above the bars the click on the name reaches
Layout.role = { bars.right - 2, 2.5 } -- its top right corner
Layout.leader = { 7, 1 } -- from the middle of the frame's top edge
Layout.pet = { 40, -52 }

-- Right of the bars: the game's debuffs, then the dispel button over the box's corner, and past it the
-- game's "not here" icon.
Layout.debuffs = { bars.right + 7, 0 }
Layout.dispel = { bars.right + 9, -42, 20 }
Layout.away = { bars.right + 31, -2 }

-- Under the bars: the buff slots, which touch the box's lower edge as on the player's frame, then the
-- buffs, level with their middle.
local row = { left = bars.left + 1, top = -48.8, slot = 26, step = 27, buff = 18 }
row.buffs = row.top - (row.slot - row.buff) / 2
row.petShown = 21 -- how much lower with the game's party pets, which are there
Layout.row = row

Layout.between = 25 -- more room than the game's between two frames, for that row
