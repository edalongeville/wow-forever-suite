-- The game's row of menu buttons (character, professions, talents, quests...), shown when it is asked
-- for: the "?" of the bar beside the chat brings it above the chat, and the next click puts it away.
--
-- It is the game's own row, moved for that moment. Buttons drawn by the addon would open the windows
-- from the addon, which the game refuses in combat.
--
-- It is made see-through and deaf to the mouse, never hidden: Hide and Show would run the game's own
-- code for those buttons from the addon, with its taint.
local _, ns = ...
local Try = ns.Try

local GameMenu = {}
ns.GameMenu = GameMenu

local open, editing = false, false
local clicks -- hears the mouse while the menu is open
local home   -- while it is above the chat: its own anchors
local seen   -- what was last asked of the game's row: nil until it is first put away

-- Its usual place. The game moves it into its own frames for a while (vehicles, full screen windows).
local function AtHome()
  local parent = MicroMenu:GetParent()
  return parent == MicroMenuContainer or parent == UIParent
end

local function Anchor(points)
  MicroMenu:ClearAllPoints()
  for _, point in ipairs(points) do MicroMenu:SetPoint(unpack(point)) end
end

-- Room above the tabs, for the row and its border.
local BORDER = 12
local function Fits(dock)
  local top = dock:GetTop() * dock:GetEffectiveScale()
  local height = (MicroMenu:GetHeight() + 2 * BORDER) * MicroMenu:GetEffectiveScale()
  return top + height <= UIParent:GetTop() * UIParent:GetEffectiveScale()
end

local function Place()
  local dock = GENERAL_CHAT_DOCK
  if not open or not AtHome() or not dock or InCombatLockdown() and MicroMenu:IsProtected() then return end
  if select(2, MicroMenu:GetPoint(1)) == dock then return end -- already there
  if not Fits(dock) then return end -- a chat at the top of the screen: it shows at its usual place
  home = {}
  for i = 1, MicroMenu:GetNumPoints() do home[i] = { MicroMenu:GetPoint(i) } end
  Anchor({ { "BOTTOMLEFT", dock, "TOPLEFT", BORDER, BORDER } })
end

local function PutBack()
  if home and AtHome() then Anchor(home) end -- elsewhere, the game has placed it
  home = nil
end

-- Put away: neither asked for, nor in use by the game.
function GameMenu.Away()
  return not (open or editing) and GameMenu.On() and AtHome()
end

local function Apply()
  local show = not GameMenu.Away()
  if show == seen or seen == nil and show then return end
  seen = show
  MicroMenu:SetAlpha(show and 1 or 0)
  for _, button in ipairs({ MicroMenu:GetChildren() }) do
    if button.layoutIndex then -- the menu's buttons, not what else is on it
      button:EnableMouse(show)
      if not show and GameTooltip:GetOwner() == button then GameTooltip:Hide() end
    end
  end
end

-- With a gamepad the game hides its row itself.
function GameMenu.On()
  return ns.db.gameMenu and MicroMenu ~= nil and not Try(InputUtil and InputUtil.IsGamepadUIEnabled)
end

-- The game's notification point, on the "?" too when at least one button of the row has it.
function GameMenu.Notify()
  local dot, on = ns.Buttons.menu and ns.Buttons.menu.dot, false
  if not dot or not MicroMenu then return end
  for _, button in ipairs({ MicroMenu:GetChildren() }) do
    if button.layoutIndex and button:IsShown() and Try(button.HasNotification, button) then on = true end
  end
  dot:SetShown(on)
end

function GameMenu.Refresh()
  if not MicroMenu then return end
  Try(Apply)
  ns.MenuAlert.Refresh()
end

function GameMenu.Close()
  open = false
  Try(PutBack)
  clicks:UnregisterEvent("GLOBAL_MOUSE_UP")
  GameMenu.Refresh()
end

function GameMenu.Toggle()
  if open then return GameMenu.Close() end
  open = true
  Try(Place)
  clicks:RegisterEvent("GLOBAL_MOUSE_UP")
  GameMenu.Refresh()
end

function GameMenu.Start()
  clicks = CreateFrame("Frame")
  clicks:SetScript("OnEvent", function()
    if ns.Buttons.menu and ns.Buttons.menu:IsMouseOver() then return end -- its own click
    C_Timer.After(0, GameMenu.Close) -- once the game has handled the click
  end)
  if not MicroMenu then return end
  hooksecurefunc(MicroMenu, "SetParent", GameMenu.Refresh)
  for _, button in ipairs({ MicroMenu:GetChildren() }) do
    if button.SetHasNotification then
      hooksecurefunc(button, "SetHasNotification", function() Try(GameMenu.Notify) end)
    end
  end
  -- the game has just put the row back at its usual place
  if MicroMenu.AnchorToMenuContainer then
    hooksecurefunc(MicroMenu, "AnchorToMenuContainer", function() Try(Place) end)
  end
  for event, on in pairs({ ["EditMode.Enter"] = true, ["EditMode.Exit"] = false }) do
    Try(function()
      EventRegistry:RegisterCallback(event, function()
        editing = on
        if open then GameMenu.Close() end
        GameMenu.Refresh()
      end, GameMenu)
    end)
  end
  GameMenu.Refresh()
end
