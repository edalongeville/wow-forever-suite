-- The look of the addon's frames: the bronze edges and the ring, cut from the art of the player's own
-- frame, so that they look like the game's.
--
-- The box is in pieces: its edges and corners keep their thickness, only the plain parts between them
-- are stretched. Without portrait, its left end is the right one, mirrored. The ring is one piece, cut
-- out by a round mask.
local _, ns = ...
local Try, Layout = ns.Try, ns.Layout

local Art = {}
ns.Art = Art

-- Places in the player's frame, measured on screen, in its units, y downwards.
local RING = { x = 53.3, y = 49.3, radius = 32.5, portrait = { x = 54, y = 49, size = 60 } }
local TOP, LIFE, LIFE_END, POWER_END, LEFT, RIGHT = 25.4, 46.7, 59.4, 70.1, 89.7, 209.2
local SCALE = 0.9 -- the size of the edges, next to the player's frame
local BORDER = 2.5 -- from the top of the drawn edge to the health bar

-- atlas, and where the game puts it: its centre, or its top left corner.
-- bare: drawn over the portrait.
local PICTURES = {
  frame = { atlas = "UI-HUD-UnitFrame-Player-PortraitOn", centre = { 116, 50 }, layer = "BACKGROUND", level = -8 },
  threat = { atlas = "UI-HUD-UnitFrame-Player-PortraitOn-InCombat", centre = { 116, 50 },
    layer = "BACKGROUND", level = -7 },
  light = { atlas = "UI-HUD-UnitFrame-Player-PortraitOn-Status", corner = { 17, 14 }, layer = "ARTWORK", level = 1,
    bare = true },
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

-- A piece of an edge or a corner keeps its size: known in the art is drawn at place, the rest around it.
local function edge(from, to, known, at)
  return { from = from, to = to, at = at + (from - known) * SCALE, till = at + (to - known) * SCALE }
end

-- Behind a portrait (box.lead), the box has no left end: a strip of the art clear of its ring, widened, then the
-- upright on the left of the bars. bare: without that strip, for what is drawn over the portrait.
local function columns(art, box, bare)
  local width, last = box.width, art.x + art.w
  local finish = edge(205, last, RIGHT, width)
  if box.lead then
    local upright = edge(86.2, 92, LEFT, 0)
    local list = { upright, { from = 92, to = 205, at = upright.till, till = finish.at }, finish }
    if not bare then table.insert(list, 1, { from = 85.2, to = 86.2, at = -box.lead, till = upright.at }) end
    return list
  end
  local inside, outside = (RIGHT - 205) * SCALE, (last - RIGHT) * SCALE
  return {
    { from = last, to = 205, at = -outside, till = inside },
    { from = 95, to = 200, at = inside, till = width - inside },
    finish,
  }
end

local function rows(art, box)
  local first, last = art.y, art.y + art.h
  local height = Layout.Height(box)
  local bottom = edge(69, last, POWER_END, height)
  local list
  if box.name then
    local top, line = edge(first, 30, TOP, -box.name), edge(41, 48, LIFE, 0)
    list = { top, { from = 30, to = 41, at = top.till, till = line.at }, line }
  else
    list = { edge(first, 30, TOP, -BORDER) }
  end
  local function add(row) list[#list + 1] = row end
  local above = list[#list].till
  if box.power == 0 then
    add({ from = 49, to = 57, at = above, till = bottom.at })
  else
    local line = edge(58, 64, LIFE_END, box.life)
    add({ from = 49, to = 57, at = above, till = line.at })
    add(line)
    add({ from = 65, to = 68, at = line.till, till = bottom.at })
  end
  add(bottom)
  return list
end

-- A picture of the box: name is "frame", "threat" or "light". host has the textures; anchor, the frame they
-- are placed from, the same by default. nil where the client lacks the art. PlaceBox makes and places its
-- pieces: their number depends on the box. onNew: called with each one made.
function Art.Box(host, name, anchor, onNew)
  local picture = PICTURES[name]
  local art = find(picture)
  if not art then return nil end
  return { parent = host, host = anchor or host, picture = picture, art = art, pieces = {}, onNew = onNew }
end

local function pieceOf(drawn, n)
  local texture = drawn.pieces[n]
  if texture then
    texture:SetTexture(drawn.art.file)
    return texture
  end
  texture = create(drawn.parent, drawn.art, drawn.picture)
  drawn.pieces[n] = texture
  if drawn.shown ~= nil then texture:SetShown(drawn.shown) end
  if drawn.colour then Try(texture.SetVertexColor, texture, unpack(drawn.colour)) end
  if drawn.onNew then drawn.onNew(texture) end
  return texture
end

-- box: from Layout.lua, on that frame.
function Art.PlaceBox(drawn, box)
  local n = 0
  for _, column in ipairs(columns(drawn.art, box, drawn.picture.bare)) do
    for _, row in ipairs(rows(drawn.art, box)) do
      n = n + 1
      place(drawn.host, drawn.art, pieceOf(drawn, n), column, row, box.left, box.top)
    end
  end
  -- those left from another box are emptied, not hidden: the game shows the light's again by itself
  for i = n + 1, #drawn.pieces do drawn.pieces[i]:SetTexture(nil) end
end

function Art.Show(drawn, shown)
  drawn.shown = shown
  for _, piece in ipairs(drawn.pieces) do piece:SetShown(shown) end
end

function Art.Colour(drawn, ...)
  drawn.colour = { ... }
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
