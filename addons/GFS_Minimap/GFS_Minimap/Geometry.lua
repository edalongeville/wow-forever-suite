-- Where everything goes, as numbers: no game API here, so the specs can check that nothing overlaps.
-- Offsets are from the top centre of the minimap's frame (x to the right, y upwards), in its units.
-- "scale" is the minimap size of Edit Mode (0.5 to 2): the game scales the map, not its header.
local _, ns = ...

local G = {
  BAR_WIDTH = 196, BAR_HEIGHT = 34, -- the region and the place under it
  TEXT_PADDING = 8,
  BUTTON = 23,                      -- tracking and calendar
  RADIUS = 107,                     -- the round frame
  -- From the map's centre: up to the north pointer (kept when the map rotates), down to
  -- the coordinates. Measured on screen: the game's frame art has a transparent border, so its size
  -- says nothing about what is seen.
  POINTER_TOP = 116, MAP_BOTTOM = 117,
  -- The day and night disc: its centre above the map's, its size (the game does not scale it).
  MOON_TOP = 86, MOON_SIZE = 42,
  MAP_GAP = 2,                      -- below the coordinates
  MARGIN = 12,                      -- addons' buttons stick out of the ring: not cut at the screen's edge
  EYE_X = -68, EYE_Y = -68, EYE_SIZE = 45, -- the group finder's eye (Blizzard's place, from the map's centre)
  CLOCK_WIDTH = 40, CLOCK_HEIGHT = 16,
}
ns.Geometry = G

-- under: Edit Mode's "header underneath". Tracking and calendar are on each side of the bar in both.
-- pointer: whether the round frame has its north pointer.
function G.Compute(scale, under, pointer)
  -- the bar and its buttons are as wide as a round frame that outgrows them (above 110%)
  local barWidth = math.max(G.BAR_WIDTH, 2 * G.RADIUS * scale - 2 * G.BUTTON)
  local mapTop = math.max((pointer and G.POINTER_TOP or G.RADIUS) * scale, G.MOON_TOP * scale + G.MOON_SIZE / 2)
  local mapCenter = (under and 0 or -G.BAR_HEIGHT) - mapTop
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
