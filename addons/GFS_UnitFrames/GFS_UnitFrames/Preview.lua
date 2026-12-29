-- A sample party, to see the party's frames while alone: the player's real frame, and four invented members
-- drawn by the same code as the real ones. Nothing on those four can be clicked.
--
-- The game shows and hides it by itself: never in a group nor in combat.
local _, ns = ...
local Try, Read, View, Party = ns.Try, ns.Read, ns.View, ns.Party

local Preview = {}
ns.Preview = Preview

local ICONS = "Interface\\Icons\\"
-- What the members have, so that every part of a frame can be seen. slots: what each buff slot shows.
local MEMBERS = {
  { name = "Thorgrim Ironvein", role = "Tank", life = 64, power = 35, kind = "RAGE", attacked = true,
    slots = { "there", "there", "there" }, buffs = { "Spell_Holy_DevotionAura", "Spell_Holy_PowerWordShield" },
    others = { "Ability_Warrior_BattleShout", "Spell_Holy_WordFortitude", "Spell_Nature_Regeneration" } },
  { name = "Elara Moonwhisper", role = "Damage", life = 100, power = 72, kind = "MANA", leader = true,
    slots = { "missing", "there", "missing" }, buffs = { "Spell_Holy_DevotionAura" },
    others = { "Spell_Holy_MagicalSentry", "Spell_Holy_WordFortitude" } },
  { name = "Maximilian Stormbreaker", role = "Damage", life = 28, power = 90, kind = "ENERGY",
    slots = { "unchosen", "missing", "there" }, buffs = { "Spell_Holy_DevotionAura" },
    others = { "Spell_Nature_Regeneration" } },
  { name = "Bryn Ashford", role = "Damage", life = 0, power = 0, kind = "MANA", offline = true,
    slots = { "missing", "missing", "missing" }, buffs = {}, others = {} },
}
-- One debuff of each type; the colours are only for a client that does not give its own.
local DEBUFFS = {
  Magic = { icon = "Spell_Shadow_ShadowWordPain", 0.2, 0.6, 1 },
  Curse = { icon = "Spell_Shadow_CurseOfTounges", 0.6, 0, 1 },
  Disease = { icon = "Ability_Creature_Disease_02", 0.6, 0.4, 0 },
  Poison = { icon = "Ability_Creature_Poison_02", 0, 0.6, 0 },
}
local WIDTH, HEIGHT = 120, 242 -- of the game's four frames
local SHOWN, HIDDEN = "[group][combat] hide; show", "hide"

local host, own
local members = {}
local editing = false -- in Edit Mode the game shows its party's frames, and ours with them

-- The debuff types the character can dispel, for the members in turn.
local function dispelled()
  local types = {}
  local known = ns.Dispel.Known() or {}
  for _, click in ipairs({ "left", "right" }) do
    for _, kind in ipairs(ns.CURES[known[click] or 0] or {}) do types[#types + 1] = kind end
  end
  return types
end

local function colour(kind)
  local r, g, b = Try(function() return AuraUtil.GetAuraBorderColor(kind):GetRGB() end)
  if r then return r, g, b end
  return unpack(DEBUFFS[kind])
end

-- Where the game's party is, at its size. Not anchored to it: without members it has no size, and what
-- hangs from a frame without size does not show.
local function placeHost()
  host:ClearAllPoints()
  host:SetScale(Read(PartyFrame.GetScale, PartyFrame) or 1)
  local point, to, toPoint, x, y = Try(PartyFrame.GetPoint, PartyFrame, 1)
  if not (point and pcall(host.SetPoint, host, point, to, toPoint, x, y)) then
    host:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 22, -200)
  end
end

local function files(names)
  local list = {}
  for i, name in ipairs(names) do list[i] = ICONS .. name end
  return list
end

local function drawMember(index, kind)
  local place, sample = Party.Where(index), MEMBERS[index]
  local overlay = members[index]
  if not overlay then
    overlay = ns.Frames.CreateMember(host, false, place, true)
    members[index] = overlay
    local parts = { overlay.view.frame, overlay.bars, overlay.dispel.button }
    for _, round in ipairs(overlay.buffs) do parts[#parts + 1] = round.button end
    for _, part in ipairs(parts) do part:EnableMouse(false) end
  end
  ns.Frames.PlaceMember(overlay, place, host)
  View.Sample(overlay.view, sample)
  local slots = ns.Buffs.Slots()
  for i, round in ipairs(overlay.buffs) do ns.Buffs.Sample(round, slots[i], sample.slots[i]) end

  if sample.offline then kind = nil end
  local r, g, b
  if kind then r, g, b = colour(kind) end
  ns.Dispel.Sample(overlay.dispel, kind ~= nil, r, g, b)
  for _, edge in ipairs(overlay.edges) do
    ns.Art.PlaceBox(edge, place.box, place.box.left, place.box.top)
    if kind then ns.Art.Colour(edge, r, g, b) end
  end
  ns.PartyAuras.Sample(overlay.auras, place, {
    buffs = files(sample.buffs), others = files(sample.others),
    debuffs = kind and files({ DEBUFFS[kind].icon }) or {},
  })
end

local function create()
  host = CreateFrame("Frame", nil, UIParent)
  host:SetFrameStrata("LOW") -- the game's party's
  host:SetSize(WIDTH, HEIGHT)
  Try(function()
    EventRegistry:RegisterCallback("EditMode.Enter", function()
      editing = true
      ns.Frames.Update()
    end, Preview)
    EventRegistry:RegisterCallback("EditMode.Exit", function()
      editing = false
      ns.Frames.Update()
    end, Preview)
  end)
end

function Preview.Enabled() return ns.db.preview == true end

-- Applies the option and the choices about the party's frames. Out of combat only.
function Preview.Update()
  local on = Preview.Enabled() and PartyFrame ~= nil
  if not on and not host then return end
  if not host then create() end
  RegisterStateDriver(host, "visibility", on and not editing and SHOWN or HIDDEN)
  if not on then
    if own then ns.Frames.overlays[own.view.frame] = nil end
    return
  end
  placeHost()
  own = own or ns.Frames.CreateMember(host, true, Party.Where(0))
  ns.Frames.overlays[own.view.frame] = own
  ns.Frames.PlaceMember(own, Party.Where(0), host)
  local types = dispelled()
  for index in ipairs(MEMBERS) do
    drawMember(index, #types > 0 and types[(index - 1) % #types + 1] or nil)
  end
end
