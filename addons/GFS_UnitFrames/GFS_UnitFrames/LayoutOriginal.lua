-- Original frames: the game's own look, larger. The portrait, the name in its box above two bars of the same
-- height, the slots and buffs in a row under them, the debuffs on their right with the dispel button. The
-- player and the focus keep the game's frames.
local _, ns = ...
local Layout = ns.Layout

local RADIUS = 30.8 -- the ring's, as large next to the bars as on the player's frame
local TALL = 15.3 -- each bar
local NAME = 18 -- the name's box
local PITCH = 88 -- from a frame to the next, the row included
local SLOT, STEP = 26, 27
local CROWN = { 24, 18 }

local function place(index, _, slots)
  local box = { left = 64, top = -21.3, width = 117, life = TALL, power = TALL, name = NAME, lead = 22 }
  local portrait = { x = 31.8, y = -RADIUS, radius = RADIUS }
  local right, bottom = box.left + box.width, box.top - Layout.Height(box)
  local rowX, rowY = box.left + 1, bottom - 2.2 - SLOT / 2
  local role, nameY = box.left + 2, box.top + NAME / 2
  local name = role + Layout.ROLE + 3
  return {
    x = 0, y = -(index - 1) * PITCH, box = box, portrait = portrait, powerText = true,
    role = { role + Layout.ROLE / 2, nameY },
    name = { x = name, y = nameY, width = right - 2 - name },
    percent = { right - 3, box.top - TALL / 2 },
    crown = { portrait.x, portrait.y + RADIUS + 1, CROWN[1], CROWN[2] },
    slot = function(i) return { rowX + SLOT / 2 + (i - 1) * STEP, rowY, SLOT } end, scale = 1,
    dispel = { right + 9, bottom + 4.6, 20 }, -- over the box's bottom right corner
    buffs = { x = rowX + slots * STEP, y = rowY + Layout.BUFF / 2, most = 5, others = true, zone = rowX },
    debuffs = { x = right + 7, y = box.top + NAME - 2, most = 5 },
  }
end

Layout.Kinds.original = { gameFocus = true, place = place }
