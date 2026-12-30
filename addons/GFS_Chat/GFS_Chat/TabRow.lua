-- The look of the row of tabs: Group and Guild in the colours of their channels, and the combat log's
-- tab hidden until the button of the bar shows it.
--
-- Only widget methods, right after the game has drawn the row: the combat log stays in the game's own
-- list of windows, and keeps recording.
local _, ns = ...
local Try = ns.Try

local TabRow = {}
ns.TabRow = TabRow

local LOG = 2
local CHANNEL = { guild = "GUILD", group = "PARTY" }
local TEXTURES = { "ActiveLeft", "ActiveMiddle", "ActiveRight", "HighlightLeft", "HighlightMiddle",
  "HighlightRight", "glow" }

local function Tab(id) return _G["ChatFrame" .. id .. "Tab"] end

---------------------------------------------------------------------------
-- Colours
---------------------------------------------------------------------------
local function Paint(tab)
  local id = tab:GetID()
  for key, channel in pairs(CHANNEL) do
    local color = ns.Tabs.Find(key) == id and ChatTypeInfo[channel]
    if color then
      tab:GetFontString():SetTextColor(color.r, color.g, color.b)
      for _, name in ipairs(TEXTURES) do
        if tab[name] then tab[name]:SetVertexColor(color.r, color.g, color.b) end
      end
    end
  end
end

function TabRow.PaintAll()
  for key in pairs(CHANNEL) do
    local id = ns.Tabs.Find(key)
    if id and Tab(id) then Try(Paint, Tab(id)) end
  end
end

---------------------------------------------------------------------------
-- The combat log. db.combatLog: true once shown, false once hidden, nil before the first click
---------------------------------------------------------------------------
local before -- the tab to go back to

-- Never hides the tab of the window on the screen, however it came there.
local function Hide()
  local frame, tab = ns.Tabs.Frame(LOG), Tab(LOG)
  if ns.db.combatLog or not frame or not tab then return end
  if frame.isDocked then
    if ns.Tabs.Selected() == LOG then return end
    tab:Hide()
    tab:SetWidth(1) -- the next tabs are placed against it
  elseif ns.db.combatLog == false then -- a window the player put aside is left there until the button is used
    frame:Hide()
    tab:Hide()
  end
end

function TabRow.LogShown()
  local tab = Tab(LOG)
  return tab and tab:IsShown() and true or false
end

function TabRow.ToggleLog()
  local frame, tab = ns.Tabs.Frame(LOG), Tab(LOG)
  if not frame or not tab then return end
  if TabRow.LogShown() then
    ns.db.combatLog = false
    if frame.isDocked and ns.Tabs.Selected() == LOG then ns.Tabs.Select(before or 1) end
    Hide()
  else
    ns.db.combatLog = true
    before = ns.Tabs.Selected()
    if frame.isDocked then
      ns.Tabs.Select(LOG) -- the game draws the row again, with the tab
    else
      frame:Show()
      tab:Show()
    end
  end
end

---------------------------------------------------------------------------
function TabRow.Refresh()
  Try(Hide)
  TabRow.PaintAll()
end

function TabRow.Start()
  if type(FCFTab_UpdateColors) == "function" then
    hooksecurefunc("FCFTab_UpdateColors", function(tab) Try(Paint, tab) end)
  end
  -- the last two: the game shows every tab again when the mouse comes over the chat, or leaves it. No
  -- script hook on the tab: it would taint what the game does next (see Channel.lua).
  for _, name in ipairs({ "FCFDock_UpdateTabs", "FCF_FadeInChatFrame", "FCF_FadeOutChatFrame" }) do
    if type(_G[name]) == "function" then hooksecurefunc(name, function() Try(Hide) end) end
  end
end
