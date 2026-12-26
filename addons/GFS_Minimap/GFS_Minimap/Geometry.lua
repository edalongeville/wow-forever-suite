-- Where everything goes, as numbers: no game API here, so the specs can check that nothing overlaps.
-- Offsets are from the top centre of the minimap's frame (x to the right, y upwards), in its units.
-- "scale" is the minimap size of Edit Mode (0.5 to 2): the game scales the map, not its header.
local _, ns = ...

local G = {
  BAR_WIDTH = 196, BAR_HEIGHT = 34, -- the region and the place under it
  TEXT_PADDING = 8,
  BUTTON = 23,                      -- tracking and calendar
  RADIUS = 107,                     -- the round frame
  NORTH_SIZE = 256,                 -- the north marker's picture, as large as the map
  -- From the map's centre down to the coordinates. Measured on screen: the game's frame art has a
  -- transparent border, so its size says nothing about what is seen.
  MAP_BOTTOM = 117,
  MOON = 34,                        -- the day and night disc, as seen (the game does not scale it)
  ICON = 26,                        -- the column of addons' buttons: as wide as one, and from one to the next
  COMPARTMENT = 22,                 -- the add-ons button, 1 unit over the calendar
  MAIL_WIDTH = 32, MAIL_HEIGHT = 24,
  MAP_GAP = 2,                      -- below the coordinates
  EYE_X = -68, EYE_Y = -68, EYE_SIZE = 45, -- the group finder's eye (Blizzard's place, from the map's centre)
  CLOCK_WIDTH = 40, CLOCK_HEIGHT = 16,
}
ns.Geometry = G

-- under: Edit Mode's "header underneath". Tracking and calendar are on each side of the bar in both.
function G.Compute(scale, under)
  -- The ring and the column of addons' buttons on its right, both scaled with the map, fit under the
  -- bar and its two buttons at 100%. On a larger map the bar grows to stay as wide as them.
  local column = G.ICON * scale
  local width = math.max(G.BAR_WIDTH + 2 * G.BUTTON, 2 * G.RADIUS * scale + column)
  local barWidth = width - 2 * G.BUTTON
  local body = under and 0 or -G.BAR_HEIGHT -- the top of the ring
  local mapCenter = body - G.RADIUS * scale
  local below = mapCenter - G.MAP_BOTTOM * scale - G.MAP_GAP
  local barTop = under and below or 0
  local side = barWidth / 2 + G.BUTTON / 2
  local height = -(under and barTop - G.BAR_HEIGHT or below)
  -- the calendar and the add-ons button are above the column, or below it when under
  local header = G.BUTTON + G.COMPARTMENT
  return {
    scale = scale,
    barWidth = barWidth,
    barTop = barTop,
    buttonY = barTop - G.BUTTON / 2,
    trackingX = -side,
    calendarX = side,
    -- in the corners between the ring and the bar (or the top of the frame): the disc on the left,
    -- new mail on the right
    moonX = -width / 2 + G.MOON / 2,
    moonY = body - G.MOON / 2,
    mailX = barWidth / 2 - G.MAIL_WIDTH,
    mailY = under and barTop + 1 + G.MAIL_HEIGHT or body - 1,
    mapX = -column / 2,
    mapCenter = mapCenter,
    columnX = width / 2 - column / 2,
    columnTop = under and 0 or -header,
    columnBottom = under and barTop + G.COMPARTMENT or -height,
    width = width,
    height = height,
  }
end

-- The column's first centre and the distance to the next one, for count buttons. They get closer when
-- there are too many for the height (more than 8 at 100%).
function G.Column(geometry, count)
  local size = G.ICON * geometry.scale
  local room = geometry.columnTop - geometry.columnBottom - size
  return geometry.columnTop - size / 2, math.min(size, room / math.max(1, count - 1))
end

-- The clock's centre from the middle of the map's bottom edge: across the ring, above the
-- coordinates, and pushed right on a small map when it would touch the group finder's eye.
function G.Clock(scale, eyeScale)
  local x = G.EYE_X * scale + G.EYE_SIZE / 2 * (eyeScale or 1) + G.CLOCK_WIDTH / 2
  return math.max(0, x), 1 + G.CLOCK_HEIGHT / 2 - 8 * scale
end
