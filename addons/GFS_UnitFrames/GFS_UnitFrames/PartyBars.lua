-- Enlarges the party's frames: longer and taller bars, of the same height, and larger portraits. Where
-- things go is in PartyLayout.lua, what is drawn in PartyArt.lua; the game's own art is only made
-- transparent.
--
-- The game lays a member's frame out again when the group changes, in combat too, where an addon may
-- not resize the bars: that frame then keeps the game's look until the fight ends.
local _, ns = ...
local Try, Plain = ns.Try, ns.Plain
local Layout, PartyArt = ns.PartyLayout, ns.PartyArt

local PartyBars = {}
ns.PartyBars = PartyBars

local PLAIN = "Interface\\Buttons\\WHITE8X8"
local SMALLEST = 70 -- % of its size, for a name still too long

-- The game's own places, to give them back. y as in SetPoint.
local GAME = {
  width = 120, height = 53,
  portrait = { x = 7, y = -6, size = 37 },
  ring = { x = 23, y = -23.7 },
  away = { 2, -2 },
  leader = { -10, -6 },
  crest = { x = 14.4, y = -40.8, scale = 0.6 }, -- the PvP crest's centre
  offline = { x = 25, y = -27.5, size = 64 }, -- the centre of the lightning over the portrait
}
local LARGER, CREST_LARGER = 1.4, 1.2 -- what the game puts on the portrait, and its PvP crest

local looks = {} -- party frame -> { wide =, pictures = { { picture =, pieces =, always = }, ... } }, or false
PartyBars.looks = looks

-- The pieces that stand for a picture of the game show with it, while the frame is enlarged.
local function showPieces(look, art)
  local shown = look.wide and (art.always or Plain(art.picture:IsShown()) == true)
  for _, piece in ipairs(art.pieces) do piece:SetShown(shown) end
end

local function setPictures(look, wide)
  look.wide = wide
  for _, art in ipairs(look.pictures) do
    art.picture:SetAlpha(wide and 0 or 1)
    showPieces(look, art)
  end
end

-- For a picture that the game shows, hides and colours: the glow of a member who has the enemies'
-- attention, and of one who has a debuff.
local function follow(look, art)
  local function update() showPieces(look, art) end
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

-- Where something that the game puts on the portrait goes, around the larger ring.
local function onPortrait(at)
  return Layout.ring.x + (at.x - GAME.ring.x) * LARGER, -Layout.ring.y + (at.y - GAME.ring.y) * LARGER
end

local function setFace(frame, wide)
  local face = GAME.portrait
  local x, y, size = face.x, face.y, face.size
  if wide then
    x, y, size = PartyArt.Portrait()
    y = -y
  end
  frame.Portrait:SetSize(size, size)
  frame.Portrait:SetPoint("TOPLEFT", frame, "TOPLEFT", x, y)
end

-- The game draws a face as finely as its portrait is large at that moment. Drawn before the portrait was
-- enlarged, it would be stretched, and blurred: the game draws it again, on the next frame, once the new
-- size is in place. The game's own function, which knows the "class icon instead of the face" setting.
local redrawing = {}
local function redrawFace(frame)
  if redrawing[frame] then return end
  redrawing[frame] = true
  C_Timer.After(0, function()
    redrawing[frame] = nil
    if looks[frame].wide and frame.unit then Try(UnitFramePortrait_Update, frame) end
  end)
end

local function setCrest(overlay, wide)
  local crest = GAME.crest
  local x, y, scale = crest.x, crest.y, crest.scale
  if wide then
    x, y = onPortrait(crest)
    scale = scale * CREST_LARGER
  end
  overlay.PVPIcon:SetScale(scale)
  overlay.PVPIcon:SetPoint("CENTER", overlay, "TOPLEFT", x / scale, y / scale) -- in units of its scale
end

local function setOffline(overlay, wide)
  local offline = GAME.offline
  local x, y, size = offline.x, offline.y, offline.size
  if wide then
    x, y = onPortrait(offline)
    size = size * LARGER
  end
  overlay.Disconnect:SetSize(size, size)
  overlay.Disconnect:SetPoint("LEFT", overlay, "LEFT", x - size / 2, y + GAME.height / 2)
end

-- The portrait and what the game puts on it, enlarged or as the game has them. Pictures only: allowed
-- in combat.
local function setPortrait(frame, wide)
  local overlay = frame.PartyMemberOverlay
  setFace(frame, wide)
  setCrest(overlay, wide)
  setOffline(overlay, wide)
  local leader = wide and Layout.leader or GAME.leader
  for _, icon in ipairs({ overlay.LeaderIcon, overlay.GuideIcon }) do
    icon:SetPoint("BOTTOM", overlay, "TOP", leader[1], leader[2])
  end
