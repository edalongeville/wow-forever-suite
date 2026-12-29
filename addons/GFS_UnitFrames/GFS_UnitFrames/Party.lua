-- The party's frames, in place of the game's: one per member, and one for the
-- player, besides their own frame of the game.
--
-- They hang from the game's frames, which stay in place but transparent and deaf to the mouse. So they
-- show, hide, change size (Edit Mode) and change unit with them, in combat too.
local _, ns = ...
local Try, View, Layout = ns.Try, ns.View, ns.Layout

local Party = {}
ns.Party = Party

local AWAY = 10000 -- out of the screen
local hidden = {} -- the game's frames made transparent
local setting = false

-- The mouse goes through what the game shows. Out of combat only.
local function deaf(frame)
  if frame then Try(frame.EnableMouse, frame, false) end
end

-- What the game puts on a member's frame and that takes the mouse goes out of the screen.
local function sendAway(frame)
  for _, part in ipairs({ frame.AuraFrameContainer or false, frame.PetFrame or false }) do
    if part then Try(part.SetPoint, part, "TOPLEFT", frame, "TOPLEFT", 0, AWAY) end
  end
  local icon = frame.NotPresentIcon
  if icon then Try(icon.SetPoint, icon, "LEFT", frame, "RIGHT", 0, AWAY) end
end

local function transparent(frame)
  if setting then return end
  setting = true
  frame:SetAlpha(0)
  setting = false
end

-- Makes one of the game's member frames transparent, for good. Out of combat only.
function Party.HideGame(frame)
  if not hidden[frame] then
    hidden[frame] = true
    hooksecurefunc(frame, "SetAlpha", transparent) -- the game sets it for a member in another phase
    if frame.ToPlayerArt then hooksecurefunc(frame, "ToPlayerArt", sendAway) end
  end
  transparent(frame)
  local health = frame.HealthBarContainer
  for _, part in ipairs({ frame, health or false, health and health.HealthBar or false, frame.ManaBar or false }) do
    deaf(part or nil)
  end
  sendAway(frame)
end

-- What the player chose: { mode = "bars" or "tiles", buffs = "right" or "below", portrait = }.
function Party.Choice() return ns.db.party end

-- parent: the game's frame. own: the player's, there while the first member's frame is. sample: an invented
-- member (Preview.lua), who has no unit.
function Party.Create(parent, own, place, sample)
  local view = View.Create(parent, {
    gameFrame = own and PlayerFrame or parent, unit = own and "player" or nil, box = place.box,
    range = not own and not sample,
  })
  local container = PlayerFrame and PlayerFrame.PlayerFrameContainer
  View.FollowThreat(view, own and container and container.FrameFlash or not own and parent.Flash or nil)
  return view
end

-- host: what the frames are placed from, the game's PartyFrame by default.
function Party.Place(view, place, host)
  view.frame:SetPoint("TOPLEFT", host or PartyFrame, "TOPLEFT", place.x, place.y)
  View.Place(view, place)
end

-- index: 1 to 4 for a member, 0 for the player.
function Party.Where(index) return Layout.Party(index, Party.Choice(), #ns.Buffs.Slots()) end
