-- The focus, while it is an ally: a frame like the party's, without portrait, with the same clicks, all
-- its buffs under it, its own target on its right, and one round button for the buff the class keeps on a
-- single ally (the paladin's Oath of Light). That buff is in Classes.lua.
--
-- For an enemy the game's focus frame stays as it is.
local _, ns = ...
local L = ns.L
local Buttons, Spells, View = ns.Buttons, ns.Spells, ns.View
local AT = ns.Layout.FOCUS

local Focus = {}
ns.Focus = Focus

local BUFF = { size = 20, gap = 3 }
local KINDS = {
  { key = "debuffs", filter = "HARMFUL", size = BUFF.size, gap = BUFF.gap, most = 8, edge = true },
  { key = "buffs", filter = "HELPFUL", size = BUFF.size, gap = BUFF.gap, most = 16 },
}

-- The game shows and hides both frames by itself, in combat too. While ours is there, the game's is
-- transparent: an addon may do that in combat.
function Focus.Create(focusFrame)
  local view = View.Create(focusFrame, { gameFrame = focusFrame, unit = "focus", box = AT.box, level = 10 })
  local frame = view.frame
  frame:SetPoint("TOPLEFT", focusFrame, "TOPLEFT", 0, 0)
  View.Place(view, AT)
  frame:HookScript("OnShow", function() focusFrame:SetAlpha(0) end)
  frame:HookScript("OnHide", function() focusFrame:SetAlpha(1) end)
  frame:Hide() -- so that it is told when the game shows it for the first time
  RegisterStateDriver(frame, "visibility", "[@focus,help] show; hide")

  local target = View.Create(frame, { gameFrame = focusFrame.totFrame or focusFrame, unit = "focustarget",
    box = AT.target.box, hostile = true, polled = true })
  target.frame:SetPoint("TOPLEFT", frame, "TOPLEFT", AT.target.x, AT.target.y)
  View.Place(target, AT.target)
  RegisterStateDriver(target.frame, "visibility", "[@focustarget,exists] show; hide")
  view.target = target

  local ok, container = pcall(ns.PartyAuras.Container, frame, KINDS, AT.buffs.line)
  if ok then
    container:SetPoint("TOPLEFT", frame, "TOPLEFT", AT.buffs.x, AT.buffs.y)
    view.auras = { container = container }
  end
  return view
end

-- After the focus changed. Allowed in combat.
function Focus.Update(view)
  View.SetUnit(view, "focus")
  View.SetUnit(view.target, "focustarget")
  if view.auras then Buttons.SetUnit(view.auras, "focus") end
end

function Focus.CreateOath(frame)
  local round = Buttons.Round(frame, AT.oath)
  Buttons.SetTooltip(round.button, function(tooltip)
    if not round.spell then return false end
    tooltip:SetText(round.spell)
    tooltip:AddLine(L.LEFT_CLICK:format(round.spell), 1, 1, 1)
  end)
  return round
end

-- No button for a character that does not know the buff. Out of combat only.
function Focus.Apply(round)
  local buff = Spells.Class().focus
  local id = buff and Spells.FirstKnown(buff.ids)
  round.spell = Spells.Name(id)
  Buttons.SetShown(round, id ~= nil, true)
  Buttons.Cast(round.button, 1, round.spell, { stopFar = true })
  if not id then return end
  local texture = Spells.Texture(id)
  round.idle:SetTexture(texture)
  ns.Blink.Set(round, texture)
  local ids = {}
  for _, known in ipairs(buff.ids) do ids[known] = true end
  -- PLAYER: the player's own, another paladin's does not help their heals
  Buttons.Light(round, "focus", {
    filter = "HELPFUL|PLAYER", candidates = { includeSpellIDs = ids }, texture = texture, level = 1,
  })
end
