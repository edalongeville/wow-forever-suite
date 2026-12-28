-- The look of the party's frames, drawn from the art of the player's own: same style, but larger.
-- The party's own art is small, and blurred once stretched.
--
-- The ring is one piece, cut out by a round mask. The box of the name and the bars is in pieces: its
-- edges keep their thickness, only the plain parts between two edges are stretched.
local _, ns = ...
local Try, Layout = ns.Try, ns.PartyLayout

local PartyArt = {}
ns.PartyArt = PartyArt

-- Places in the player's frame, measured on screen, in its units, y downwards.
local ART = {
  ring = { x = 53.3, y = 49.3, radius = 32.5 },
  portrait = { x = 54, y = 49, size = 60 },
  -- the box: its top edge, then the ends of the health and mana bars, up and down, left and right
  top = 25.4, health = 46.7, healthEnd = 59.4, mana = 62.7, manaEnd = 70.1, left = 89.7, right = 209.2,
}
local RING_SCALE = Layout.ring.radius / ART.ring.radius
local EDGES = Layout.EDGES

-- atlas, and where the game puts it: its centre, or its top left corner. layer, level: of the box.
-- glow: how much further than the ring it goes. overPortrait: its host is above the portrait, so the
-- part of the box that goes behind the portrait is left out.
local PICTURES = {
  frame = { atlas = "UI-HUD-UnitFrame-Player-PortraitOn", centre = { 116, 50 },
    layer = "BACKGROUND", level = -8, glow = 0 },
  threat = { atlas = "UI-HUD-UnitFrame-Player-PortraitOn-InCombat", centre = { 116, 50 },
    layer = "BACKGROUND", level = -7, glow = 3 },
  debuff = { atlas = "UI-HUD-UnitFrame-Player-PortraitOn-Status", corner = { 17, 14 },
    layer = "ARTWORK", level = 1, glow = 3, overPortrait = true },
}

-- A band is a stretch of the art, from .. to, and where it goes on the frame, at .. till.
--
-- An edge of the box: known in the art is drawn at place, the rest around it at the edges' size.
local function edge(from, to, known, place)
  return { from = from, to = to, at = place + (from - known) * EDGES, till = place + (to - known) * EDGES }
end

local bars, box = Layout.bars, Layout.box
local START, END = 0, 999 -- the art's ends, whatever its size
local ROWS = {
  edge(START, 30, ART.top, box.top),
  edge(41, 48, ART.health, bars.health),
  edge(58, 64, ART.healthEnd, bars.health + bars.tall),
  edge(69, END, ART.manaEnd, box.bottom),
}
local COLUMNS = { edge(86.2, 92, ART.left, bars.left), edge(205, END, ART.right, bars.right) }
-- Between the ring and the upright left of the bars: a strip of the art clear of its ring, widened.
local PANEL = { from = 85.2, to = 86.2, at = box.panel, till = COLUMNS[1].at }

-- The edges and the bands between them, for an art that goes from first to last.
local function withStretched(edges, first, last)
  local bands = {}
  for i, e in ipairs(edges) do
    local before = edges[i - 1]
    if before then
      bands[#bands + 1] = { from = before.to, to = e.from, at = before.till, till = e.at }
    end
    local from, to = math.max(e.from, first), math.min(e.to, last)
    bands[#bands + 1] = { from = from, to = to, at = e.at + (from - e.from) * EDGES,
      till = e.till + (to - e.to) * EDGES }
  end
  return bands
end

-- The ring's band in one direction, for an art that goes from first to last.
local function ringBand(axis, radius, first, last)
  local centre, place = ART.ring[axis], Layout.ring[axis]
  local from, to = math.max(first, centre - radius), math.min(last, centre + radius)
  return { from = from, to = to, at = place + (from - centre) * RING_SCALE, till = place + (to - centre) * RING_SCALE }
end

-- The picture's place in the game's files and in the player's frame; nil where the client lacks it.
local function find(picture)
  local info = Try(C_Texture.GetAtlasInfo, picture.atlas)
  local file = info and (info.file or info.filename)
  if not file or info.width <= 0 or info.height <= 0 then return nil end
  local w, h, centre, corner = info.width, info.height, picture.centre, picture.corner
  return {
    file = file, w = w, h = h,
    x = centre and centre[1] - w / 2 or corner[1], y = centre and centre[2] - h / 2 or corner[2],
    left = info.leftTexCoord, across = info.rightTexCoord - info.leftTexCoord,
    top = info.topTexCoord, down = info.bottomTexCoord - info.topTexCoord,
  }
end

local function drawPiece(host, art, layer, level, column, row)
  local piece = host:CreateTexture(nil, layer, nil, level)
  piece:SetTexture(art.file)
  Try(piece.SetSnapToPixelGrid, piece, false) -- as the game does for this art
  Try(piece.SetTexelSnappingBias, piece, 0)
  local function u(x) return art.left + art.across * (x - art.x) / art.w end
  local function v(y) return art.top + art.down * (y - art.y) / art.h end
  piece:SetTexCoord(u(column.from), u(column.to), v(row.from), v(row.to))
  piece:SetPoint("TOPLEFT", host, "TOPLEFT", column.at, -row.at)
  piece:SetSize(column.till - column.at, row.till - row.at)
  piece:Hide()
  return piece
end

local function ringMask(host, radius)
  local mask = host:CreateMaskTexture()
  mask:SetAtlas("CircleMask", false, nil, nil, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
  mask:SetSize(radius * 2 * RING_SCALE, radius * 2 * RING_SCALE)
  mask:SetPoint("CENTER", host, "TOPLEFT", Layout.ring.x, -Layout.ring.y)
  return mask
end

-- Draws one of the pictures ("frame", "threat", "debuff") on a frame of the party's size. Returns its
-- pieces, hidden, the ring last; nil where the client lacks the art.
function PartyArt.Draw(name, host)
  local picture = PICTURES[name]
  local art = find(picture)
  if not art then return nil end
  local right, bottom = art.x + art.w, art.y + art.h
  local pieces = {}

  local columns, rows = withStretched(COLUMNS, art.x, right), withStretched(ROWS, art.y, bottom)
  if not picture.overPortrait then columns[#columns + 1] = PANEL end
  for _, column in ipairs(columns) do
    for _, row in ipairs(rows) do
      pieces[#pieces + 1] = drawPiece(host, art, picture.layer, picture.level, column, row)
    end
  end

  local radius = ART.ring.radius + picture.glow
  local ring = drawPiece(host, art, "ARTWORK", 2,
    ringBand("x", radius, art.x, right), ringBand("y", radius, art.y, bottom))
  ring:AddMaskTexture(ringMask(host, radius))
  pieces[#pieces + 1] = ring
  return pieces
end

-- The portrait's place in the ring, as in the player's: x, y of its top left corner, and its size.
function PartyArt.Portrait()
  local size = ART.portrait.size * RING_SCALE
  return Layout.ring.x + (ART.portrait.x - ART.ring.x) * RING_SCALE - size / 2,
    Layout.ring.y + (ART.portrait.y - ART.ring.y) * RING_SCALE - size / 2, size
end
