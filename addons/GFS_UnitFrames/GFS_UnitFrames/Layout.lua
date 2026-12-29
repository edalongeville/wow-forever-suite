-- Sizes and places on the addon's frames, in units of the game's frames, from a frame's top left corner, y
-- upwards as in the game's SetPoint. What the kinds of frames share is here; each kind has its own file,
-- LayoutOriginal.lua, LayoutBars.lua and LayoutTiles.lua. To move or resize something, edit these files only.
--
-- A kind is Layout.Kinds.<name> = {
--   own = the party has a frame for the player too;
--   gameFocus = the focus keeps the game's frame, with buttons over it, else it has the addon's;
--   place = function(index, choice, slots): what is where on a frame. index: 1 to 4, 0 for the player's own;
--     choice: the settings (Party.lua); slots: how many buff slots the character has.
-- }
-- place returns {
--   x, y = the frame's, from the party's top left corner;
--   box = { left, top, width, life, power = the heights of the two bars (power 0: none), name = the height of a
--     box above them for the name, lead = how far the box goes on the left, behind the portrait };
--   portrait = { x, y, radius } or nil; role = { x, y, size or nil };
--   percent = { x, y of its right end, or of its left one with "LEFT" }, wordScale = the size of "Offline" there;
--   name = { x, y, width, short = its width next to "Offline", lines, scale };
--   crown = { x, y, width, height } or nil; powerText = the power is also in %;
--   slot = function(i): { x, y, size } of the centre of a buff slot, nil for none; scale = the slots' and buffs';
--   kept = the same for the buff kept on one ally, after the slots (added by Party.Where), nil for none;
--   dispel = { x, y, size }, labelWidth = of the name under it, nil for none;
--   buffs = { x, y, most, others = everyone else's open after them, zone = x where the mouse may cross to them };
--   debuffs = { most }, before the buffs, with newLine in a line under them, with x, y at a place of their own;
--   detail = { x, y, zone } = where all of them open instead of everyone else's buffs, or nil.
-- }
local _, ns = ...

local Layout = { Kinds = {} }
ns.Layout = Layout

Layout.EDGE = 3 -- how far the edges are drawn around the box
Layout.LINE = 2.97 -- between the two bars
Layout.SLOT, Layout.BUFF, Layout.OTHER, Layout.DISPEL = 24, 17, 14, 27
Layout.RING = 0.82 -- how much of a round button's size its ring fills, measured in game
Layout.CLOSE = 2.5 -- what is seen between two round buttons side by side, or between one and a frame
local DISPEL_STEP = 28 -- from a dispel button to the next in their line: as close as the names under them allow
Layout.BUFF_GAP = 3
Layout.LINES = 4 -- between a line of buffs and the next, where the time left is written
Layout.ROLE = 13 -- the role icon
Layout.PORTRAIT = 20 -- the ring's radius in compact frames

local EDGE, LINE = Layout.EDGE, Layout.LINE
local PERCENT, WORD = 32, 50 -- the room for the %, for "Offline" in its place
local CROWN = { worn = { 20, 15, 2 }, corner = { 16, 12, 2 } } -- width, height, how far up

function Layout.Height(box) return box.life + (box.power > 0 and LINE + box.power or 0) end

-- The leader's crown: worn by the portrait; without one, smaller, on the box's top right corner.
function Layout.Crown(box, portrait)
  local crown = portrait and CROWN.worn or CROWN.corner
  if portrait then return { portrait.x, portrait.y + portrait.radius + crown[3], crown[1], crown[2] } end
  return { box.left + box.width - 10, box.top + crown[3], crown[1], crown[2] }
end

-- The role, the name and the % in one line, in the middle of the health bar. options: portrait, over the bar's
-- left end; noRole; nameEnd, where the name stops, before the % by default.
function Layout.OneLine(place, options)
  local box = place.box
  local right, y = box.left + box.width, box.top - box.life / 2
  local start = box.left + (options.portrait and 9 or 3)
  local name = start + (options.noRole and 0 or Layout.ROLE + 3)
  local width = (options.nameEnd or right - 2 - PERCENT) - name
  place.role = { start + Layout.ROLE / 2, y }
  place.name = { x = name, y = y, width = width, short = width - (WORD - PERCENT) }
  place.percent = { right - 3, y }
  return place
end

-- All the dispel buttons are in one line under the frames, the player's first, then the members in their
-- order: always at the same place. left: where the line starts; line: the y of its middle; x, y: the frame's.
-- Returns the button's place, and the width of its name.
function Layout.DispelInLine(index, left, line, x, y)
  return { left + DISPEL_STEP * (index + 0.5) - x, line - y, Layout.DISPEL }, DISPEL_STEP - 1
end

function Layout.Kind(choice) return Layout.Kinds[choice.mode] or Layout.Kinds.original end

-- The addon's focus frame: the oath, the portrait, for the clicks of the game's frame, the box, all its buffs
-- under it, and the focus's own target on its right, level with it, a little smaller; enemies have long names:
-- in two lines, written smaller.
do
  local box = { left = 61, top = -12, width = 156, life = 25, power = 10 }
  local middle = box.top - Layout.Height(box) / 2
  local portrait = { x = 48, y = middle, radius = Layout.PORTRAIT }
  local target = Layout.OneLine({
    x = 235, y = -13, box = { left = EDGE, top = -EDGE, width = 138, life = 30, power = 0 },
  }, { noRole = true })
  target.name.lines, target.name.scale = 2, 90
  target.crown = Layout.Crown(target.box)
  Layout.FOCUS = Layout.OneLine({
    box = box, portrait = portrait, powerText = true, crown = Layout.Crown(box, portrait),
    oath = { 14, middle, 27 },
    buffs = { x = box.left, y = -56, line = 156 },
    target = target,
  }, { portrait = portrait })
end
-- Over the game's focus frame: the oath, at the bottom of the portrait's ring, left of the level, and how far
-- above the health bar the clicks on the name reach.
Layout.GAME_FOCUS = { oath = { 174, -79.5, 28 }, nameClick = 18 }

-- The mini frames (Mini.lua), side by side: the role and the first name on one line, the % under it, the
-- dispel button in the corner of the bar. index: 0 for the player, 1 to 4 for the members.
do
  local WIDTH, LIFE, GAP = 62, 31, 1 -- high enough for the button to be clear of the name
  local STEP = WIDTH + 2 * EDGE + GAP
  local ROLE, BUTTON = 10, 19
  Layout.MINI_WIDTH, Layout.MINI_HEIGHT = 5 * STEP - GAP, LIFE + 2 * EDGE

  function Layout.Mini(index)
    local box = { left = EDGE, top = -EDGE, width = WIDTH, life = LIFE, power = 0 }
    local right, bottom, line = box.left + WIDTH, box.top - LIFE, box.top - 8
    local name = box.left + 2 + ROLE + 2
    local ring = BUTTON * Layout.RING / 2
    return {
      x = index * STEP, y = 0, box = box,
      role = { box.left + 2 + ROLE / 2, line, ROLE },
      name = { x = name, y = line, width = right - 1 - name },
      percent = { box.left + 3, bottom + 1 + ring, "LEFT" }, wordScale = 0.7,
      dispel = { right - 1 - ring, bottom + 1 + ring, BUTTON },
    }
  end
end
