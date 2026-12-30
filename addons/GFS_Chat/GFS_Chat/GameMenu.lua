-- The game's row of menu buttons (character, professions, talents, quests...), shown when it is asked
-- for: the "?" of the bar beside the chat brings it, at its own place, and the next click puts it away.
--
-- It is made see-through and deaf to the mouse, never hidden: Hide and Show would run the game's own
-- code for those buttons from the addon, with its taint. Everything the game anchors to it stays put.
local _, ns = ...
local Try = ns.Try

local GameMenu = {}
ns.GameMenu = GameMenu

local open, editing = false, false
local clicks -- hears the mouse while the menu is open
local seen   -- what was last asked of the game's row: nil until it is first put away

-- Its usual place. The game moves it into its own frames for a while (vehicles, full screen windows).
local function AtHome()
  local parent = MicroMenu:GetParent()
  return parent == MicroMenuContainer or parent == UIParent
end

local function Apply()
  local show = open or editing or not GameMenu.On() or not AtHome()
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

function GameMenu.Refresh()
  if MicroMenu then Try(Apply) end
end

function GameMenu.Close()
  open = false
  clicks:UnregisterEvent("GLOBAL_MOUSE_UP")
  GameMenu.Refresh()
end

function GameMenu.Toggle()
  if open then return GameMenu.Close() end
  open = true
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
  for event, on in pairs({ ["EditMode.Enter"] = true, ["EditMode.Exit"] = false }) do
    Try(function()
      EventRegistry:RegisterCallback(event, function()
        editing = on
        GameMenu.Refresh()
      end, GameMenu)
    end)
  end
  GameMenu.Refresh()
end
