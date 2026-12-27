-- Longer and taller health and mana bars on the party's frames, of the same height, and larger portraits.
--
-- The game's art for these frames is small, and blurred once stretched. It is made transparent, and the
-- frame is drawn from the art of the player's own frame, in the same style and larger: the ring in one
-- piece, cut out by a round mask, and the box of the bars in pieces. Their edges keep their thickness:
-- only the plain parts between two edges are stretched.
--
-- The game lays a member's frame out again when the group changes, in combat too, where an addon may
-- not resize the bars: that frame then keeps the game's look until the fight ends.
local _, ns = ...
local Try, Plain = ns.Try, ns.Plain

local PartyBars = {}
ns.PartyBars = PartyBars

-- Places on the party's frame, from its top left corner, y downwards.
local LONGER = 47 -- the health bar is 70 long in the game: "Cover Copperhead" fits at its size
local RIGHT = 17 -- how far right the bars go, to make room for the portrait
PartyBars.MORE = RIGHT + LONGER -- how far right the end of the bars went
PartyBars.RIGHT = RIGHT
local BARS = { left = 47 + RIGHT, right = 47 + RIGHT + 70 + LONGER, health = 13, tall = 15.3 }
local BOX_TOP = -5
local RING = { x = 31.8, y = 22.5, radius = 30.8 }
local NAME, ROLE = { x = 48 + RIGHT, y = 2.5, w = 55 + LONGER }, { x = -5 + RIGHT + LONGER, y = 2.5 }
local PANEL = 42 -- the box starts there, hidden by the ring

-- Places in the player's frame, whose art it is, measured on screen in the units of that frame.
local ART = {
  ring = { x = 53.3, y = 49.3, radius = 32.5 }, portrait = { x = 54, y = 49, size = 60 },
  -- the box: its top edge, the health bar's ends, the mana bar's; the bars' left and right ends
  top = 25.4, health = 46.7, healthEnd = 59.4, mana = 62.7, manaEnd = 70.1, left = 89.7, right = 209.2,
}
local THICK = 0.9 -- the size of the edges, from the player's frame to the party's
local GLOW = 3 -- how much further than the ring the glows around the frame go
local PICTURES = { -- atlas, and where the game puts it: its centre, or its top left corner
  frame = { "UI-HUD-UnitFrame-Player-PortraitOn", centre = { 116, 50 } },
  flash = { "UI-HUD-UnitFrame-Player-PortraitOn-InCombat", centre = { 116, 50 } },
  status = { "UI-HUD-UnitFrame-Player-PortraitOn-Status", corner = { 17, 14 } },
}

-- Where the edges of the box go: from, to in the art, and the place of a point known on both.
local MANA = BARS.health + BARS.tall + (ART.mana - ART.healthEnd) * THICK
local BOX_BOTTOM = MANA + BARS.tall
local function near(from, to, known, place)
  return { from = from, to = to, at = place + (from - known) * THICK, till = place + (to - known) * THICK }
end
-- The bands of the box, edges only; what is between two of them is stretched. 0 and 999: the art's ends.
local ROWS = {
  near(0, 30, ART.top, BOX_TOP), near(41, 48, ART.health, BARS.health),
  near(58, 64, ART.healthEnd, BARS.health + BARS.tall), near(69, 999, ART.manaEnd, BOX_BOTTOM),
}
local COLUMNS = { near(86.2, 92, ART.left, BARS.left), near(205, 999, ART.right, BARS.right) }
-- Between the ring and the upright left of the bars: a strip of the art clear of its ring, widened.
local STRIP = { from = 85.2, to = 86.2, at = PANEL, till = COLUMNS[1].at }

