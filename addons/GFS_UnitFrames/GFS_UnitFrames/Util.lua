-- Small helpers shared by every file.
local _, ns = ...

-- Calls a game API that may be missing or blocked on Forever; nil instead of an error.
local function after(ok, ...)
  if ok then return ... end
  return nil
end
function ns.Try(fn, ...)
  if type(fn) ~= "function" then return nil end
  return after(pcall(fn, ...))
end

-- Forever hands addons "secret" values for some data (unit health, power...): the game's widgets
-- can show them, but an addon may not compare them or do arithmetic on them. Plain() turns a
-- secret value into nil, so the caller treats it as unknown.
function ns.Plain(v)
  if v ~= nil and type(issecretvalue) == "function" and issecretvalue(v) then return nil end
  return v
end

-- Try() + Plain() on the first two results.
function ns.Read(fn, ...)
  local a, b = ns.Try(fn, ...)
  return ns.Plain(a), ns.Plain(b)
end

-- The unit a frame shows, its own or its parent's as the game's secure buttons have it; nil for none.
function ns.UnitOf(frame)
  local unit = frame:GetAttribute("unit")
  if unit == nil and frame:GetAttribute("useparent-unit") then return ns.UnitOf(frame:GetParent()) end
  return unit
end

-- Calls fn regularly while the frame is on screen, for what the game has no event for.
function ns.Every(frame, seconds, fn)
  local elapsed = 0
  frame:SetScript("OnUpdate", function(_, passed)
    elapsed = elapsed + passed
    if elapsed < seconds then return end
    elapsed = 0
    fn()
  end)
end

-- Calls fn for each of the party's frames with portraits.
function ns.EachPartyFrame(fn)
  local pool = PartyFrame and PartyFrame.PartyMemberFramePool
  if not pool then return end
  for frame in pool:EnumerateActive() do fn(frame) end
end

-- Whether a unit is known to be offline. Unknown is no: nothing is held back on a doubt.
function ns.Offline(unit) return unit ~= nil and ns.Read(UnitIsConnected, unit) == false end

ns.TITLE = "GFS UnitFrames" -- the name players see: Settings page, chat prefix

function ns.Print(...)
  print("|cffffd100" .. ns.TITLE .. "|r:", ...)
end
