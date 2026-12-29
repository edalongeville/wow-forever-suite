-- A sample party, to see the party's frames while alone: four invented members on the same frames as the real
-- ones (Sample.lua fills them), and the player's real frame where the kind of frames has one. Nothing on
-- those four can be clicked.
--
-- The game shows and hides it by itself: never in a group nor in combat.
local _, ns = ...
local Try, Read, View, Party, Member = ns.Try, ns.Read, ns.View, ns.Party, ns.Member

local Preview = {}
ns.Preview = Preview

local ICONS = "Interface\\Icons\\"
-- What the members have, so that every part of a frame can be seen. See Sample.Fill.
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

-- An invented member: nothing on it takes the mouse.
function Preview.NoMouse(overlay)
  local parts = { overlay.frame, overlay.bars, overlay.dispel.button }
  for _, round in ipairs(overlay.buffs) do parts[#parts + 1] = round.button end
  if overlay.focus then parts[#parts + 1] = overlay.focus.button end
  for _, part in ipairs(parts) do part:EnableMouse(false) end
end

-- What Sample.Fill shows on the member of that index, 1 to 4, with a debuff that the character can dispel.
function Preview.Who(index)
  local who = setmetatable({}, { __index = MEMBERS[index] })
  local types = dispelled()
  local kind = not who.offline and types[(index - 1) % math.max(1, #types) + 1] or nil
  who.buffs, who.others = files(who.buffs), files(who.others)
  who.debuffs = kind and files({ DEBUFFS[kind].icon }) or {}
  who.colour = kind and { colour(kind) } or nil
  return who
end

local function drawMember(index)
  local tank = MEMBERS[index].role == "Tank"
  local overlay = members[index]
  if not overlay then
    overlay = Member.Create(View.Create(host, {}), Party.Where(index), ns.Sample.CreateAuras)
    if tank then overlay.focus = ns.Focus.CreateInstead(overlay.frame, Party.Where(index, true).kept, true) end
    Preview.NoMouse(overlay)
    members[index] = overlay
  end
  Member.Place(overlay, Party.Where(index, tank and ns.Focus.Known() ~= nil), host)
  ns.Sample.Fill(overlay, Preview.Who(index))
end

-- The player's, where the kind of frames has one.
local function drawOwn(on)
  local wanted = on and Party.HasOwn()
  if wanted and not own then own = Party.CreateOwn(host) end
  if not own then return end
  own.frame:SetShown(wanted)
  ns.Frames.Set(own.frame, wanted and own or nil)
  if wanted then Member.Place(own, Party.Where(0), host) end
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
  if on then placeHost() end
  drawOwn(on)
  if not on then return end
  for index in ipairs(MEMBERS) do drawMember(index) end
end
