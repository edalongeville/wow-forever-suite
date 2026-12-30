-- A light on a chat tab until the player opens it. The addon's own texture: the game's flashing tabs
-- are left to the game.
local _, ns = ...
local Try = ns.Try

local Glow = {}
ns.Glow = Glow

local lights = {} -- [window ID] = texture

function Glow.Stop(id)
  if lights[id] then lights[id]:Hide() end
end

function Glow.Start(id)
  local tab, frame = _G["ChatFrame" .. id .. "Tab"], ns.Tabs.Frame(id)
  if not tab or not frame or frame:IsShown() then return end
  local light = lights[id]
  if not light then
    light = tab:CreateTexture(nil, "OVERLAY")
    light:SetTexture("Interface\\ChatFrame\\ChatFrameTab-NewMessage")
    light:SetBlendMode("ADD")
    light:SetPoint("BOTTOMLEFT", tab, "BOTTOMLEFT", 4, -2)
    light:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -4, -2)
    light:SetHeight(24)
    light:SetVertexColor(1, 0.5, 1)
    lights[id] = light
    local blink = Try(light.CreateAnimationGroup, light)
    if blink then
      blink:SetLooping("BOUNCE")
      local alpha = blink:CreateAnimation("Alpha")
      alpha:SetFromAlpha(1)
      alpha:SetToAlpha(0.2)
      alpha:SetDuration(0.7)
      blink:Play()
    end
  end
  light:Show()
end

-- Not a script hook on the window: it would taint what the game does next (see Channel.lua).
function Glow.Watch()
  if type(FCFDock_SelectWindow) ~= "function" then return end
  hooksecurefunc("FCFDock_SelectWindow", function(_, frame) Try(function() Glow.Stop(frame:GetID()) end) end)
end
