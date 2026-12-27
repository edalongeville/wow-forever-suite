-- The focus frame, while the focus is an ally: the clicks on the name and the bars, and one round
-- button for the buff the class keeps on a single ally (the paladin's Oath of Light), in place of the
-- buff slots. That buff is in Classes.lua.
local _, ns = ...
local L = ns.L
local Buttons, Spells = ns.Buttons, ns.Spells

local Focus = {}
ns.Focus = Focus

local AT = { 174, -79.5, 28 } -- at the bottom of the portrait's ring, left of the level

-- The buttons hang from this frame rather than from the game's. It shows only for an ally: the
-- game's state driver does it, as an addon may not in combat. It has the unit, like a unit frame.
function Focus.CreateHolder(focusFrame)
  local holder = CreateFrame("Frame", nil, focusFrame, "SecureFrameTemplate")
  holder:SetAllPoints(focusFrame)
  holder:SetFrameLevel(focusFrame:GetFrameLevel())
  holder:SetAttribute("unit", "focus")
  RegisterStateDriver(holder, "visibility", "[@focus,help] show; hide")
  return holder
end

-- The name's box and the health and mana bars of the game's frame, nil where they are missing.
function Focus.Bars(focusFrame)
  local content = focusFrame.TargetFrameContent
  local main = content and content.TargetFrameContentMain
  if main then return main.HealthBarsContainer, main.ManaBar end
end

local function tooltip(round)
  if not round.spell then return end
  GameTooltip:SetOwner(round.button, "ANCHOR_RIGHT")
  GameTooltip:SetText(round.spell)
  GameTooltip:AddLine(L.LEFT_CLICK:format(round.spell), 1, 1, 1)
  GameTooltip:Show()
end

function Focus.Create(holder)
  local round = Buttons.Round(holder, AT)
  round.button:SetScript("OnEnter", function() tooltip(round) end)
  round.button:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return round
end

-- No button for a character that does not know the buff. Out of combat only.
function Focus.Apply(round)
  local buff = Spells.Class().focus
  local id = buff and Spells.FirstKnown(buff.ids)
  round.spell = Spells.Name(id)
  Buttons.SetShown(round, id ~= nil, true)
  Buttons.Cast(round.button, 1, round.spell, false, true)
  if not id then return end
  local texture = Spells.Texture(id)
  round.idle:SetTexture(texture)
  Buttons.Blink(round, texture)
  local ids = {}
  for _, known in ipairs(buff.ids) do ids[known] = true end
  -- PLAYER: the player's own, another paladin's does not help their heals
  Buttons.Light(round, "focus", "HELPFUL|PLAYER", { includeSpellIDs = ids }, texture, 1)
end
