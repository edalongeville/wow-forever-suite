-- Centres the player's name in its box. The game writes it 1.5 units too low there, and sets its
-- place again each time it draws the frame.
local _, ns = ...

local PlayerNameText = {}
ns.PlayerNameText = PlayerNameText

local X, Y = 149, -35.5 -- the game's own X, and the middle of the box
local GAME_Y = -37

local function centre()
  local main = PlayerFrame.PlayerFrameContent and PlayerFrame.PlayerFrameContent.PlayerFrameContentMain
  if not main then return end
  PlayerName:ClearAllPoints()
  PlayerName:SetPoint("CENTER", main, "TOPLEFT", X, ns.db.party.noOwn and GAME_Y or Y)
end
PlayerNameText.Place = centre -- after a change of that choice

function PlayerNameText.Build()
  if not PlayerFrame or not PlayerName or type(PlayerFrame_UpdatePlayerNameTextAnchor) ~= "function" then
    return
  end
  hooksecurefunc("PlayerFrame_UpdatePlayerNameTextAnchor", centre)
  centre()
end