end

-- A bar fills its box, a plain rectangle: the game's mask would cut its corners.
local function placeBar(frame, bar, mask, y)
  local bars = Layout.bars
  local width = bars.right - bars.left
  bar:SetSize(width, bars.tall)
  bar:SetPoint("TOPLEFT", frame, "TOPLEFT", bars.left, -y)
  mask:SetTexture(PLAIN, "CLAMP", "CLAMP")
  mask:SetSize(width, bars.tall)
  mask:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
  if bar.LeftText then bar.LeftText:SetPoint("LEFT", bar, "LEFT", 2, 0) end
  if bar.RightText then bar.RightText:SetPoint("RIGHT", bar, "RIGHT", -2, 0) end
end

local function widen(frame)
  local health, mana, overlay = frame.HealthBarContainer, frame.ManaBar, frame.PartyMemberOverlay
  placeBar(frame, health, health.HealthBarMask, Layout.bars.health)
  health.HealthBar:SetSize(Layout.bars.right - Layout.bars.left, Layout.bars.tall)
  placeBar(frame, mana, mana.ManaBarMask, Layout.bars.mana)

  local name, role, pet, away = Layout.name, Layout.role, Layout.pet, Layout.away
  frame.Name:SetWidth(name.width)
  frame.Name:SetPoint("TOPLEFT", frame, "TOPLEFT", name[1], name[2])
  overlay.RoleIcon:SetPoint("TOPRIGHT", overlay, "TOPRIGHT", role[1] - GAME.width, role[2])
  frame.PetFrame:SetPoint("TOPLEFT", frame, "TOPLEFT", pet[1], pet[2])
  frame.AuraFrameContainer:SetPoint("TOPLEFT", Layout.debuffs[1], Layout.debuffs[2])
  frame.NotPresentIcon:SetPoint("LEFT", frame, "RIGHT", away[1] - GAME.width, away[2])

  setPortrait(frame, true)
  setPictures(looks[frame], true)
  redrawFace(frame)
  fitName(frame)
end

-- The game has just laid the frame out in its own way.
local function laidOut(frame)
  if not InCombatLockdown() then return widen(frame) end
  setPictures(looks[frame], false)
  setPortrait(frame, false)
  Try(frame.Name.SetTextScale, frame.Name, 1)
  frame.NotPresentIcon:SetPoint("LEFT", frame, "RIGHT", GAME.away[1], GAME.away[2])
end

local function hasAll(frame, names)
  for _, name in ipairs(names) do
    if not frame[name] then return false end
  end
  return true
end

-- Whether the frame is made as expected: a client whose frame is made otherwise keeps it as it is.
local function isComplete(frame)
  return hasAll(frame, { "HealthBarContainer", "ManaBar", "PartyMemberOverlay", "Texture", "Flash", "Name", "Portrait",
      "AuraFrameContainer", "PetFrame", "NotPresentIcon", "ToPlayerArt" })
    and hasAll(frame.HealthBarContainer, { "HealthBar", "HealthBarMask" })
    and hasAll(frame.ManaBar, { "ManaBarMask" })
    and hasAll(frame.PartyMemberOverlay, { "RoleIcon", "Status", "PVPIcon", "Disconnect", "LeaderIcon", "GuideIcon" })
end

local function create(frame)
  local art = isComplete(frame) and PartyArt.Draw("frame", frame)
  if not art then return false end
  local look = { wide = false, pictures = { { picture = frame.Texture, pieces = art, always = true } } }
  local function addGlow(picture, name, host)
    local pieces = PartyArt.Draw(name, host)
    if not pieces then return end
    local glow = { picture = picture, pieces = pieces }
    look.pictures[#look.pictures + 1] = glow
    follow(look, glow)
  end
  addGlow(frame.Flash, "threat", frame)
  addGlow(frame.PartyMemberOverlay.Status, "debuff", frame.PartyMemberOverlay)
  hooksecurefunc(frame, "ToPlayerArt", laidOut)
  hooksecurefunc(frame.Name, "SetText", function() fitName(frame) end)
  return look
end

-- Out of combat only.
function PartyBars.Widen(frame)
  if looks[frame] == nil then looks[frame] = create(frame) end
  if looks[frame] and not looks[frame].wide then widen(frame) end
end

-- Whether the frame is enlarged, or will be again at the end of the fight.
function PartyBars.Has(frame) return looks[frame] and true or false end

function PartyBars.CombatEnded()
  for frame, look in pairs(looks) do
    if look and not look.wide then widen(frame) end
  end
end
