-- Compact tiles: the player's own on top, over the whole width, and the members in two columns under it. The
-- slots and buffs are inside, as many as fit; all of them open on the right of the tiles with the mouse over one.
local _, ns = ...
local Layout = ns.Layout
local EDGE, LINE, DISPEL = Layout.EDGE, Layout.LINE, Layout.DISPEL

local TILE, GAP = 105, 1
local LIFE, OWN_LIFE, POWER = 36, 24, 6
local COLUMN = TILE + 2 * EDGE + GAP
local ROW = LIFE + LINE + POWER + 2 * EDGE + GAP
local OWN_HEIGHT = OWN_LIFE + LINE + POWER + 2 * EDGE + GAP
local OWN_ROW = 108 -- where the slots start on the player's tile, after the name
local STEP = Layout.SLOT + 4 -- from a slot to the next
local INSIDE = 0.72 -- the size of the slots and buffs
local DETAIL = 6 -- from the tiles to what opens on their right

local function place(index, choice, slots)
  local above = choice.noOwn and 0 or OWN_HEIGHT -- the player's tile
  local own = index == 0
  local box = { left = EDGE, top = -EDGE, width = own and COLUMN + TILE or TILE,
    life = own and OWN_LIFE or LIFE, power = POWER }
  local x, y = 0, 0
  if not own then x, y = (index - 1) % 2 * COLUMN, -above - math.floor((index - 1) / 2) * ROW end
  local right = box.left + box.width

  -- the slots and buffs at the bottom left of the health bar; on the player's wide one, in its middle
  local slot, step, buff = Layout.SLOT * INSIDE, STEP * INSIDE, Layout.BUFF * INSIDE
  local rowX = box.left + (own and OWN_ROW or 2)
  local rowY = own and box.top - box.life / 2 or box.top - box.life + slot / 2 + 1
  local room = box.width - 34 - (own and OWN_ROW or 0) - slots * step
  local free = math.floor(room / ((Layout.BUFF + Layout.BUFF_GAP) * INSIDE))
  local debuffs = math.max(0, math.min(2, free))

  local dispel, labelWidth = Layout.DispelInLine(choice.noOwn and index - 1 or index, EDGE,
    -above - 2 * ROW - 1 - DISPEL / 2, x, y)
  local edge = COLUMN + TILE + 2 * EDGE - x -- the right of all the tiles
  local result = Layout.OneLine({
    x = x, y = y, box = box, crown = Layout.Crown(box),
    slot = function(i) return { rowX + slot / 2 + (i - 1) * step, rowY, Layout.SLOT } end, scale = INSIDE,
    dispel = dispel, labelWidth = labelWidth,
    buffs = { x = rowX + slots * step, y = rowY + buff / 2, most = math.max(0, math.min(5, free - debuffs)) },
    debuffs = { most = debuffs },
    -- at the same place for all, by the members' first row
    detail = { x = edge + DETAIL, y = -above - EDGE - y, zone = edge },
  }, { nameEnd = own and rowX - 2 or nil })
  if not own then -- two lines: the name at the top, the % at the bottom right
    result.role[2], result.name.y = box.top - 9, box.top - 9
    result.name.width, result.name.short = right - 2 - result.name.x, nil
    result.percent[2] = box.top - box.life + 10
  end
  return result
end

Layout.Kinds.tiles = { own = true, place = place }
