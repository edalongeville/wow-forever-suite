-- The bank's background over the chat's, in black (option, off by default).
--
-- A texture of the addon's own, added to what is under it: with ADD, the picked colour and opacity stay
-- exactly the player's, only the grain comes on top. The game's texture is not changed; its opacity,
-- which the game moves when the mouse comes and goes, is followed.
local _, ns = ...
local Try = ns.Try

local Texture = {}
ns.Texture = Texture

local ATLAS = "bank-frame-background" -- Blizzard_UIPanels_Game, BankFrameTemplate
local STRENGTH = 0.5 -- of the grain: 0 plain black, 1 the bank's own brightness, in grey

local grains = {} -- [frame] = its texture

local function Make(frame)
  local under = _G[frame:GetName() .. "Background"]
  if not under then return end
  local grain = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
  grain:SetAtlas(ATLAS)
  grain:SetHorizTile(true)
  grain:SetVertTile(true)
  grain:SetAllPoints(under)
  grain:SetDesaturated(true)
  grain:SetVertexColor(STRENGTH, STRENGTH, STRENGTH)
  grain:SetBlendMode("ADD")
  grain:SetAlpha(under:GetAlpha())
  hooksecurefunc(under, "SetAlpha", function(_, alpha) Try(grain.SetAlpha, grain, alpha) end)
  grains[frame] = grain
end

-- Nothing is made until the option is on.
function Texture.Refresh()
  for _, name in pairs(CHAT_FRAMES or {}) do
    local frame = _G[name]
    if frame and ns.db.texture and not grains[frame] then Try(Make, frame) end
    if grains[frame] then grains[frame]:SetShown(ns.db.texture) end
  end
end

function Texture.Start()
  Texture.Refresh()
  -- the window of one conversation, made when it starts
  if type(FCF_SetTemporaryWindowType) == "function" then
    hooksecurefunc("FCF_SetTemporaryWindowType", function() Texture.Refresh() end)
  end
end
