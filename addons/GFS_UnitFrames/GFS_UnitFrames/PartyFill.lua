-- What fills the party's health and mana bars once they are enlarged: the game's classic bar, coloured
-- like its own art. That art has clear edges, which its masks and its small boxes hide: stretched, they
-- leave a gap between the bar and the frame.
local _, ns = ...
local Try = ns.Try

local PartyFill = {}
ns.PartyFill = PartyFill

local CLASSIC = "Interface\\TargetingFrame\\UI-StatusBar"
-- By the end of the name of the game's art. A bar of another kind keeps that art.
local COLOURS = {
  health = { 0.36, 0.83, 0.21 },
  mana = { 0.02, 0.34, 0.89 },
  rage = { 0.85, 0.1, 0.06 },
  energy = { 0.9, 0.85, 0.1 },
  focus = { 0.95, 0.5, 0.26 },
}
local OFFLINE = { 0.5, 0.5, 0.5 } -- the game takes the colour off its art: no use on a grey one

local fills = {} -- bar -> { frame =, wide =, art = the game's atlas, kind = }
local painting = false -- the hooks must not answer to the addon's own calls

local function set(bar, texture, colour)
  painting = true
  Try(bar.SetStatusBarTexture, bar, texture)
  Try(bar.SetStatusBarColor, bar, unpack(colour))
  painting = false
end

local function paint(bar)
  local fill = fills[bar]
  local colour = COLOURS[fill.kind]
  if not fill.wide or not colour then return end
  if fill.kind == "health" and ns.Offline(ns.UnitOf(fill.frame)) then colour = OFFLINE end
  set(bar, CLASSIC, colour)
end

local function remember(bar, art)
  if type(art) ~= "string" then return end
  fills[bar].art, fills[bar].kind = art, art:lower():match("%-bar%-(%a+)$")
end

-- The art the game gave the bar, unless the addon's is there.
local function readArt(bar)
  local texture = Try(bar.GetStatusBarTexture, bar)
  remember(bar, texture and Try(texture.GetAtlas, texture))
end

local function follow(frame, bar)
  fills[bar] = { frame = frame }
  local function repaint()
    if not painting then paint(bar) end
  end
  -- another kind of power: a druid who shifts, another member in the same frame
  hooksecurefunc(bar, "SetStatusBarTexture", function(_, art)
    if painting then return end
    remember(bar, art)
    paint(bar)
  end)
  hooksecurefunc(bar, "SetStatusBarColor", repaint)
  hooksecurefunc(bar, "SetStatusBarDesaturated", repaint) -- the member went offline or came back
end

-- wide: whether the frame is enlarged; else the bars get the game's art back. Allowed in combat. After
-- each time the game laid the frame out: it gives the health bar its art again.
function PartyFill.Set(frame, wide)
  for _, bar in ipairs({ frame.HealthBarContainer.HealthBar, frame.ManaBar }) do
    if not fills[bar] then follow(frame, bar) end
    local fill = fills[bar]
    readArt(bar)
    fill.wide = wide
    if wide then paint(bar) elseif COLOURS[fill.kind] then set(bar, fill.art, { 1, 1, 1 }) end
  end
end
