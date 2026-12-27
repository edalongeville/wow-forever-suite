-- Longer and taller health and mana bars on the party's frames, so that names show in full and the
-- numbers fit inside.
--
-- The frame's art is one picture, portrait ring included. It is replaced by pieces of itself: the
-- bars' part stretched, and over it the ring, larger but not stretched, cut out by a round mask. The game's
-- picture is only made transparent.
--
-- The game lays a member's frame out again when the group changes, in combat too, where an addon may
-- not resize the bars: that frame then keeps the game's look until the fight ends.
local _, ns = ...
local Try, Plain = ns.Try, ns.Plain

local PartyBars = {}
ns.PartyBars = PartyBars

local LONGER = 47 -- the health bar is 70 long: "Cover Copperhead" fits at its size
local TALL = 15.3 -- both bars, 10 and 7 in the game
local UP = 7 -- the name and the bars go up, to stay level with the portrait

-- Places in the game's frame, from its top left corner, y downwards. The bars' part of the art: the
-- upright between the portrait and the bars from UPRIGHT to FROM, then the columns that stretch up to
-- TO, then the right end; the rows between TOP and BOTTOM stretch. Left of the upright the art has a
-- part of the ring, which would show once moved: a mirrored right end goes there, behind the portrait.
local UPRIGHT, FROM, TO = 45.5, 48, 112
local TOP, BOTTOM = 20, 38
local RING = { x = 23, y = 23.7, radius = 22 }
-- The portrait and its ring are this much larger, as large next to the bars as on the player's frame.
-- The ring's left edge stays where it was, and the rest of the frame goes right to make room.
local LARGER = 1.4
local PLACE = { x = RING.x - RING.radius + RING.radius * LARGER, y = 22.5 } -- the ring's centre
local RIGHT = 17
PartyBars.RIGHT = RIGHT
PartyBars.MORE = RIGHT + LONGER -- how far right the end of the bars went
local PORTRAIT = { x = 7, y = 6, size = 37 }
local GLOW = 3 -- how much further than the ring the glows around the frame go

-- The game's layout (Camelot's PartyMemberFrameMixin.ArtLayoutInfo.Player), y downwards.
local HEALTH = { x = 47, y = 20, w = 70, h = 10, maskX = -30, maskY = 3 }
local MANA = { x = 44, y = 31, w = 74, h = 7, maskX = 16, maskY = 26 }
local NAME, ROLE = { x = 48, y = -7, w = 55 }, { x = -5, y = -7 }
local PET, AWAY = { 23, -43 }, { 2, -2 }
local PVP = { x = 24, y = -68, scale = 0.6 } -- the crest, its place in units of its own scale
local LEADER, OFFLINE = { x = -10, y = -6 }, { x = -7, y = -1, size = 64 }
local HEIGHT = 53
local BUTTON = 26 -- the "not here" icon goes past the dispel button, at the end of the longer bars
local HEALTH_MASK = "UI-HUD-UnitFrame-Party-PortraitOn-Bar-Health-Mask"
local MANA_MASK = "UI-HUD-UnitFrame-Party-PortraitOn-Bar-Mana-Mask"
local SMALLEST = 70 -- % of its size, for a name still too long

-- Where a point of the game's frame goes.
local function X(x)
  if x <= FROM then return x + RIGHT end
  if x >= TO then return x + RIGHT + LONGER end
  return FROM + RIGHT + (x - FROM) * (TO - FROM + LONGER) / (TO - FROM)
end
local HEALTH_TALLER, MANA_TALLER = TALL / HEALTH.h, TALL / MANA.h
local LINE = 1.8 -- how much thicker the line between the bars
-- { from, its new place, how much taller what follows is }: name, health, line, mana, lower edge
local ROWS = { { 0, -UP, 1 }, { TOP, TOP - UP, HEALTH_TALLER } }
ROWS[3] = { HEALTH.y + HEALTH.h, ROWS[2][2] + TALL, LINE }
ROWS[4] = { MANA.y, ROWS[3][2] + (MANA.y - ROWS[3][1]) * LINE, MANA_TALLER }
ROWS[5] = { BOTTOM, ROWS[4][2] + TALL, 1 }
local function Y(y)
  local row = ROWS[1]
  for _, r in ipairs(ROWS) do
    if y >= r[1] then row = r end
  end
  return row[2] + (y - row[1]) * row[3]
