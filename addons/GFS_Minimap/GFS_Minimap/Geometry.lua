-- Where everything goes, as numbers: no game API here, so the specs can check that nothing overlaps.
-- Offsets are from the top centre of the minimap's frame (x to the right, y upwards), in its units.
-- "scale" is the minimap size of Edit Mode (0.5 to 2): the game scales the map, not its header.
local _, ns = ...

local G = {
  BAR_WIDTH = 196, BAR_HEIGHT = 34, -- two lines of GameFontHighlightSmall
  TEXT_PADDING = 8,
  BUTTON = 23,                      -- tracking and calendar
  MAP_WIDTH = 215, MAP_HEIGHT = 226, RADIUS = 107, -- the round frame, its pointer included in the height
  MAP_GAP = 2,
  COORDS = 6,                       -- how far the coordinates go below the round frame
  MARGIN = 12,                      -- addons' buttons stick out of the ring: not cut at the screen's edge
  EYE_X = -68, EYE_Y = -68, EYE_SIZE = 45, -- the group finder's eye (Blizzard's place, from the map's centre)
  CLOCK_WIDTH = 40, CLOCK_HEIGHT = 16,
}
ns.Geometry = G

-- under: Edit Mode's "header underneath". The buttons then stay in the map's top corners: in the
-- bottom left one they would cover the group finder's eye.
function G.Compute(scale, under)
  local barWidth = G.BAR_WIDTH * math.max(1, scale)
  local mapHeight = G.MAP_HEIGHT * scale
  local body = under and 0 or -G.BAR_HEIGHT -- the top of the buttons
  local mapTop = body - G.MAP_GAP
  local below = mapTop - mapHeight - G.COORDS * scale
  local side = barWidth / 2 - G.BUTTON / 2
  local r = {
    barWidth = barWidth,
    barTop = under and below - G.MAP_GAP or 0,
    buttonTop = body,
    trackingX = -side,
    calendarX = side,
    mapTop = mapTop,
    mapCenter = mapTop - mapHeight / 2,
    width = math.max(barWidth, G.MAP_WIDTH * scale) + 2 * G.MARGIN,
  }
  r.height = -(under and r.barTop - G.BAR_HEIGHT or below)
  return r
end

-- The clock's centre from the middle of the map's bottom edge: across the ring, above the
-- coordinates, and pushed right on a small map when it would touch the group finder's eye.
function G.Clock(scale, eyeScale)
  local x = G.EYE_X * scale + G.EYE_SIZE / 2 * (eyeScale or 1) + G.CLOCK_WIDTH / 2
  return math.max(0, x), 1 + G.CLOCK_HEIGHT / 2 - 8 * scale
end
