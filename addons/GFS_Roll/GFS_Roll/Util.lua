-- Small helpers every file uses.
local _, ns = ...

ns.TITLE = "GFS Roll" -- the name players see: Settings page, chat prefix

local function Print(...)
  print("|cffffd100" .. ns.TITLE .. "|r:", ...)
end
ns.Print = Print -- only to answer a command typed in the chat, and for the debug messages

-- What could not be done, in the middle of the screen: nothing goes to the chat on its own.
function ns.Warn(text)
  ns.Try(function() UIErrorsFrame:AddExternalWarningMessage(text) end)
end

local function Debug(...)
  if GFS_RollDB and GFS_RollDB.settings.debug then
    Print("|cff888888[debug]|r", ...)
  end
end
ns.Debug = Debug

-- Calls a game API that Forever may block or not have: nil instead of an error, every result
-- otherwise (CHARTER.md §2).
local function After(ok, ...)
  if ok then return ... end
  return nil
end
function ns.Try(fn, ...)
  if type(fn) ~= "function" then return nil end
  return After(pcall(fn, ...))
end

local function ItemID(link)
  return link and tonumber(link:match("item:(%d+)"))
end
ns.ItemID = ItemID

local function ShortName(name)
  if not name then return "?" end
  if Ambiguate then return Ambiguate(name, "short") end
  return (name:match("^[^-]+")) or name
end
ns.ShortName = ShortName

-- The item's icon, a question mark when the game does not give it. The global functions error on the
-- Forever client, so C_Item is asked first.
function ns.ItemIcon(itemID)
  return ns.Try(C_Item and C_Item.GetItemIconByID, itemID) or ns.Try(GetItemIcon, itemID)
    or "Interface\\Icons\\INV_Misc_QuestionMark"
end

-- The roll a window of the game shows, or nil (reading a field of a forbidden frame errors).
function ns.RollID(frame)
  return ns.Try(function() return frame.rollID end)
end
