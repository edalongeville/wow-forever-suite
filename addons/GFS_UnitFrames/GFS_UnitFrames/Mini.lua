-- The mini frames, an option: the player and the party once more, in one line to put anywhere on the screen.
-- Each has the role, the first name, the health bar and its %, and the dispel button; the bar takes the same
-- clicks as the others, and goes from green to red as the health goes down.
--
-- Shift + left click moves the line, out of combat: the game does not let an addon move buttons that cast in
-- combat. The game shows and hides the frames by itself, in combat too.
local _, ns = ...
local Read, Layout, View, Member = ns.Read, ns.Layout, ns.View, ns.Member

local Mini = {}
ns.Mini = Mini

local IN_PARTY = "[group:raid] hide; [group] show; hide"
local WITH_SOLO = "[group:raid] hide; show"
local WITH_SAMPLE = "[group:raid] hide; [group][nocombat] show; hide"
local SAMPLE = "[group][combat] hide; show"
local HIDDEN = "hide"
local HOME = { "CENTER", "CENTER", 0, -180 } -- until the player moves it

local host -- the line
local samples, handle -- the invented members' parent, and what the mouse holds to move them
local overlays = {} -- 0 for the player, 1 to 4 for the members
local invented = {}

function Mini.Enabled() return ns.db.mini.on == true end

-- The player's own while alone too.
function Mini.Solo() return ns.db.mini.solo ~= false end

local function visibility(on, sample)
  if not on then return HIDDEN end
  if Mini.Solo() then return WITH_SOLO end
  return sample and WITH_SAMPLE or IN_PARTY
end

local function place()
  local at = ns.db.mini.at or HOME
  host:ClearAllPoints()
  host:SetScale(Read(PartyFrame.GetScale, PartyFrame) or 1) -- as large as the party's frames are asked to be
  host:SetPoint(at[1], UIParent, at[2], at[3], at[4])
end

-- Also called when a fight starts: from then on the game would refuse it.
function Mini.Drop()
  if not host or not host.moving then return end
  host.moving = false
  host:StopMovingOrSizing()
  local point, _, toPoint, x, y = host:GetPoint(1)
  if point then ns.db.mini.at = { point, toPoint, x, y } end
end

-- By the mouse button and not by the game's drag events: with these, a click during which the mouse moves a
-- little casts nothing.
local function movable(frame)
  frame:HookScript("OnMouseDown", function(_, button)
    if button ~= "LeftButton" or not IsShiftKeyDown() or InCombatLockdown() then return end
    host.moving = true
    host:StartMoving()
  end)
  frame:HookScript("OnMouseUp", Mini.Drop)
end

local function createOverlay(parent, options, index)
  options.noPower, options.simple = true, true
  return Member.Create(View.Create(parent, options), Layout.Mini(index))
end

local function createReal(index)
  local options = { unit = "player", gameFrame = PlayerFrame }
  if index > 0 then
    options = { unit = "party" .. index, range = true }
    ns.EachPartyFrame(function(frame)
      if frame.layoutIndex == index then options.gameFrame = frame end
    end)
  end
  local overlay = createOverlay(host, options, index)
  if index > 0 then
    RegisterStateDriver(overlay.frame, "visibility", "[@party" .. index .. ",exists] show; hide")
  end
  for _, button in ipairs({ overlay.bars, overlay.dispel.button }) do
    button:SetAttribute("shift-type1", "") -- the game's way to say: nothing, not even what the click does without Shift
    movable(button)
  end
  return overlay
end

local function create()
  host = CreateFrame("Frame", nil, UIParent)
  host:SetFrameStrata("LOW")
  host:SetSize(Layout.MINI_WIDTH, Layout.MINI_HEIGHT)
  host:SetMovable(true)
  host:SetClampedToScreen(true)
  host:HookScript("OnHide", Mini.Drop)
  for index = 0, 4 do overlays[index] = createReal(index) end
end

-- The sample party's members, while the player is alone.
local function drawSamples(on)
  if on and not samples then
    samples = CreateFrame("Frame", nil, host)
    samples:SetAllPoints(host)
    handle = CreateFrame("Frame", nil, samples) -- their own buttons do not take the mouse
    handle:SetPoint("TOPLEFT", host, "TOPLEFT", Layout.Mini(1).x, 0)
    handle:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT")
    handle:EnableMouse(true)
    movable(handle)
    for index = 1, 4 do
      invented[index] = createOverlay(samples, {}, index)
      ns.Preview.NoMouse(invented[index])
    end
  end
  if not samples then return end
  RegisterStateDriver(samples, "visibility", on and SAMPLE or HIDDEN)
  if not on then return end
  for index, overlay in ipairs(invented) do
    Member.Place(overlay, Layout.Mini(index), host)
    ns.Sample.Fill(overlay, ns.Preview.Who(index))
  end
end

-- Applies the option. Out of combat only.
function Mini.Update()
  local on = Mini.Enabled() and PartyFrame ~= nil
  if not on and not host then return end
  if not host then create() end
  local sample = on and ns.Preview.Enabled()
  RegisterStateDriver(host, "visibility", visibility(on, sample))
  if on and not host.moving then place() end
  for index, overlay in pairs(overlays) do
    ns.Frames.Set(overlay.frame, on and overlay or nil)
    if on then Member.Place(overlay, Layout.Mini(index), host) end
  end
  drawSamples(sample)
end
