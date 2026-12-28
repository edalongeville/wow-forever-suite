-- The look of the addon's frames: the bronze edges and the ring, cut from the art of the player's own
-- frame, so that they look like the game's.
--
-- The box is in pieces: its edges and corners keep their thickness, only the plain parts between them
-- are stretched. Its left end is the right one, mirrored. The ring is one piece, cut out by a round mask.
local _, ns = ...
local Try, Layout = ns.Try, ns.Layout

local Art = {}
ns.Art = Art

-- Places in the player's frame, measured on screen, in its units, y downwards.
local RING = { x = 53.3, y = 49.3, radius = 32.5, portrait = { x = 54, y = 49, size = 60 } }
local TOP, LIFE_END, POWER_END, RIGHT = 25.4, 59.4, 70.1, 209.2
local SCALE = 0.9 -- the size of the edges, next to the player's frame
local BORDER = 2.5 -- from the top of the drawn edge to the health bar

-- atlas, and where the game puts it: its centre, or its top left corner.
local PICTURES = {
  frame = { atlas = "UI-HUD-UnitFrame-Player-PortraitOn", centre = { 116, 50 }, layer = "BACKGROUND", level = -8 },
  threat = { atlas = "UI-HUD-UnitFrame-Player-PortraitOn-InCombat", centre = { 116, 50 },
    layer = "BACKGROUND", level = -7 },
  light = { atlas = "UI-HUD-UnitFrame-Player-PortraitOn-Status", corner = { 17, 14 }, layer = "ARTWORK", level = 1 },
}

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

local function create(host, art, picture)
  local piece = host:CreateTexture(nil, picture.layer, nil, picture.level)
  piece:SetTexture(art.file)
  Try(piece.SetSnapToPixelGrid, piece, false) -- as the game does for this art
  Try(piece.SetTexelSnappingBias, piece, 0)
  return piece
end

-- A band is a stretch of the art, from .. to, and where it goes, at .. till.
local function place(host, art, piece, column, row, x, y)
  local function u(at) return art.left + art.across * (at - art.x) / art.w end
  local function v(at) return art.top + art.down * (at - art.y) / art.h end
  piece:SetTexCoord(u(column.from), u(column.to), v(row.from), v(row.to))
  piece:SetPoint("TOPLEFT", host, "TOPLEFT", x + column.at, y - row.at)
  piece:SetSize(column.till - column.at, row.till - row.at)
end

local function columns(art, width)
  local last = art.x + art.w
  local inside, outside = (RIGHT - 205) * SCALE, (last - RIGHT) * SCALE
  return {
    { from = last, to = 205, at = -outside, till = inside },
    { from = 95, to = 200, at = inside, till = width - inside },
    { from = 205, to = last, at = width - inside, till = width + outside },
  }
end

local function rows(art, box)
  local first, last = art.y, art.y + art.h
  local height = Layout.Height(box)
  local top = { from = first, to = 30, at = -BORDER - (TOP - first) * SCALE, till = -BORDER + (30 - TOP) * SCALE }
  local bottom = { from = 69, to = last, at = height - (POWER_END - 69) * SCALE,
    till = height + (last - POWER_END) * SCALE }
  if box.power == 0 then return { top, { from = 49, to = 57, at = top.till, till = bottom.at }, bottom } end
  local line = { from = 58, to = 64, at = box.life - (LIFE_END - 58) * SCALE,
    till = box.life + (64 - LIFE_END) * SCALE }
  return {
    top, { from = 49, to = 57, at = top.till, till = line.at },
    line, { from = 65, to = 68, at = line.till, till = bottom.at }, bottom,
  }
end

-- A picture of the box: name is "frame", "threat" or "light". host has the textures; anchor, the frame they
-- are placed from, the same by default. box.power is 0 or not for good. nil where the client lacks the art.
function Art.Box(host, name, box, anchor)
  local picture = PICTURES[name]
  local art = find(picture)
  if not art then return nil end
  local drawn = { host = anchor or host, art = art, pieces = {} }
  for i = 1, 3 * #rows(art, box) do drawn.pieces[i] = create(host, art, picture) end
  return drawn
end

-- x, y: the box's top left corner on that frame.
function Art.PlaceBox(drawn, box, x, y)
  local n = 0
  for _, column in ipairs(columns(drawn.art, box.width)) do
    for _, row in ipairs(rows(drawn.art, box)) do
      n = n + 1
      place(drawn.host, drawn.art, drawn.pieces[n], column, row, x, y)
    end
  end
end

function Art.Show(drawn, shown)
  for _, piece in ipairs(drawn.pieces) do piece:SetShown(shown) end
end

function Art.Colour(drawn, ...)
  for _, piece in ipairs(drawn.pieces) do Try(piece.SetVertexColor, piece, ...) end
end

-- The ring, on a frame whose centre is the ring's. nil where the client lacks the art.
function Art.Ring(host, radius)
  local art = find(PICTURES.frame)
  if not art then return nil end
  local scale = radius / RING.radius
  local piece = host:CreateTexture(nil, "ARTWORK", nil, 2)
  piece:SetTexture(art.file)
  local function band(centre, from, till)
    local a, b = math.max(from, centre - RING.radius), math.min(till, centre + RING.radius)
    return { from = a, to = b, at = (a - centre) * scale, till = (b - centre) * scale }
  end
  place(host, art, piece, band(RING.x, art.x, art.x + art.w), band(RING.y, art.y, art.y + art.h), radius, -radius)
  local mask = host:CreateMaskTexture()
  mask:SetAtlas("CircleMask", false, nil, nil, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
  mask:SetSize(radius * 2, radius * 2)
  mask:SetPoint("CENTER", host, "CENTER")
  piece:AddMaskTexture(mask)
  return piece
end

-- The size of the portrait in a ring of that radius.
function Art.PortraitSize(radius) return RING.portrait.size * radius / RING.radius end
