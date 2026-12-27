-- The blessing slot of a paladin, by each unit frame: the blessing chosen for that player, in red
-- when it is missing, applied by a click.
--
-- In combat an addon cannot know which buffs a unit has. So the slot is red underneath, all the
-- time, and the game's own aura container draws the blessing's icon over it while the unit has it.
local _, ns = ...
local L = ns.L
local Try = ns.Try

local Blessings = {}
ns.Blessings = Blessings

-- Forever's lasting blessings: every rank, lowest first, then the greater versions, which count
-- too. (Salvation, Light and Sanctuary are gone from Forever; the others last a few seconds.)
Blessings.LIST = {
  { key = "might", ids = { 19740, 19834, 19835, 19836, 19837, 19838, 25291 }, greater = { 25782, 25916 } },
  { key = "wisdom", ids = { 19742, 19850, 19852, 19853, 19854, 25290 }, greater = { 25894, 25918 } },
  { key = "kings", ids = { 20217 }, greater = { 25898 } },
}

-- The blessings the character knows; empty for anyone but a paladin.
function Blessings.Known()
  local known = {}
  for _, blessing in ipairs(Blessings.LIST) do
    for _, id in ipairs(blessing.ids) do
      if ns.Spells.Known(id) then
        known[#known + 1] = blessing
        break
      end
    end
  end
  return known
end

function Blessings.Name(blessing) return ns.Spells.Name(blessing.ids[1]) end

local function spellIDs(blessing)
  local set = {}
  for _, ids in ipairs({ blessing.ids, blessing.greater }) do
    for _, id in ipairs(ids) do set[id] = true end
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

-- The blessing for a unit: the one chosen for that player, else the last one chosen for someone of
-- the same class. nil for none.
function Blessings.For(unit)
  local name, class = identity(unit)
  local saved = ns.db.blessings
  local key = name and saved.players[name]
  if key == nil and class then key = saved.classes[class] end
  if not key then return nil end -- false: none was chosen on purpose
  for _, blessing in ipairs(Blessings.Known()) do
    if blessing.key == key then return blessing end
  end
end

-- key: a blessing's, or false for none.
function Blessings.Choose(unit, key)
  local name, class = identity(unit)
  if name then ns.db.blessings.players[name] = key end
  if class and key then ns.db.blessings.classes[class] = key end
  return ns.Frames.Update()
end

local function openMenu(slot)
  local unit = slot.unitFrame:GetAttribute("unit")
  if not unit then return end
  GameTooltip:Hide()
  MenuUtil.CreateContextMenu(slot.button, function(_, root)
    root:CreateTitle(L.BLESSING)
    local function add(text, key)
      root:CreateRadio(text, function()
        local current = Blessings.For(unit)
        return (current and current.key or false) == key
      end, function() ns.Menus.Done(Blessings.Choose(unit, key)) end)
    end
    add(L.NO_BLESSING, false)
    for _, blessing in ipairs(Blessings.Known()) do add(Blessings.Name(blessing), blessing.key) end
  end)
end

local function tooltip(slot)
  local blessing = slot.blessing
  GameTooltip:SetOwner(slot.button, "ANCHOR_RIGHT")
  GameTooltip:SetText(L.BLESSING)
  if blessing then
    GameTooltip:AddLine(L.LEFT_CLICK:format(Blessings.Name(blessing) or "?"), 1, 1, 1)
    GameTooltip:AddLine(L.RIGHT_CLICK:format(L.CHOOSE), 1, 1, 1)
    GameTooltip:AddLine(L.RED_MISSING, 1, 0.3, 0.3)
  else
    GameTooltip:AddLine(L.LEFT_CLICK:format(L.CHOOSE), 1, 1, 1)
  end
  GameTooltip:Show()
end

-- Adds the slot to a unit frame, its centre at x, y from the frame's top left corner.
function Blessings.Create(unitFrame, x, y, size)
  local level = unitFrame:GetFrameLevel()
  local slot = { unitFrame = unitFrame }
  local function place(frame, up)
    frame:SetSize(size, size)
    frame:SetPoint("CENTER", unitFrame, "TOPLEFT", x, y)
    frame:SetFrameLevel(level + up)
  end

  slot.back = CreateFrame("Frame", nil, unitFrame)
  place(slot.back, 20)
  local black = slot.back:CreateTexture(nil, "BACKGROUND")
  black:SetAllPoints(slot.back)
  black:SetColorTexture(0, 0, 0, 0.6)
  slot.missing = slot.back:CreateTexture(nil, "ARTWORK")
  slot.missing:SetAllPoints(slot.back)
  slot.missing:SetDesaturated(true)
  slot.missing:SetVertexColor(1, 0.15, 0.15)

  slot.container = Try(CreateFrame, "AuraContainer", nil, unitFrame, "CustomAuraContainerTemplate")
  if slot.container then place(slot.container, 21) end

  -- above the icon, so that it gets the clicks; it only draws the border
  slot.button = CreateFrame("Button", nil, unitFrame, "SecureActionButtonTemplate")
  place(slot.button, 25)
  slot.button:RegisterForClicks("AnyUp")
  slot.button:SetAttribute("useOnKeyDown", false)
  slot.button:SetAttribute("useparent-unit", true)
  local border = slot.button:CreateTexture(nil, "OVERLAY")
  border:SetTexture("Interface\\Buttons\\UI-Quickslot2")
  border:SetSize(size * 66 / 36, size * 66 / 36)
  border:SetPoint("CENTER")
  slot.button:SetScript("PostClick", function(_, mouse)
    if mouse == "RightButton" or not slot.blessing then openMenu(slot) end
  end)
  slot.button:SetScript("OnEnter", function() tooltip(slot) end)
  slot.button:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return slot
end

-- The game shows the unit's buff over the red when it is one of ids.
local function watch(slot, ids)
  local container = slot.container
  if not container then return end
  local filters = { includeSpellIDs = ids }
  if slot.watching then
    Try(container.SetAuraSlotCandidateFilters, container, "blessing", filters)
    return
  end
  local ok, err = pcall(container.AddAuraSlot, container, "blessing", "HELPFUL", {
    candidateFilters = filters,
    initializeFrame = function(frame)
      frame:SetSize(slot.button:GetWidth(), slot.button:GetWidth())
      frame:SetPoint("CENTER", container, "CENTER")
      local icon = frame:CreateTexture(nil, "ARTWORK")
      icon:SetAllPoints(frame)
      frame:SetIcon(icon)
    end,
  })
  slot.watching = ok
  if not ok then slot.error = err end
end

function Blessings.SetUnit(slot, unit)
  if slot.container then Try(slot.container.SetUnit, slot.container, unit) end
end

-- Shows and arms the blessing chosen for the frame's unit; no slot for a character without
-- blessings. Out of combat only.
function Blessings.Apply(slot)
  local shown = #Blessings.Known() > 0
  local unit = slot.unitFrame:GetAttribute("unit")
  local blessing = shown and unit and Blessings.For(unit) or nil
  slot.blessing = blessing
  slot.button:SetAttribute("*type1", blessing and "spell" or nil)
  slot.button:SetAttribute("*spell1", blessing and Blessings.Name(blessing) or nil) -- highest rank
  if blessing then
    slot.missing:SetTexture(Try(C_Spell.GetSpellTexture, blessing.ids[1]))
    watch(slot, spellIDs(blessing))
  end
  slot.missing:SetShown(blessing ~= nil)
  slot.back:SetShown(shown)
  slot.button:SetShown(shown)
  if slot.container then slot.container:SetShown(blessing ~= nil) end
end