end

-- The same for what is on the portrait: larger, around the ring's centre.
local function onPortrait(x, y)
  return PLACE.x + (x - RING.x) * LARGER, PLACE.y + (y - RING.y) * LARGER
end

local function atlasInfo(name)
  local info = name and Try(C_Texture.GetAtlasInfo, name)
  local file = info and (info.file or info.filename)
  if file and info.width > 0 and info.height > 0 then return info, file end
end

-- The pieces that replace one of the game's pictures. host: the frame they are drawn on; x, y: the
-- picture's place; low: the layer of the stretched pieces, and its level; radius: of the ring's mask;
-- noEnd: without the left end, for a picture that would draw it over the portrait.
local function cut(picture, host, x, y, low, lowLevel, radius, noEnd)
  local info, file = atlasInfo(Try(picture.GetAtlas, picture))
  if not info then return nil end
  local pieces = {}
  local w, h = info.width, info.height
  local function piece(layer, level, x1, x2, y1, y2, toX1, toX2, toY1, toY2)
    local tex = host:CreateTexture(nil, layer, nil, level)
    tex:SetTexture(file)
    local across, down = info.rightTexCoord - info.leftTexCoord, info.bottomTexCoord - info.topTexCoord
    tex:SetTexCoord(info.leftTexCoord + across * (x1 - x) / w, info.leftTexCoord + across * (x2 - x) / w,
      info.topTexCoord + down * (y1 - y) / h, info.topTexCoord + down * (y2 - y) / h)
    tex:SetPoint("TOPLEFT", host, "TOPLEFT", toX1, -toY1)
    tex:SetSize(toX2 - toX1, toY2 - toY1)
    tex:Hide()
    pieces[#pieces + 1] = tex
    return tex
  end
  local right = x + w
  -- { from, to, where it goes }: a column taken from right to left is mirrored
  local columns = {
    { UPRIGHT, FROM, X(UPRIGHT), X(FROM) }, { FROM, TO, X(FROM), X(TO) }, { TO, right, X(TO), X(right) },
  }
  if not noEnd then columns[4] = { right, TO, X(UPRIGHT) - (right - TO), X(UPRIGHT) } end
  local rows = { y, TOP, ROWS[3][1], ROWS[4][1], BOTTOM, y + h }
  for _, c in ipairs(columns) do
    for r = 1, #rows - 1 do
      piece(low, lowLevel, c[1], c[2], rows[r], rows[r + 1], c[3], c[4], Y(rows[r]), Y(rows[r + 1]))
    end
  end
  -- no more of the picture than the ring's square: the rest would show through at the old place
  local left = math.max(x, RING.x - radius)
  right = math.min(right, RING.x + radius)
  local top, bottom = math.max(y, RING.y - radius), math.min(y + h, RING.y + radius)
  local toLeft, toTop = onPortrait(left, top)
  local toRight, toBottom = onPortrait(right, bottom)
  local ring = piece("ARTWORK", 2, left, right, top, bottom, toLeft, toRight, toTop, toBottom)
  local mask = host:CreateMaskTexture()
  mask:SetAtlas("CircleMask", false, nil, nil, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
  mask:SetSize(radius * 2 * LARGER, radius * 2 * LARGER)
  mask:SetPoint("CENTER", host, "TOPLEFT", PLACE.x, -PLACE.y)
  ring:AddMaskTexture(mask)
  return pieces
end

local looks = {} -- party frame -> { wide =, pictures = { { picture =, pieces =, always = }, ... } }
PartyBars.looks = looks

local function show(look, art)
  local shown = look.wide and (art.always or Plain(art.picture:IsShown()) == true)
  for _, piece in ipairs(art.pieces) do piece:SetShown(shown) end
end

-- The pieces of a picture that the game shows, hides and colours: the glow of a member who has the
-- enemies' attention, and of one who has a debuff.
local function follow(look, art)
  local function update() show(look, art) end
  local function colour(_, ...)
    for _, piece in ipairs(art.pieces) do Try(piece.SetVertexColor, piece, ...) end
  end
  for _, method in ipairs({ "Show", "Hide", "SetShown" }) do hooksecurefunc(art.picture, method, update) end
  hooksecurefunc(art.picture, "SetVertexColor", colour)
  colour(nil, Try(art.picture.GetVertexColor, art.picture))
end

-- The whole name, smaller when it is still too long.
local function fitName(frame)
  local look = looks[frame]
  if not look or not look.wide then return end
  for scale = 100, SMALLEST, -5 do
    Try(frame.Name.SetTextScale, frame.Name, scale / 100)
    if ns.Read(frame.Name.IsTruncated, frame.Name) ~= true then return end
  end
end

-- The portrait and what the game puts on it, larger or as the game has them. Pictures only: allowed in
-- combat.
local function setPortrait(frame, large)
  local overlay, size = frame.PartyMemberOverlay, large and LARGER or 1
  local x, y = PORTRAIT.x, PORTRAIT.y
  if large then x, y = onPortrait(x, y) end
  frame.Portrait:SetSize(PORTRAIT.size * size, PORTRAIT.size * size)
  frame.Portrait:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -y)

  local scale = PVP.scale
  x, y = PVP.x * scale, -PVP.y * scale
  if large then
    x, y = onPortrait(x, y)
    scale = scale * 1.2
  end
  overlay.PVPIcon:SetScale(scale)
  overlay.PVPIcon:SetPoint("CENTER", overlay, "TOPLEFT", x / scale, -y / scale)

  x, y = OFFLINE.x + OFFLINE.size / 2, HEIGHT / 2 - OFFLINE.y -- its centre
  if large then x, y = onPortrait(x, y) end
  overlay.Disconnect:SetSize(OFFLINE.size * size, OFFLINE.size * size)
  overlay.Disconnect:SetPoint("LEFT", overlay, "LEFT", x - OFFLINE.size * size / 2, HEIGHT / 2 - y)

  for _, icon in ipairs({ overlay.LeaderIcon, overlay.GuideIcon }) do -- on the edge above the name
    icon:SetPoint("BOTTOM", overlay, "TOP", LEADER.x + (large and RIGHT or 0), LEADER.y + (large and UP or 0))
  end
end

local function setPictures(look, wide)
  look.wide = wide
  for _, art in ipairs(look.pictures) do
    art.picture:SetAlpha(wide and 0 or 1)
    show(look, art)
  end
end

local function widen(frame)
  local look = looks[frame]
  local health, mana = frame.HealthBarContainer, frame.ManaBar
  local w, h = HEALTH.w + LONGER, TALL
  health:SetSize(w, h)
  health:SetPoint("TOPLEFT", frame, "TOPLEFT", X(HEALTH.x), -Y(HEALTH.y))
  health.HealthBar:SetSize(w, h)
  health.HealthBarMask:SetSize(look.healthMask.width * w / HEALTH.w, look.healthMask.height * HEALTH_TALLER)
  health.HealthBarMask:SetPoint("TOPLEFT", HEALTH.maskX * w / HEALTH.w, HEALTH.maskY * HEALTH_TALLER)
  local longer = (MANA.w + LONGER) / MANA.w
  mana:SetSize(MANA.w + LONGER, TALL)
  mana:SetPoint("TOPLEFT", frame, "TOPLEFT", X(MANA.x), -Y(MANA.y))
  mana.ManaBarMask:SetSize(look.manaMask.width * longer, look.manaMask.height * MANA_TALLER)
  mana.ManaBarMask:SetPoint("TOPLEFT", frame, "TOPLEFT", X(MANA.x) + (MANA.maskX - MANA.x) * longer,
    -(Y(MANA.y) + (MANA.maskY - MANA.y) * MANA_TALLER))
  local lower = Y(BOTTOM) - BOTTOM
  frame.Name:SetWidth(NAME.w + LONGER)
  frame.Name:SetPoint("TOPLEFT", frame, "TOPLEFT", X(NAME.x), NAME.y + UP)
  frame.PartyMemberOverlay.RoleIcon:SetPoint("TOPRIGHT", frame.PartyMemberOverlay, "TOPRIGHT",
    ROLE.x + LONGER + RIGHT, ROLE.y + UP)
  frame.PetFrame:SetPoint("TOPLEFT", frame, "TOPLEFT", PET[1] + RIGHT, PET[2] - lower)
  frame.NotPresentIcon:SetPoint("LEFT", frame, "RIGHT", AWAY[1] + LONGER + RIGHT + BUTTON, AWAY[2])
  setPortrait(frame, true)
  setPictures(look, true)
  fitName(frame)
end

-- The game has just laid the frame out in its own way.
local function laidOut(frame)
  if not InCombatLockdown() then return widen(frame) end
  setPictures(looks[frame], false)
  setPortrait(frame, false)
  Try(frame.Name.SetTextScale, frame.Name, 1)
  frame.NotPresentIcon:SetPoint("LEFT", frame, "RIGHT", AWAY[1], AWAY[2])
end

local function create(frame)
  local health, mana, overlay = frame.HealthBarContainer, frame.ManaBar, frame.PartyMemberOverlay
  local complete = health and health.HealthBar and health.HealthBarMask and mana and mana.ManaBarMask
    and overlay and overlay.RoleIcon and overlay.Status and frame.Texture and frame.Flash and frame.Name
    and frame.AuraFrameContainer and frame.PetFrame and frame.NotPresentIcon and frame.ToPlayerArt
    and frame.Portrait and overlay.PVPIcon and overlay.Disconnect and overlay.LeaderIcon and overlay.GuideIcon
  if not complete then return false end
  local healthMask, manaMask = atlasInfo(HEALTH_MASK), atlasInfo(MANA_MASK)
  if not healthMask or not manaMask then return false end
  -- behind the portrait, which covers the end that goes under the ring
  local art = cut(frame.Texture, frame, 1, 2, "BACKGROUND", -8, RING.radius)
  if not art then return false end
  local look = { wide = false, healthMask = healthMask, manaMask = manaMask, pictures = {} }
  look.pictures[1] = { picture = frame.Texture, pieces = art, always = true }
  for _, glow in ipairs({
    { frame.Flash, frame, 1, 1, "BACKGROUND", -7, RING.radius + GLOW },
    { overlay.Status, overlay, -1, 1, "ARTWORK", 1, RING.radius + GLOW, true }, -- above the portrait
  }) do
    local pieces = cut(unpack(glow, 1, 8))
    if pieces then
      local entry = { picture = glow[1], pieces = pieces }
      look.pictures[#look.pictures + 1] = entry
      follow(look, entry)
    end
  end
  hooksecurefunc(frame, "ToPlayerArt", laidOut)
  hooksecurefunc(frame.Name, "SetText", function() fitName(frame) end)
  return look
end

-- Out of combat only. A client whose frame is made otherwise keeps it as it is.
function PartyBars.Widen(frame)
  if looks[frame] == nil then looks[frame] = create(frame) end
  if looks[frame] and not looks[frame].wide then widen(frame) end
end

-- Whether the frame has the longer bars, or will at the end of the fight.
function PartyBars.Has(frame) return looks[frame] and true or false end

function PartyBars.CombatEnded()
  for frame, look in pairs(looks) do
    if look and not look.wide then widen(frame) end
  end
end
