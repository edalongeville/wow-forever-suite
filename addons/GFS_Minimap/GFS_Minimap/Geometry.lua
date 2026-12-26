-- Where everything goes, as numbers: no game API here, so the specs can check that nothing overlaps.
-- Offsets are from the top centre of the minimap's frame (x to the right, y upwards), in its units.
-- "scale" is the minimap size of Edit Mode (0.5 to 2): the game scales the map, not its header.
local _, ns = ...

local G = {
  BAR_WIDTH = 196, BAR_HEIGHT = 34, -- two lines of GameFontHighlightSmall
  TEXT_PADDING = 8,
  BUTTON = 23,                      -- tracking and calendar
  RADIUS = 107,                     -- the round frame
  -- From the map's centre: up to the frame's pointer, down to the coordinates. Measured on screen: the
  -- game's frame art has a transparent border, so its size says nothing about what is seen.
  MAP_TOP = 116, MAP_BOTTOM = 117,
  MAP_GAP = 2,
  MARGIN = 12,                      -- addons' buttons stick out of the ring: not cut at the screen's edge
  EYE_X = -68, EYE_Y = -68, EYE_SIZE = 45, -- the group finder's eye (Blizzard's place, from the map's centre)
  CLOCK_WIDTH = 40, CLOCK_HEIGHT = 16,
}
ns.Geometry = G

-- under: Edit Mode's "header underneath". Tracking and calendar are on each side of the bar in both.
function G.Compute(scale, under)
  local barWidth = G.BAR_WIDTH * math.max(1, scale)
  local mapCenter = (under and 0 or -G.BAR_HEIGHT) - G.MAP_GAP - G.MAP_TOP * scale
  local below = mapCenter - G.MAP_BOTTOM * scale - G.MAP_GAP
  local barTop = under and below or 0
  local side = barWidth / 2 + G.BUTTON / 2
  return {
    barWidth = barWidth,
    barTop = barTop,
    buttonY = barTop - G.BUTTON / 2,
    trackingX = -side,
    calendarX = side,
    -- new mail: past the bar's end, on the map's side (its top edge, or its bottom edge when under)
    mailX = -side - G.BUTTON / 2,
    mailY = under and barTop + 1 or barTop - G.BAR_HEIGHT - 1,
    mapCenter = mapCenter,
    width = math.max(barWidth + 2 * G.BUTTON, 2 * (G.RADIUS * scale + G.MARGIN)),
    height = -(under and barTop - G.BAR_HEIGHT or below),
  }
end

-- The clock's centre from the middle of the map's bottom edge: across the ring, above the
-- coordinates, and pushed right on a small map when it would touch the group finder's eye.
function G.Clock(scale, eyeScale)
  local x = G.EYE_X * scale + G.EYE_SIZE / 2 * (eyeScale or 1) + G.CLOCK_WIDTH / 2
  return math.max(0, x), 1 + G.CLOCK_HEIGHT / 2 - 8 * scale
end
