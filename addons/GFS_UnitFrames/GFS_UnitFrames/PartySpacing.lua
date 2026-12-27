-- More room between the party's frames, for the row of slots and buffs under each.
--
-- The game stacks them itself, from PartyFrame.spacing. That field is not written: the game would read
-- the addon's value in combat and be blocked. The frames are moved after it instead, out of combat; when
-- the group changes in combat, they are close together until the fight ends.
local _, ns = ...
local Read = ns.Read

local PartySpacing = {}
ns.PartySpacing = PartySpacing

local MORE = 27 -- for each frame above
PartySpacing.MORE = MORE

local base = {} -- party frame -> { point, relative to, its point, x, y }: where the game puts it
local put = {} -- party frame -> the y the addon gave it
local moved = true

local function eachFrame(fn)
  local pool = PartyFrame and PartyFrame.PartyMemberFramePool
  if not pool then return end
  for frame in pool:EnumerateActive() do fn(frame) end
end

-- The game leaves hidden frames where they are: a frame still where the addon put it keeps its base.
local function remember(frame)
  local at = { frame:GetPoint(1) }
  local y = Read(function() return at[5] end)
  if y and put[frame] and math.abs(y - put[frame]) < 0.01 then return end
  base[frame] = y and at or nil
end

local function move(frame)
  local at, index = base[frame], frame.layoutIndex
  if not at or not index or not ns.PartyBars.Has(frame) then return end
  local y = at[5] - (index - 1) * MORE
  put[frame] = index > 1 and y or nil
  frame:SetPoint(at[1], at[2], at[3], at[4], y)
end

local function apply()
  moved = not InCombatLockdown()
  if moved then eachFrame(move) end
end

-- Out of combat only, once the frames have their longer bars.
local hooked = false
function PartySpacing.Update()
  if hooked or not PartyFrame or not PartyFrame.Layout then return end
  hooked = true
  eachFrame(remember)
  hooksecurefunc(PartyFrame, "Layout", function()
    eachFrame(remember)
    apply()
  end)
  apply()
end

function PartySpacing.CombatEnded()
  if not moved then apply() end
end
