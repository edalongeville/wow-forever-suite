-- The addon's icon in the bar of buttons beside the chat (Shared/ChatBar.lua), under the dice of GFS
-- Roll: shows or hides the button, and tells when something waits while it is hidden.
local _, ns = ...

local BarButton = {}
ns.BarButton = BarButton

local ORDER = 30 -- in the top group: 10 is the game menu of GFS Chat, 20 the dice of GFS Roll

local icon
local SIZE = 22 -- the bar's buttons
-- An eye, one of the game's own images, cut out: its name, its size, and where the drawing is in it (left,
-- top, right, bottom), for there is much empty room around.
local IMAGE = { "GM-icon-visible", 80, 80, 17, 23, 63, 54 }

function BarButton.Toggle()
  ns.account.shown = not ns.account.shown
  ns.Options.Refresh()
  ns.Prompt.Update() -- in combat, after the fight
end

-- The drawing fills the button's width or height, in its middle.
local function draw(texture)
  local name, width, height, left, top, right, bottom = unpack(IMAGE)
  local scale = SIZE / math.max(right - left, bottom - top)
  texture:SetAtlas(name)
  texture:ClearAllPoints()
  texture:SetPoint("CENTER", icon, "CENTER", (width - left - right) / 2 * scale, (top + bottom - height) / 2 * scale)
  texture:SetSize(width * scale, height * scale)
end

function BarButton.Build()
  icon = GFS_ChatBar:Add({ id = "GFS_Buffs.toggle", group = "top", order = ORDER, name = "GFS_BuffsBarButton",
    icon = ns.ICON, title = ns.TITLE, OnClick = BarButton.Toggle })
  for _, region in ipairs({ icon:GetRegions() }) do
    if region:GetObjectType() == "Texture" and region:GetDrawLayer() == "ARTWORK" then
      draw(region)
    end
  end
  -- the game's notification point, as on the "?" of GFS Chat
  local dot = icon:CreateTexture(nil, "OVERLAY")
  dot:SetSize(16, 16)
  dot:SetPoint("CENTER", icon, "TOPRIGHT", -2, -2)
  ns.Try(dot.SetAtlas, dot, "UI-HUD-MicroMenu-Communities-Icon-Notification")
  dot:Hide()
  icon.dot = dot
end

function BarButton.Notify(on)
  if icon then icon.dot:SetShown(on) end
end
