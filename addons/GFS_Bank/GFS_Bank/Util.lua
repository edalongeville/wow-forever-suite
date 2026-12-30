-- Shared helpers and constants: printing, error-safe API calls, textures, sizes. Loaded right
-- after the locales; every other file uses it.
local _, ns = ...

ns.UI = {} -- what is shown in the bank window (Buttons.lua, Window.lua, View.lua)

ns.TITLE = "GFS Bank" -- the name players see: Settings page, chat prefix

function ns.Print(...)
  print("|cffffd100" .. ns.TITLE .. "|r:", ...)
end

-- Calls fn when it exists, never raises: Forever blocks some APIs, and a missing or failing one
-- must only leave a value out.
local function after(ok, ...)
  if ok then return ... end
  return nil
end
function ns.Try(fn, ...)
  if type(fn) ~= "function" then return nil end
  return after(pcall(fn, ...))
end

function ns.ItemIDFromLink(link)
  return link and tonumber(link:match("item:(%d+)")) or nil
end

-- In combat the game refuses to move items: C_Container.PickupContainerItem is protected there (a
-- call from an addon opens the "action blocked" popup), so we do not call it.
function ns.InCombat()
  return InCombatLockdown ~= nil and InCombatLockdown() and true or false
end

-- A message in the game's red error area (top of the screen), else in the chat.
function ns.ShowError(msg)
  if UIErrorsFrame and UIErrorsFrame.AddMessage then
    UIErrorsFrame:AddMessage(msg, 1, 0.1, 0.1)
  else
    ns.Print(msg)
  end
end

ns.TEX = {
  HIGHLIGHT = "Interface\\Buttons\\ButtonHilight-Square",
  TOGGLE_HIGHLIGHT = "Interface\\Buttons\\UI-PlusButton-Hilight", -- the game's, for both + and -
  PLUS = "Interface\\Buttons\\UI-PlusButton-Up",
  MINUS = "Interface\\Buttons\\UI-MinusButton-Up",
  EMPTY_SLOT = "Interface\\PaperDoll\\UI-Backpack-EmptySlot",
  QUEST_BANG = "Interface\\ContainerFrame\\UI-Icon-QuestBang",
  QUEST_BORDER = "Interface\\ContainerFrame\\UI-Icon-QuestBorder",
}

-- Where our list goes in the game's bank panel, in place of its slots: below the search row, above
-- the line over the bank bags, inside the edge shadows.
ns.K = {
  LEFT = 22, RIGHT = 20, TOP = 60, BOTTOM = 116,
  SCROLLBAR_W = 22, -- room taken by the scroll bar, when there is one
  BASE = 37,        -- an item button's natural size; other sizes are made by scaling
}
