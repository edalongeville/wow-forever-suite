-- The party's frames, in place of the game's: one per member, and in the compact kinds one for the player,
-- besides their own frame of the game.
--
-- They hang from the game's frames, which stay in place but transparent and deaf to the mouse. So they
-- show, hide, change size (Edit Mode) and change unit with them, in combat too.
local _, ns = ...
local Try, View, Layout, Member = ns.Try, ns.View, ns.Layout, ns.Member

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
local function hideGame(frame)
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

-- What the player chose: { mode = "original", "bars" or "tiles"; for the bars, buffs = "right" or "below", and
-- portrait = }.
function Party.Choice() return ns.db.party end

-- noOwn: the addon leaves the player's frame alone, and makes none of its own for them.
function Party.HasOwn() return Layout.Kind(Party.Choice()).own == true and not Party.Choice().noOwn end

-- index: 1 to 4 for a member, 0 for the player.
function Party.Where(index)
  return Layout.Kind(Party.Choice()).place(index, Party.Choice(), #ns.Buffs.Slots())
end

-- The player's, besides their own frame of the game. parent: the frame it shows with.
function Party.CreateOwn(parent)
  local view = View.Create(parent, { gameFrame = PlayerFrame, unit = "player" })
  local container = PlayerFrame.PlayerFrameContainer
  View.FollowThreat(view, container and container.FrameFlash)
  return Member.Create(view, Party.Where(0), ns.PartyAuras.Create)
end

local function createMember(gameFrame)
  local view = View.Create(gameFrame, { gameFrame = gameFrame, range = true })
  View.FollowThreat(view, gameFrame.Flash)
  return Member.Create(view, Party.Where(gameFrame.layoutIndex), ns.PartyAuras.Create)
end

local members = {} -- the game's frame -> overlay
local own -- the player's

-- It shows with the first member's frame, which may be another one after the game set them up again.
local function attachOwn(first)
  local wanted = first ~= nil and Party.HasOwn()
  if wanted and not own then own = Party.CreateOwn(first) end
  if not own then return end
  own.frame:SetShown(wanted)
  ns.Frames.Set(own.frame, wanted and own or nil)
  if not wanted then return end
  if own.frame:GetParent() ~= first then
    own.frame:SetParent(first)
    own.frame:SetFrameLevel(first:GetFrameLevel() + 10)
  end
  Member.Place(own, Party.Where(0), PartyFrame)
end

-- Creates what is missing and puts everything in its place. Out of combat only.
function Party.Attach()
  if not PartyFrame then return end
  local first
  ns.EachPartyFrame(function(gameFrame)
    local index = gameFrame.layoutIndex
    if not index then return end
    if index == 1 then first = gameFrame end
    hideGame(gameFrame)
    members[gameFrame] = members[gameFrame] or createMember(gameFrame)
    Member.Place(members[gameFrame], Party.Where(index), PartyFrame)
    ns.Frames.Set(gameFrame, members[gameFrame])
  end)
  attachOwn(first)
end
