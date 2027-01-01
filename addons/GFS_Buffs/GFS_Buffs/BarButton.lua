-- The addon's icon in the bar of buttons beside the chat (Shared/ChatBar.lua), under the dice of GFS
-- Roll: opens the options.
local _, ns = ...

local BarButton = {}
ns.BarButton = BarButton

local ORDER = 30 -- in the top group: 10 is the game menu of GFS Chat, 20 the dice of GFS Roll

local icon
local SHAPE = "gamepad-radial-icon-viewbuffs" -- the game's own image for buffs, from its gamepad menu: no square
local SIZE = 22 -- the bar's buttons

-- Puts the image on the button, in its own proportions. Should the game not have it, the addon's icon in
-- grey: in its bright blue it drew the eye.
local function draw(texture)
  local info = ns.Try(C_Texture and C_Texture.GetAtlasInfo, SHAPE)
  local width, height = info and info.width or 0, info and info.height or 0
  if width <= 0 or height <= 0 then
    texture:SetDesaturated(true)
    return
  end
  texture:SetAtlas(SHAPE)
  local scale = SIZE / math.max(width, height)
  texture:ClearAllPoints()
  texture:SetPoint("CENTER", icon, "CENTER")
  texture:SetSize(width * scale, height * scale)
end

function BarButton.Build()
  icon = GFS_ChatBar:Add({ id = "GFS_Buffs.options", group = "top", order = ORDER, name = "GFS_BuffsBarButton",
    icon = ns.ICON, title = ns.TITLE, OnClick = function() ns.Options.Open() end })
  for _, region in ipairs({ icon:GetRegions() }) do
    if region:GetObjectType() == "Texture" and region:GetDrawLayer() == "ARTWORK" then
      draw(region)
    end
  end
end
