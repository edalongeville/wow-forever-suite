-- The look of the row of tabs: Group and Guild in the colours of their channels, tabs that stay readable
-- with the mouse away, and the combat log's tab hidden until the button of the bar shows it.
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
-- Opacity. With the mouse away the game fades the open tab to 40 % and the others to 20 %: here they
-- stop higher. The game's fading writes the opacity at every step, and is left as it is.
---------------------------------------------------------------------------
local OPEN, OTHER = 1, 0.75

local kept = {} -- tabs already followed

local function KeepVisible(id)
  local frame, tab = ns.Tabs.Frame(id), Tab(id)
  if not frame or not tab or kept[tab] then return end
  kept[tab] = true
  local ours = false
  local function Raise(_, alpha)
    if ours then return end
    local least = (not frame.isDocked or ns.Tabs.Selected() == id) and OPEN or OTHER
    if alpha >= least then return end
    ours = true
    Try(tab.SetAlpha, tab, least)
    ours = false
  end
  hooksecurefunc(tab, "SetAlpha", function(...) Try(Raise, ...) end)
  Raise(tab, tab:GetAlpha())
end

local function KeepAllVisible()
  for _, name in pairs(CHAT_FRAMES or {}) do
    if _G[name] then Try(KeepVisible, _G[name]:GetID()) end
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
  KeepAllVisible()
  if type(FCF_SetTemporaryWindowType) == "function" then -- the window of one conversation
    hooksecurefunc("FCF_SetTemporaryWindowType", KeepAllVisible)
  end
  if type(FCFTab_UpdateColors) == "function" then
    hooksecurefunc("FCFTab_UpdateColors", function(tab) Try(Paint, tab) end)
  end
  -- the last two: the game shows every tab again when the mouse comes over the chat, or leaves it. No
  -- script hook on the tab: it would taint what the game does next (see Channel.lua).
  for _, name in ipairs({ "FCFDock_UpdateTabs", "FCF_FadeInChatFrame", "FCF_FadeOutChatFrame" }) do
    if type(_G[name]) == "function" then hooksecurefunc(name, function() Try(Hide) end) end
  end
end
