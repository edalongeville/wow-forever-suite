-- Where everything goes, as numbers: no game API here, so the specs can check that nothing overlaps.
-- Offsets are from the top centre of the minimap's frame (x to the right, y upwards), in its units.
-- "scale" is the minimap size of Edit Mode (0.5 to 2): the game scales the map, not its header.
local _, ns = ...

local G = {
  BAR_WIDTH = 196, BAR_HEIGHT = 34, -- the region and the place under it
  TEXT_PADDING = 8,
  BUTTON = 23,                      -- tracking and calendar
  RADIUS = 107,                     -- the round frame
  MAP_HALF = 99,                    -- the map itself, under the ring: half its size
  NORTH_SIZE = 256,                 -- the north marker's picture, as large as the map
  MOON = 34,                        -- the day and night disc, as seen (the game does not scale it)
  MOON_OVERLAP = 5,                 -- how far it goes over the ring
  MOON_TURN = math.rad(5),          -- clockwise around the ring, from the place where it touches the bar
  ICON = 26,                        -- the column of addons' buttons: as wide as one, and from one to the next
  OVERHANG = 14,                    -- how far the column goes past the ring
  ICON_MIN = 16,                    -- how small they get when there are many
  COMPARTMENT = 22,                 -- the add-ons button, 1 unit over the calendar
  -- The mail icon: its size, and its centre from the top left of its frame (32 x 24), as seen.
  MAIL_WIDTH = 27, MAIL_HEIGHT = 19, MAIL_X = 14, MAIL_Y = -12,
  MAIL_DROP = 4,                    -- from the bar, or from the top of the frame, to the mail icon
  MAP_GAP = 2,                      -- below the clock
  -- The group finder's eye, from the map's centre: centred on the ring's outer edge (the game: -68, -68).
  EYE_X = -76, EYE_Y = -76, EYE_SIZE = 45,
  CLOCK_WIDTH = 52, CLOCK_WIDTH_12H = 76, CLOCK_HEIGHT = 20, -- "02:44" or "02:44 AM"
  COORDS_GAP = 5,                   -- between the clock and the coordinates
}
ns.Geometry = G

-- under: Edit Mode's "header underneath". Tracking and calendar are on each side of the bar in both.
function G.Compute(scale, under)
  -- The map is centred under the bar. The column of addons' buttons is at the right edge of the frame,
  -- over the side of the ring, and fits under the bar and its two buttons at 100%. On a larger map the
  -- bar grows to stay as wide as them.
  local column = G.ICON * scale
  local width = math.max(G.BAR_WIDTH + 2 * G.BUTTON, 2 * (G.RADIUS + G.OVERHANG) * scale)
  local barWidth = width - 2 * G.BUTTON
  local body = under and 0 or -G.BAR_HEIGHT -- the top of the ring
  local mapCenter = body - G.RADIUS * scale
  local below = mapCenter - G.RADIUS * scale - 1 - G.CLOCK_HEIGHT / 2 - G.MAP_GAP
  local barTop = under and below or 0
  local side = barWidth / 2 + G.BUTTON / 2
  -- the disc, on the ring: at the height where it goes as much over the bar (or up to the top of the
  -- frame), then turned a little to the right
  local moonY = body - G.MOON / 2 + (under and 0 or G.MOON_OVERLAP)
  local moonToMap = G.RADIUS * scale + G.MOON / 2 - G.MOON_OVERLAP
  local moonAngle = math.acos((moonY - mapCenter) / moonToMap) + G.MOON_TURN -- from the top
  local height = -(under and barTop - G.BAR_HEIGHT or below)
  -- above the column: the calendar and the add-ons button, or the disc when under
  local header = G.BUTTON + G.COMPARTMENT
  return {
    scale = scale,
    barWidth = barWidth,
    barTop = barTop,
    buttonY = barTop - G.BUTTON / 2,
    trackingX = -side,
    calendarX = side,
    moonX = moonToMap * math.sin(moonAngle),
    moonY = mapCenter + moonToMap * math.cos(moonAngle),
    -- the top left of the mail's frame: its icon is just under the bar, as far left as the disc is right
    mailX = -moonToMap * math.sin(moonAngle) - G.MAIL_X,
    mailY = body - G.MAIL_DROP - G.MAIL_HEIGHT / 2 - G.MAIL_Y,
    mapCenter = mapCenter,
    columnX = width / 2 - column / 2,
    columnTop = -header,
    columnBottom = under and barTop + G.COMPARTMENT or -height,
    width = width,
    height = height,
  }
end

-- The column for count buttons, never taller than its place: the first centre, the distance to the
-- next one, and the buttons' scale. At 100%: 8 buttons at full size, up to 13 smaller, and more than
-- that overlap (smaller still, they could not be read nor clicked).
function G.Column(geometry, count)
  local room = geometry.columnTop - geometry.columnBottom
  local full = G.ICON * geometry.scale
  local shrink = math.max(G.ICON_MIN / G.ICON, math.min(1, room / (full * math.max(1, count))))
  local size = full * shrink
  return geometry.columnTop - size / 2, math.min(size, (room - size) / math.max(1, count - 1)), shrink
end

-- The clock's centre from the middle of the map's bottom edge: on the outside of the ring, which its
-- top half covers, and pushed right on a small map when it would touch the group finder's eye.
function G.Clock(scale, eyeScale, width)
  local x = G.EYE_X * scale + G.EYE_SIZE / 2 * (eyeScale or 1) + (width or G.CLOCK_WIDTH) / 2
  return math.max(0, x), (G.MAP_HALF - G.RADIUS) * scale - 1
end
