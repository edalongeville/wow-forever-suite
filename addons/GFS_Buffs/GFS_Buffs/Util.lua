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

-- First name and surname, nil while the game does not tell them.
function ns.FullName(unit)
  local name, surname = ns.Read(UnitName, unit)
  if not name or name == UNKNOWNOBJECT then return nil end
  return surname and surname ~= "" and name .. " " .. surname or name
end

ns.TITLE = "GFS Buffs" -- the name players see: Settings page, chat prefix
ns.ICON = "Interface\\Icons\\Spell_Holy_MagicalSentry" -- as in the .toc

function ns.Print(...)
  print("|cffffd100" .. ns.TITLE .. "|r:", ...)
end