-- The bands and what is between them, cut at the art's own ends, low and high.
local function filled(bands, low, high)
  local all = {}
  for i, band in ipairs(bands) do
    local from, to = math.max(band.from, low), math.min(band.to, high)
    if i > 1 then
      local before = bands[i - 1]
      all[#all + 1] = { from = before.to, to = band.from, at = before.till, till = band.at }
    end
    all[#all + 1] = { from = from, to = to, at = band.at + (from - band.from) * THICK,
      till = band.till + (to - band.to) * THICK }
  end
  return all
end

-- The game's own places, to give back.
local PORTRAIT = { x = 7, y = 6, size = 37 }
local SMALL_RING, LARGER = { x = 23, y = 23.7 }, 1.4
local PET, AWAY = { 23, -43 }, { 2, -2 }
local PVP = { x = 24, y = -68, scale = 0.6 } -- the crest, its place in units of its own scale
local LEADER, OFFLINE = { x = -10, y = -6 }, { x = -7, y = -1, size = 64 }
local HEIGHT = 53
local BUTTON = 26 -- the "not here" icon goes past the dispel button, at the end of the longer bars
local PLAIN = "Interface\\Buttons\\WHITE8X8"
local SMALLEST = 70 -- % of its size, for a name still too long

-- Where what the game puts on the portrait goes: larger, around the ring's centre.
local function onPortrait(x, y)
  return RING.x + (x - SMALL_RING.x) * LARGER, RING.y + (y - SMALL_RING.y) * LARGER
end

local function atlasInfo(name)
  local info = name and Try(C_Texture.GetAtlasInfo, name)
  local file = info and (info.file or info.filename)
  if file and info.width > 0 and info.height > 0 then return info, file end
end

-- The pieces of one of the pictures. host: the frame they are drawn on; low: the layer of the box, and
-- its level; more: how much further than the ring to go; noPanel: without what goes behind the
-- portrait, for a picture that would be drawn over it.
local function cut(picture, host, low, lowLevel, more, noPanel)
  local info, file = atlasInfo(picture[1])
  if not info then return nil end
  local pieces = {}
  local w, h = info.width, info.height
  local x = picture.centre and picture.centre[1] - w / 2 or picture.corner[1]
  local y = picture.centre and picture.centre[2] - h / 2 or picture.corner[2]
  local function piece(layer, level, column, row)
    local tex = host:CreateTexture(nil, layer, nil, level)
    tex:SetTexture(file)
    Try(tex.SetSnapToPixelGrid, tex, false) -- as the game does for this art
    Try(tex.SetTexelSnappingBias, tex, 0)
    local across, down = info.rightTexCoord - info.leftTexCoord, info.bottomTexCoord - info.topTexCoord
    tex:SetTexCoord(
      info.leftTexCoord + across * (column.from - x) / w, info.leftTexCoord + across * (column.to - x) / w,
      info.topTexCoord + down * (row.from - y) / h, info.topTexCoord + down * (row.to - y) / h)
    tex:SetPoint("TOPLEFT", host, "TOPLEFT", column.at, -row.at)
    tex:SetSize(column.till - column.at, row.till - row.at)
    tex:Hide()
    pieces[#pieces + 1] = tex
    return tex
  end
  local columns, rows = filled(COLUMNS, x, x + w), filled(ROWS, y, y + h)
  if not noPanel then columns[#columns + 1] = STRIP end
  for _, column in ipairs(columns) do
    for _, row in ipairs(rows) do piece(low, lowLevel, column, row) end
  end
  -- the ring
  local radius, size = ART.ring.radius + more, RING.radius / ART.ring.radius
  local function span(centre, place, first, high)
    local from, to = math.max(first, centre - radius), math.min(high, centre + radius)
    return { from = from, to = to, at = place + (from - centre) * size, till = place + (to - centre) * size }
  end
  local ring = piece("ARTWORK", 2, span(ART.ring.x, RING.x, x, x + w), span(ART.ring.y, RING.y, y, y + h))
  local mask = host:CreateMaskTexture()
  mask:SetAtlas("CircleMask", false, nil, nil, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
  mask:SetSize(radius * 2 * size, radius * 2 * size)
  mask:SetPoint("CENTER", host, "TOPLEFT", RING.x, -RING.y)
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
  local x, y, face = PORTRAIT.x, PORTRAIT.y, PORTRAIT.size
  if large then -- in its ring as the player's is
    local scale = RING.radius / ART.ring.radius
    face = ART.portrait.size * scale
    x = RING.x + (ART.portrait.x - ART.ring.x) * scale - face / 2
    y = RING.y + (ART.portrait.y - ART.ring.y) * scale - face / 2
  end
  frame.Portrait:SetSize(face, face)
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
    icon:SetPoint("BOTTOM", overlay, "TOP", LEADER.x + (large and RIGHT or 0), LEADER.y + (large and 7 or 0))
  end
end

local function setPictures(look, wide)
  look.wide = wide
  for _, art in ipairs(look.pictures) do
    art.picture:SetAlpha(wide and 0 or 1)
    show(look, art)
  end
end

-- The bars fill their boxes, which are plain rectangles: the game's masks would cut their corners.
local function placeBar(frame, bar, mask, y)
  local w = BARS.right - BARS.left
  bar:SetSize(w, BARS.tall)
  bar:SetPoint("TOPLEFT", frame, "TOPLEFT", BARS.left, -y)
  mask:SetTexture(PLAIN, "CLAMP", "CLAMP")
  mask:SetSize(w, BARS.tall)
  mask:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
  if bar.LeftText then bar.LeftText:SetPoint("LEFT", bar, "LEFT", 2, 0) end
  if bar.RightText then bar.RightText:SetPoint("RIGHT", bar, "RIGHT", -2, 0) end
end

local function widen(frame)
  local look = looks[frame]
  local health = frame.HealthBarContainer
  placeBar(frame, health, health.HealthBarMask, BARS.health)
  health.HealthBar:SetSize(BARS.right - BARS.left, BARS.tall)
  placeBar(frame, frame.ManaBar, frame.ManaBar.ManaBarMask, MANA)
  frame.Name:SetWidth(NAME.w)
  frame.Name:SetPoint("TOPLEFT", frame, "TOPLEFT", NAME.x, NAME.y)
  frame.PartyMemberOverlay.RoleIcon:SetPoint("TOPRIGHT", frame.PartyMemberOverlay, "TOPRIGHT", ROLE.x, ROLE.y)
  frame.PetFrame:SetPoint("TOPLEFT", frame, "TOPLEFT", PET[1] + RIGHT, PET[2] - 9)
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
  -- behind the portrait, which covers the end that goes under the ring
  local art = cut(PICTURES.frame, frame, "BACKGROUND", -8, 0)
  if not art then return false end
  local look = { wide = false, pictures = { { picture = frame.Texture, pieces = art, always = true } } }
  for _, glow in ipairs({
    { frame.Flash, PICTURES.flash, frame, "BACKGROUND", -7, GLOW },
    { overlay.Status, PICTURES.status, overlay, "ARTWORK", 1, GLOW, true }, -- above the portrait
  }) do
    local pieces = cut(unpack(glow, 2, 7))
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
