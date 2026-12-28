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
Layout.SLOT, Layout.BUFF, Layout.OTHER, Layout.DISPEL = 18, 14, 12, 27
Layout.PORTRAIT = 20 -- the ring's radius

local EDGE, LINE = Layout.EDGE, Layout.LINE
local SLOT, BUFF, DISPEL = Layout.SLOT, Layout.BUFF, Layout.DISPEL
local STEP = SLOT + 2 -- from a slot to the next
Layout.BUFF_GAP = 3

function Layout.Height(box) return box.life + (box.power > 0 and LINE + box.power or 0) end

-- One bar per member, stacked. below: the buffs under the box, else on its right. slots: how many buff
-- slots the character has.
local function bar(index, below, portrait, slots)
  local box = { left = portrait and 33 or EDGE, top = -EDGE, width = 156, life = below and 23 or 27, power = 8 }
  local height = Layout.Height(box)
  local right, middle = box.left + box.width, box.top - height / 2
  local rowX, rowY = right + EDGE + DISPEL + 4, box.top - SLOT / 2
  if below then rowX, rowY = box.left, box.top - height - EDGE - SLOT / 2 end
  local pitch = height + 2 * EDGE + (below and SLOT + 3 or portrait and 2 or 1)
  local function slot(i) return { rowX + SLOT / 2 + (i - 1) * STEP, rowY, SLOT } end
  return {
    x = 0, y = -(index - 1) * pitch, box = box,
    portrait = portrait and { x = Layout.PORTRAIT, y = middle } or nil,
    slot = slot,
    dispel = { right + EDGE + DISPEL / 2, middle, DISPEL }, quiet = true,
    buffs = { x = rowX + slots * STEP, y = rowY + BUFF / 2, most = 5, others = true },
    debuffs = { x = right + EDGE + DISPEL + 4, y = box.top - height + BUFF + (below and 0 or -1), most = 3 },
  }
end

local TILE, GAP, OWN_LIFE = 105, 1, 24
local OWN_ROW = 108 -- on the player's tile, where the slots start, after the name
local COLUMN = TILE + 2 * EDGE + GAP

-- Two columns of tiles under the player's own, and all the dispel buttons in one line under them:
-- the player's first, then the members in the order of their tiles.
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
  local rowY = own and box.top - box.life / 2 or box.top - box.life + SLOT / 2 + 1
  local free = math.floor(((box.width - 34 - (own and OWN_ROW or 0)) - slots * STEP) / (BUFF + Layout.BUFF_GAP))
  local debuffs = math.max(0, math.min(2, free))
  local buffs = math.max(0, math.min(5, free - debuffs))
  local buffX = rowX + slots * STEP
  local line = -ownHeight - 2 * rowHeight - 1 - DISPEL / 2
  return {
    x = x, y = y, box = box, tile = not own, nameEnd = own and rowX - 2 or nil,
    slot = function(i) return { rowX + SLOT / 2 + (i - 1) * STEP, rowY, SLOT } end,
    dispel = { EDGE + (COLUMN + TILE) * (index + 0.5) / 5 - x, line - y, DISPEL }, label = true,
    buffs = { x = buffX, y = rowY + BUFF / 2, most = buffs },
    debuffs = { x = buffX + buffs * (BUFF + Layout.BUFF_GAP), y = rowY + BUFF / 2, most = debuffs },
  }
end

-- The place of a party member's frame, 1 to 4, or of the player's own tile, 0: x, y from the top left
-- corner of the game's PartyFrame, and what is on it. nil for the player where they have no tile.
function Layout.Party(index, choice, slots)
  if choice.mode == "tiles" then return tile(index, slots) end
  if index == 0 then return nil end
  return bar(index, choice.buffs == "below", choice.portrait, slots)
end

-- The focus: the oath, the box, the focus's own target on its right, and all its buffs under it.
Layout.FOCUS = {
  box = { left = 32, top = -12, width = 156, life = 27, power = 8 },
  oath = { 14, -12 - (27 + LINE + 8) / 2, 27 },
  buffs = { x = 32, y = -56, line = 156 },
  target = { x = 206, y = -19, box = { left = EDGE, top = -EDGE, width = 105, life = 18, power = 0 } },
}
