-- Longer and taller health and mana bars on the party's frames, so that names show in full and the
-- numbers fit inside.
--
-- The frame's art is one picture, portrait ring included. It is replaced by pieces of itself: the
-- bars' part stretched, and over it the ring at its own size, cut out by a round mask. The game's
-- picture is only made transparent.
--
-- The game lays a member's frame out again when the group changes, in combat too, where an addon may
-- not resize the bars: that frame then keeps the game's look until the fight ends.
local _, ns = ...
local Try, Plain = ns.Try, ns.Plain

local PartyBars = {}
ns.PartyBars = PartyBars

local LONGER = 35 -- the health bar is 70 long: half as much again
local TALLER = 1.2

-- Places in the game's frame, from its top left corner, y downwards: the bars' part of the art starts
-- at LEFT, its columns between FROM and TO stretch, and its rows between TOP and BOTTOM.
local LEFT, FROM, TO = 34, 48, 112
local TOP, BOTTOM = 20, 38
local RING = { x = 23, y = 23.7, radius = 22 }
local GLOW = 3 -- how much further than the ring the glows around the frame go

-- The game's layout (Camelot's PartyMemberFrameMixin.ArtLayoutInfo.Player), y downwards.
local HEALTH = { x = 47, y = 20, w = 70, h = 10, maskX = -30, maskY = 3 }
local MANA = { x = 44, y = 31, w = 74, h = 7, maskX = 16, maskY = 26 }
local NAME, ROLE = 55, { x = -5, y = -7 }
local PET, AWAY = { 23, -43 }, { 2, -2 }
local BUTTON = 26 -- the "not here" icon goes past the dispel button, at the end of the longer bars
local HEALTH_MASK = "UI-HUD-UnitFrame-Party-PortraitOn-Bar-Health-Mask"
local MANA_MASK = "UI-HUD-UnitFrame-Party-PortraitOn-Bar-Mana-Mask"
local SMALLEST = 0.75 -- the scale of a name still too long

-- Where a point of the game's frame goes.
local function X(x)
  if x <= FROM then return x end
  if x >= TO then return x + LONGER end
  return FROM + (x - FROM) * (TO - FROM + LONGER) / (TO - FROM)
end
local function Y(y)
  if y <= TOP then return y end
  if y >= BOTTOM then return y + (BOTTOM - TOP) * (TALLER - 1) end
  return TOP + (y - TOP) * TALLER
end

local function atlasInfo(name)
  local info = name and Try(C_Texture.GetAtlasInfo, name)
  local file = info and (info.file or info.filename)
  if file and info.width > 0 and info.height > 0 then return info, file end
end

-- The pieces that replace one of the game's pictures. host: the frame they are drawn on; x, y: the
-- picture's place; low: the layer of the stretched pieces; radius: of the ring's mask.
local function cut(picture, host, x, y, low, radius)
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
  local columns, rows = { LEFT, FROM, TO, x + w }, { y, TOP, BOTTOM, y + h }
  for c = 1, 3 do
    for r = 1, 3 do
      local x1, x2, y1, y2 = columns[c], columns[c + 1], rows[r], rows[r + 1]
      if x2 > x1 and y2 > y1 then
        piece(low, low == "BACKGROUND" and -8 or 1, x1, x2, y1, y2, X(x1), X(x2), Y(y1), Y(y2))
      end
    end
  end
  -- no more of the picture than the ring's square: the rest would show through at the old place
  local left, right = math.max(x, RING.x - radius), math.min(x + w, RING.x + radius)
  local top, bottom = math.max(y, RING.y - radius), math.min(y + h, RING.y + radius)
  local ring = piece("ARTWORK", 2, left, right, top, bottom, left, right, top, bottom)
  local mask = host:CreateMaskTexture()
  mask:SetAtlas("CircleMask", false, nil, nil, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
  mask:SetSize(radius * 2, radius * 2)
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
  Try(frame.Name.SetTextScale, frame.Name, 1)
  local width = ns.Read(frame.Name.GetUnboundedStringWidth, frame.Name)
  if width and width > NAME + LONGER then
    Try(frame.Name.SetTextScale, frame.Name, math.max(SMALLEST, (NAME + LONGER) / width))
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
  local w, h = HEALTH.w + LONGER, HEALTH.h * TALLER
  health:SetSize(w, h)
  health.HealthBar:SetSize(w, h)
  health.HealthBarMask:SetSize(look.healthMask.width * w / HEALTH.w, look.healthMask.height * TALLER)
  health.HealthBarMask:SetPoint("TOPLEFT", HEALTH.maskX * w / HEALTH.w, HEALTH.maskY * TALLER)
  local longer = (MANA.w + LONGER) / MANA.w
  mana:SetSize(MANA.w + LONGER, MANA.h * TALLER)
  mana:SetPoint("TOPLEFT", frame, "TOPLEFT", MANA.x, -Y(MANA.y))
  mana.ManaBarMask:SetSize(look.manaMask.width * longer, look.manaMask.height * TALLER)
  mana.ManaBarMask:SetPoint("TOPLEFT", frame, "TOPLEFT", MANA.x + (MANA.maskX - MANA.x) * longer,
    -(Y(MANA.y) + (MANA.maskY - MANA.y) * TALLER))
  local lower = Y(BOTTOM) - BOTTOM
  frame.Name:SetWidth(NAME + LONGER)
  frame.PartyMemberOverlay.RoleIcon:SetPoint("TOPRIGHT", frame.PartyMemberOverlay, "TOPRIGHT", ROLE.x + LONGER, ROLE.y)
  frame.PetFrame:SetPoint("TOPLEFT", frame, "TOPLEFT", PET[1], PET[2] - lower)
  frame.NotPresentIcon:SetPoint("LEFT", frame, "RIGHT", AWAY[1] + LONGER + BUTTON, AWAY[2])
  setPictures(look, true)
  fitName(frame)
end

-- The game has just laid the frame out in its own way.
local function laidOut(frame)
  if not InCombatLockdown() then return widen(frame) end
  setPictures(looks[frame], false)
  Try(frame.Name.SetTextScale, frame.Name, 1)
  frame.NotPresentIcon:SetPoint("LEFT", frame, "RIGHT", AWAY[1], AWAY[2])
end

local function create(frame)
  local health, mana, overlay = frame.HealthBarContainer, frame.ManaBar, frame.PartyMemberOverlay
  local complete = health and health.HealthBar and health.HealthBarMask and mana and mana.ManaBarMask
    and overlay and overlay.RoleIcon and overlay.Status and frame.Texture and frame.Flash and frame.Name
    and frame.AuraFrameContainer and frame.PetFrame and frame.NotPresentIcon and frame.ToPlayerArt
  if not complete then return false end
  local healthMask, manaMask = atlasInfo(HEALTH_MASK), atlasInfo(MANA_MASK)
  if not healthMask or not manaMask then return false end
  -- behind the portrait, which covers the end that goes under the ring
  local art = cut(frame.Texture, frame, 1, 2, "BACKGROUND", RING.radius)
  if not art then return false end
  local look = { wide = false, healthMask = healthMask, manaMask = manaMask, pictures = {} }
  look.pictures[1] = { picture = frame.Texture, pieces = art, always = true }
  for _, glow in ipairs({ { frame.Flash, frame, 1, 1 }, { overlay.Status, overlay, -1, 1 } }) do
    local pieces = cut(glow[1], glow[2], glow[3], glow[4], "ARTWORK", RING.radius + GLOW)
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
