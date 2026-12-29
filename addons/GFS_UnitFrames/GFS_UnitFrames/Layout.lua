-- Where everything is on the addon's frames, and its size: the only place to edit to move or resize
-- something there. In units of the game's frames, from a frame's top left corner, y upwards as in the
-- game's SetPoint.
--
-- The box is the health bar and the power bar, one under the other, inside the drawn edges.
local _, ns = ...

local Layout = {}
ns.Layout = Layout

Layout.EDGE = 3 -- how far the edges are drawn around the box
Layout.LINE = 2.97 -- between the two bars
Layout.SLOT, Layout.BUFF, Layout.OTHER, Layout.DISPEL = 24, 17, 14, 27
Layout.PORTRAIT = 20 -- the ring's radius
-- the leader's crown: worn by the portrait, its middle that far above the ring's top; without portrait,
-- smaller, on the box's top right corner
Layout.CROWN = { worn = { 20, 15, 2 }, corner = { 16, 12, 2 } }

local EDGE, LINE = Layout.EDGE, Layout.LINE
local SLOT, BUFF, DISPEL = Layout.SLOT, Layout.BUFF, Layout.DISPEL
local STEP = SLOT + 4 -- from a slot to the next
Layout.BUFF_GAP = 3
Layout.LINES = 4 -- between the line of buffs and the debuffs', where the time left is written
local INSIDE = 0.72 -- the size of the slots and buffs inside a tile

function Layout.Height(box) return box.life + (box.power > 0 and LINE + box.power or 0) end

-- All the dispel buttons are in one line under the frames, the player's first, then the members in their
-- order: always at the same place. left, width: of the line; line: the y of its middle; x, y: the frame's.
local function dispel(index, left, width, line, x, y)
  return { left + width * (index + 0.5) / 5 - x, line - y, DISPEL }, width / 5 - 1
end

-- One bar each, stacked, the player's on top. below: the buffs under the box, else on its right. slots: how
-- many buff slots the character has.
local function bar(index, below, portrait, slots)
  local box = { left = portrait and 33 or EDGE, top = -EDGE, width = 156, life = below and 22 or 25, power = 10 }
  local height = Layout.Height(box)
  local right, middle = box.left + box.width, box.top - height / 2
  local rowX, rowY = right + EDGE + 4, middle
  if below then rowX, rowY = box.left, box.top - height - EDGE - SLOT / 2 end
  -- on the right there is room for two lines, the buffs then the debuffs, their middle at the box's
  local top = below and rowY + BUFF / 2 or rowY + BUFF + Layout.LINES / 2
  local pitch = height + 2 * EDGE + (below and SLOT + 3 or portrait and 2 or 1)
  local y = -index * pitch
  local button, labelWidth = dispel(index, 0, right + EDGE, -5 * pitch - (below and 4 or 1) - DISPEL / 2, 0, y)
  return {
    x = 0, y = y, box = box,
    portrait = portrait and { x = Layout.PORTRAIT, y = middle } or nil,
    slot = function(i) return { rowX + SLOT / 2 + (i - 1) * STEP, rowY, SLOT } end, scale = 1,
    dispel = button, labelWidth = labelWidth,
    buffs = { x = rowX + slots * STEP, y = top, most = 5, debuffs = below and 3 or 5, others = true,
      twoLines = not below, zone = not below and right or nil },
    powerText = true,
  }
end

local TILE, GAP, OWN_LIFE = 105, 1, 24
local OWN_ROW = 108 -- on the player's tile, where the slots start, after the name
local COLUMN = TILE + 2 * EDGE + GAP
local DETAIL = 6 -- from the tiles to the buffs shown on their right

-- Two columns of tiles under the player's own.
local function tile(index, slots)
  local own = index == 0
  local box = { left = EDGE, top = -EDGE, width = own and COLUMN + TILE or TILE,
    life = own and OWN_LIFE or 36, power = 6 }
  local ownHeight = OWN_LIFE + LINE + 6 + 2 * EDGE + GAP
  local rowHeight = 36 + LINE + 6 + 2 * EDGE + GAP
  local x, y = 0, 0
  if not own then
    x = (index - 1) % 2 * COLUMN
    y = -ownHeight - math.floor((index - 1) / 2) * rowHeight
  end
  -- the slots and buffs at the bottom left of the health bar; on the player's wide one, in its middle
  local rowX = box.left + (own and OWN_ROW or 2)
  local slot, step, buff = SLOT * INSIDE, STEP * INSIDE, BUFF * INSIDE
  local rowY = own and box.top - box.life / 2 or box.top - box.life + slot / 2 + 1
  local room = box.width - 34 - (own and OWN_ROW or 0) - slots * step
  local free = math.floor(room / ((BUFF + Layout.BUFF_GAP) * INSIDE))
  local debuffs = math.max(0, math.min(2, free))
  local buffs = math.max(0, math.min(5, free - debuffs))
  local line = -ownHeight - 2 * rowHeight - 1 - DISPEL / 2
  local button, labelWidth = dispel(index, EDGE, COLUMN + TILE, line, x, y)
  local edge = COLUMN + TILE + 2 * EDGE - x -- the right of all the tiles
  return {
    x = x, y = y, box = box, tile = not own, nameEnd = own and rowX - 2 or nil,
    slot = function(i) return { rowX + slot / 2 + (i - 1) * step, rowY, SLOT } end, scale = INSIDE,
    dispel = button, labelWidth = labelWidth,
    buffs = { x = rowX + slots * step, y = rowY + buff / 2, most = buffs, debuffs = debuffs, zone = edge,
      -- with the mouse over the tile: at the same place for all, by the members' first row
      detail = { x = edge + DETAIL, y = -ownHeight - EDGE - y } },
  }
end

-- The place of a party member's frame, 1 to 4, or of the player's own, 0: x, y from the top left
-- corner of the game's PartyFrame, and what is on it.
function Layout.Party(index, choice, slots)
  if choice.mode == "tiles" then return tile(index, slots) end
  return bar(index, choice.buffs == "below", choice.portrait, slots)
end

-- The focus: the oath, the box, the focus's own target on its right, and all its buffs under it.
Layout.FOCUS = {
  box = { left = 32, top = -12, width = 156, life = 25, power = 10 }, powerText = true,
  oath = { 14, -12 - (25 + LINE + 10) / 2, 27 },
  buffs = { x = 32, y = -56, line = 156 },
  -- level with the focus, a little smaller; enemies have long names: in two lines, written smaller
  target = { x = 206, y = -13, lines = 2, nameScale = 90,
    box = { left = EDGE, top = -EDGE, width = 138, life = 30, power = 0 } },
}
