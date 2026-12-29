-- The focus, while it is an ally: its bars take the same clicks as the party's, and one round button is for the
-- buff the class keeps on a single ally (the paladin's Oath of Light, in Classes.lua). For an enemy the game's
-- focus frame stays as it is. Without an ally as focus, that round button is on the party's tank (Party.lua).
--
-- It has two faces, by the kind of frames chosen: the game's frame with buttons over it, or a frame of the
-- addon with all its buffs under it and its own target on its right. The game shows and hides them, in
-- combat too.
local _, ns = ...
local L = ns.L
local Try, Layout = ns.Try, ns.Layout
local Buttons, Spells, View, Member = ns.Buttons, ns.Spells, ns.View, ns.Member

local Focus = {}
ns.Focus = Focus

local SHOWN, HIDDEN = "[@focus,help] show; hide", "hide"
local INSTEAD = "[@focus,help] hide; show" -- never both
local KINDS = {
  { key = "debuffs", filter = "HARMFUL", size = 20, gap = 3, most = 8, edge = true },
  { key = "buffs", filter = "HELPFUL", size = 20, gap = 3, most = 16 },
}

-- The button for that buff, where the class has one.
local function createOath(frame, at)
  if not Spells.Class().focus then return nil end
  local round = Buttons.Round(frame, at)
  Buttons.SetTooltip(round.button, function(tooltip)
    if not round.spell then return false end
    tooltip:SetText(round.spell)
    tooltip:AddLine(L.LEFT_CLICK:format(round.spell), 1, 1, 1)
  end)
  return round
end

-- The same button for a party's frame, in the place of a slot. It hangs from a frame of its own, which the game
-- hides while the focus is an ally, in combat too. sample: for an invented member, always there.
function Focus.CreateInstead(frame, at, sample)
  if not Spells.Class().focus then return nil end
  local holder = CreateFrame("Frame", nil, frame, not sample and "SecureFrameTemplate" or nil)
  holder:SetAllPoints(frame)
  holder:SetFrameLevel(frame:GetFrameLevel())
  holder:SetAttribute("useparent-unit", true)
  holder.gameFrame = frame.gameFrame
  if not sample then RegisterStateDriver(holder, "visibility", INSTEAD) end
  return createOath(holder, at)
end

-- That buff's ID, nil when the character does not know it.
function Focus.Known()
  local buff = Spells.Class().focus
  return buff and Spells.FirstKnown(buff.ids)
end

-- The name's box and the health and mana bars of the game's frame, nil where they are missing.
function Focus.Bars(focusFrame)
  local content = focusFrame.TargetFrameContent
  local main = content and content.TargetFrameContentMain
  if main then return main.HealthBarsContainer, main.ManaBar end
end

local faces = {}

-- The buttons hang from a frame that has the unit and shows for an ally only, which the game's cannot do.
function faces.game(focusFrame)
  local health, mana = Focus.Bars(focusFrame)
  if not health or not mana then return nil end
  local holder = CreateFrame("Frame", nil, focusFrame, "SecureFrameTemplate")
  holder:SetAllPoints(focusFrame)
  holder:SetFrameLevel(focusFrame:GetFrameLevel())
  holder:SetAttribute("unit", "focus")
  holder.gameFrame = focusFrame
  local bars = Member.Bars(holder)
  Member.PlaceBars(bars, health, mana, Layout.GAME_FOCUS.nameClick)
  return { frame = holder, bars = bars, buffs = {}, focus = createOath(holder, Layout.GAME_FOCUS.oath) }
end

-- While it is there, the game's is transparent: an addon may do that in combat.
function faces.own(focusFrame)
  local AT = Layout.FOCUS
  local view = View.Create(focusFrame, { gameFrame = focusFrame, unit = "focus" })
  local frame = view.frame
  frame:SetPoint("TOPLEFT", focusFrame, "TOPLEFT", 0, 0)
  View.Place(view, AT)
  frame:HookScript("OnShow", function() focusFrame:SetAlpha(0) end)
  frame:HookScript("OnHide", function() focusFrame:SetAlpha(1) end)
  frame:Hide() -- so that it is told when the game shows it for the first time

  local target = View.Create(frame, { gameFrame = focusFrame.totFrame or focusFrame, unit = "focustarget",
    noPower = true, hostile = true, polled = true })
  target.frame:SetPoint("TOPLEFT", frame, "TOPLEFT", AT.target.x, AT.target.y)
  View.Place(target, AT.target)
  RegisterStateDriver(target.frame, "visibility", "[@focustarget,exists] show; hide")
  view.target = target

  local auras = Try(ns.Auras.Row, frame, KINDS, AT.buffs.line)
  if auras then auras.container:SetPoint("TOPLEFT", frame, "TOPLEFT", AT.buffs.x, AT.buffs.y) end
  view.auras = auras

  local bars = Member.Bars(frame)
  Member.PlaceBars(bars, view.life, view.power, 0)
  return {
    frame = frame, view = view, bars = bars, buffs = {}, focus = createOath(frame, AT.oath),
    setUnit = function() -- a new focus is the same unit for the game
      View.SetUnit(view, "focus")
      View.SetUnit(target, "focustarget")
      if auras then Buttons.SetUnit(auras, "focus") end
    end,
  }
end

local made = {} -- each face's overlay, false where the client lacks it

-- Shows the face of the kind of frames chosen. Out of combat only.
function Focus.Attach()
  if not FocusFrame then return end
  local chosen = Layout.Kind(ns.Party.Choice()).gameFocus and "game" or "own"
  if made[chosen] == nil then made[chosen] = faces[chosen](FocusFrame) or false end
  for name, overlay in pairs(made) do
    if overlay then
      RegisterStateDriver(overlay.frame, "visibility", name == chosen and SHOWN or HIDDEN)
      ns.Frames.Set(overlay.frame, name == chosen and overlay or nil)
    end
  end
  ns.Frames.focus = made[chosen] or nil
end

-- No button for a character that does not know the buff, nor on a member who is not the tank (round.unwanted).
-- That one is armed all the same: only showing it is left when the roles change. Out of combat only.
function Focus.Apply(round)
  local id = Focus.Known()
  round.spell = Spells.Name(id)
  Buttons.SetShown(round, id ~= nil and not round.unwanted, true)
  Buttons.Cast(round.button, 1, round.spell)
  if not id then return end
  local texture = Spells.Texture(id)
  round.idle:SetTexture(texture)
  ns.Blink.Set(round, texture)
  local ids = {}
  for _, known in ipairs(Spells.Class().focus.ids) do ids[known] = true end
  -- PLAYER: the player's own, another paladin's does not help their heals
  Buttons.Light(round, "focus", {
    filter = "HELPFUL|PLAYER", candidates = { includeSpellIDs = ids }, texture = texture, level = 1,
  })
end

-- The auras that this button shows: { [spellID] = true }.
function Focus.Shown(round)
  local set = {}
  if not round or not round.spell or round.unwanted then return set end
  for _, id in ipairs(Spells.Class().focus.ids) do set[id] = true end
  return set
end
