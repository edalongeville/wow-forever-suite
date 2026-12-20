-- Small helpers every file uses.
local _, ns = ...

local function Pass(ok, ...)
  if ok then return ... end
  return nil
end

-- Calls a game function that Forever may block or not have; nil instead of an error.
function ns.Try(fn, ...)
  if type(fn) ~= "function" then return nil end
  return Pass(pcall(fn, ...))
end

ns.TITLE = "GFS Map" -- the name players see: Settings page, chat prefix

function ns.Print(message)
  print(("|cffffd100%s|r: %s"):format(ns.TITLE, message))
end
