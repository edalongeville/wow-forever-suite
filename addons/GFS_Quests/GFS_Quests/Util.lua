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

ns.TITLE = "GFS Quests" -- the name players see: Settings page, chat prefix

-- In the chat: only the answer to a command typed there (help, status).
function ns.Print(...)
  print("|cffffd100" .. ns.TITLE .. "|r:", ...)
end

-- What the player asked for could not be done: in the middle of the screen, where the game puts its own.
function ns.Warn(text)
  ns.Try(function() UIErrorsFrame:AddExternalWarningMessage(text) end)
end
