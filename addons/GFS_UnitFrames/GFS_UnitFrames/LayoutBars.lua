-- Compact bars, one under the other, the player's on top. choice.buffs: "right" of the bar, in two lines, or
-- "below" it, in one; choice.portrait: with portraits.
local _, ns = ...
local Layout = ns.Layout
local EDGE, SLOT, BUFF, DISPEL = Layout.EDGE, Layout.SLOT, Layout.BUFF, Layout.DISPEL

local STEP = SLOT * Layout.RING + Layout.CLOSE -- from a slot to the next
local CLEAR = SLOT * (1 - Layout.RING) / 2 -- around a slot's ring, inside its size

local function place(index, choice, slots)
  local below = choice.buffs == "below"
  local box = { left = choice.portrait and 33 or EDGE, top = -EDGE, width = 156,
    life = below and 22 or 25, power = 10 }
  local height = Layout.Height(box)
  local right, middle = box.left + box.width, box.top - height / 2
  local portrait = choice.portrait and { x = Layout.PORTRAIT, y = middle, radius = Layout.PORTRAIT } or nil
  local rowX, rowY = right + EDGE + Layout.CLOSE - CLEAR, middle
  if below then rowX, rowY = box.left - EDGE - CLEAR, box.top - height - EDGE - SLOT / 2 end
  -- the middle of the two lines, or of the only one, is the slots'
  local top = below and rowY + BUFF / 2 or rowY + BUFF + Layout.LINES / 2
  local pitch = height + 2 * EDGE + (below and SLOT + 3 or portrait and 2 or 1)
  local first = choice.noOwn and 1 or 0 -- whose frame is on top
  local y = (first - index) * pitch
  local dispel, labelWidth = Layout.DispelInLine(index - first, 0,
    (first - 5) * pitch - (below and 4 or 1) - DISPEL / 2, 0, y)
  return Layout.OneLine({
    x = 0, y = y, box = box, portrait = portrait, powerText = true, crown = Layout.Crown(box, portrait),
    slot = function(i) return { rowX + SLOT / 2 + (i - 1) * STEP, rowY, SLOT } end, scale = 1,
    dispel = dispel, labelWidth = labelWidth,
    buffs = { x = rowX + slots * STEP + CLEAR, y = top, most = 5, others = true, zone = not below and right or nil },
    debuffs = { most = below and 3 or 5, newLine = not below },
  }, { portrait = portrait })
end

Layout.Kinds.bars = { own = true, place = place }
