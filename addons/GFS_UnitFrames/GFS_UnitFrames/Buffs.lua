-- The buff slots under the bars: the buff chosen for that player, blinking in red when it is
-- missing, applied by a click. The slots of each class are in Classes.lua.
local _, ns = ...
local L = ns.L
local Buttons, Blink, Spells = ns.Buttons, ns.Blink, ns.Spells

local Buffs = {}
ns.Buffs = Buffs

-- The buffs of a slot that the character knows.
function Buffs.Known(slot)
  local known = {}
  for _, buff in ipairs(slot.buffs) do
    if Spells.FirstKnown(buff.ids) then known[#known + 1] = buff end
  end
  return known
end

-- The class's slots for a frame. own: a frame of the player, which may have more than the others'.
local function classSlots(own)
  local slots = {}
  for _, slot in ipairs(Spells.Class().buffs or {}) do
    if own or not slot.own then slots[#slots + 1] = slot end
  end
  return slots
end

-- How many places a frame needs, once the character knows everything.
function Buffs.Places(own) return #classSlots(own) end

-- Those with at least one known buff: they fill the places in order.
function Buffs.Slots(own)
  local slots = {}
  for _, slot in ipairs(classSlots(own)) do
    if #Buffs.Known(slot) > 0 then slots[#slots + 1] = slot end
  end
  return slots
end

function Buffs.Name(buff) return Spells.Name(buff.ids[1]) end

-- Every aura that counts as the buff being there: any rank, any caster, group version included.
local function auraIDs(buff)
  local set = {}
  for _, ids in ipairs({ buff.ids, buff.group or {} }) do
    for _, id in ipairs(ids) do set[id] = true end
  end
  return set
end

-- The auras that fill a slot whose chosen buff is this one.
local function watched(slot, buff)
  if not slot.anyOf then return auraIDs(buff) end
  local set = {}
  for _, any in ipairs(slot.buffs) do
    for id in pairs(auraIDs(any)) do set[id] = true end
  end
  return set
end

-- Who a unit is: name and class; nil when the game hides them.
local function identity(unit)
  local name, realm = ns.Read(UnitName, unit)
  local _, class = ns.Read(UnitClass, unit)
  if name and realm and realm ~= "" then name = name .. "-" .. realm end
  return name, class
end

-- What was chosen in a slot: players by name (false: none, on purpose), classes for the last choice
-- made for someone of that class.
local function saved(slot)
  local all = ns.db.buffs
  all[slot.key] = all[slot.key] or { players = {}, classes = {} }
  return all[slot.key]
end

-- The buff a unit should have: the one chosen for that player, else the last one chosen for someone
-- of the same class, else the one the slot wants for everyone. nil for none; the second result then
-- tells whether that was decided (none chosen where the slot allows it, or a mana buff on a class
-- without mana): the slot then does not blink.
function Buffs.For(slot, unit)
  local name, class = identity(unit)
  local choices = saved(slot)
  local key = name and choices.players[name]
  if key == nil and class then key = choices.classes[class] end
  if key == nil then
    if slot.manaOnly and ns.NO_MANA[class or ""] then key = false else key = slot.wanted end
  end
  local known = Buffs.Known(slot)
  for _, buff in ipairs(known) do
    if buff.key == key then return buff end
  end
  if slot.anyOf and key ~= false then return known[1] end
  return nil, key == false and not slot.needed
end

-- key: a buff's, or false for none.
function Buffs.Choose(slot, unit, key)
  local name, class = identity(unit)
  local choices = saved(slot)
  if name then choices.players[name] = key end
  if class and key then choices.classes[class] = key end
  return ns.Frames.Update()
end

local function title(slot) return L[slot.title or "BUFF"] end

local function openMenu(round)
  local slot, unit = round.slot, ns.UnitOf(round.unitFrame)
  if not slot or not unit then return end
  GameTooltip:Hide()
  MenuUtil.CreateContextMenu(round.button, function(_, root)
    root:CreateTitle(title(slot))
    local function add(text, key)
      root:CreateRadio(text, function()
        local current, decided = Buffs.For(slot, unit)
        if key then return current ~= nil and current.key == key end
        return decided == true -- not ticked while nothing was chosen
      end, function()
        if not Buffs.Choose(slot, unit, key) then ns.Print(L.AFTER_COMBAT) end
      end)
    end
    add(L.NO_BUFF, false)
    for _, buff in ipairs(Buffs.Known(slot)) do add(Buffs.Name(buff), buff.key) end
  end)
end

local function writeTooltip(round, tooltip)
  if not round.slot then return false end
  tooltip:SetText(title(round.slot))
  if round.buff then
    tooltip:AddLine(L.LEFT_CLICK:format(Buffs.Name(round.buff) or "?"), 1, 1, 1)
    tooltip:AddLine(L.RIGHT_CLICK:format(L.CHOOSE), 1, 1, 1)
  else
    tooltip:AddLine(L.LEFT_CLICK:format(L.CHOOSE), 1, 1, 1)
  end
end

function Buffs.Create(unitFrame, at)
  local round = Buttons.Round(unitFrame, at)
  round.button:SetScript("PostClick", function(_, mouse)
    if mouse == "RightButton" or not round.buff then openMenu(round) end
  end)
  Buttons.SetTooltip(round.button, function(tooltip) return writeTooltip(round, tooltip) end)
  return round
end

-- Gives a place one of the class's slots, nil for none, and arms the buff its unit should have. The
-- blinking icon is always there; the game draws the buff's own over it. Out of combat only.
function Buffs.Apply(round, slot)
  local unit = ns.UnitOf(round.unitFrame)
  local buff, decided
  if slot and unit then buff, decided = Buffs.For(slot, unit) end
  round.slot, round.buff = slot, buff
  Buttons.SetShown(round, slot ~= nil, buff ~= nil)
  Buttons.Cast(round.button, 1, buff and Buffs.Name(buff), { onSelf = buff and buff.onSelf })
  round.idle:SetShown(buff ~= nil)
  if not buff then
    Blink.Set(round, not decided and "?" or nil)
  else
    local texture = Spells.Texture(buff.ids[1])
    round.idle:SetTexture(texture)
    Blink.Set(round, texture)
    Buttons.Light(round, "buff", {
      -- PLAYER: another hunter's Aspect of the Pack is not the player's own aspect
      filter = slot.anyOf and "HELPFUL|PLAYER" or "HELPFUL",
      candidates = { includeSpellIDs = watched(slot, buff) }, level = 1, timed = true,
    })
  end
end

-- The auras that these places show: { [spellID] = true }.
function Buffs.Shown(rounds)
  local set = {}
  for _, round in ipairs(rounds) do
    if round.buff then
      for id in pairs(watched(round.slot, round.buff)) do set[id] = true end
    end
  end
  return set
end
