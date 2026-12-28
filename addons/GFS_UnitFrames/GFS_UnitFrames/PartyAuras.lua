-- The buffs and debuffs of a party member, in a row: the debuffs, edged in red, then the player's own buffs,
-- then, after a thin gold line, everyone else's.
--
-- They are drawn by the game's aura containers, in combat too, without telling the addon which they are.
local _, ns = ...
local Try, Layout = ns.Try, ns.Layout

local PartyAuras = {}
ns.PartyAuras = PartyAuras

-- The game's filters. Not its candidate filter isFromPlayerOrPlayerPet: it means any player.
local MINE = { filter = "HELPFUL|PLAYER", size = Layout.BUFF, gap = Layout.BUFF_GAP, most = 5, timed = true }
local OTHERS = { filter = "HELPFUL|!PLAYER", size = Layout.OTHER, gap = 1, most = 8 }
local DEBUFFS = { key = "debuffs", filter = "HARMFUL", edge = true,
  size = Layout.BUFF, gap = Layout.BUFF_GAP, most = 3 }
local GOLD = { 1, 0.82, 0 }
local LINE = { before = 2, width = 1.5, after = 4 } -- between the player's buffs and the others'

-- One buff: its icon, the time left as a shade that turns, its charges. timed: also in figures.
local function setUp(button, kind)
  button:SetSize(kind.size, kind.size)
  local icon = button:CreateTexture(nil, "ARTWORK")
  icon:SetAllPoints(button)
  button:SetIcon(icon)
  if kind.edge then -- the game's own, for debuffs
    local edge = button:CreateTexture(nil, "OVERLAY")
    edge:SetTexture("Interface\\Buttons\\UI-Debuff-Overlays")
    edge:SetTexCoord(0.296875, 0.5703125, 0, 0.515625)
    edge:SetVertexColor(0.8, 0, 0)
    edge:SetPoint("TOPLEFT", button, "TOPLEFT", -1, 1)
    edge:SetSize(kind.size + 2, kind.size + 2)
  end
  Try(function()
    local cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
    cooldown:SetAllPoints(icon)
    cooldown:SetReverse(true)
    cooldown:SetHideCountdownNumbers(true)
    button:SetDurationCooldown(cooldown)
  end)
  Try(function()
    local count = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    count:SetPoint("TOPRIGHT", button, "TOPRIGHT", 3, 2)
    button:SetApplicationCount(count)
  end)
  if kind.timed then ns.Buttons.TimeLeft(button, button:GetFrameLevel() + 5) end
end

-- A container of buffs or debuffs in a line, on a frame. line: the width at which it goes to the next.
function PartyAuras.Container(frame, kinds, line)
  local container = CreateFrame("AuraContainer", nil, frame, "CustomAuraContainerTemplate")
  container:SetFrameLevel(frame:GetFrameLevel() + 8)
  for i, kind in ipairs(kinds) do
    container:AddAuraGroup(kind.key or "buffs", kind.filter, {
      maxFrameCount = kind.most,
      layout = { elementSpacing = kind.gap, lineSpacing = kind.gap, groupSpacing = kind.gap, layoutIndex = i,
        elementWidth = kind.size, elementHeight = kind.size },
      initializeFrame = function(button) setUp(button, kind) end,
    })
  end
  if line then Try(container.SetFlowLayoutMaximumLineSize, container, line) end
  return container
end

-- After the player's buffs, however many they are: anchored to their container, which the game sizes.
-- Where that is refused: after the room of all of them.
local function placeAfter(mine, container, x, y)
  if pcall(container.SetPoint, container, "TOPLEFT", mine, "TOPRIGHT", x, y) then return end
  container:ClearAllPoints()
  local room = (DEBUFFS.most + MINE.most) * (MINE.size + MINE.gap)
  container:SetPoint("TOPLEFT", mine, "TOPLEFT", room + x, y)
end

-- The gold line: a slot of the game's for any buff of someone else, which it shows only when there is one.
-- Not on the first button of the others' buffs: the game takes its buttons in an order of its own.
local function createLine(frame)
  local container = CreateFrame("AuraContainer", nil, frame, "CustomAuraContainerTemplate")
  container:SetFrameLevel(frame:GetFrameLevel() + 8)
  container:SetSize(LINE.width, MINE.size)
  container:AddAuraSlot("line", OTHERS.filter, {
    initializeFrame = function(slot)
      slot:SetSize(LINE.width, MINE.size)
      slot:SetPoint("TOPLEFT", container, "TOPLEFT")
      local line = slot:CreateTexture(nil, "ARTWORK")
      line:SetAllPoints(slot)
      line:SetColorTexture(unpack(GOLD))
    end,
  })
  return container
end

-- Returns { container = debuffs and own buffs, others = { container = },
-- line = { container = } }; nil on a client without aura
-- containers. Out of combat only.
function PartyAuras.Create(frame)
  local row = {}
  local ok, err = pcall(function()
    row.container = PartyAuras.Container(frame, { DEBUFFS, MINE })
    row.others = { container = PartyAuras.Container(frame, { OTHERS }) }
    row.line = { container = createLine(frame) }
    placeAfter(row.container, row.line.container, LINE.before, 0)
    placeAfter(row.container, row.others.container, LINE.before + LINE.width + LINE.after, -2)
  end)
  if ok then return row end
  PartyAuras.error = err
  for _, part in ipairs({ row, row.others or false, row.line or false }) do
    if part and part.container then part.container:Hide() end
  end
end

-- place: from Layout.lua. Out of combat only.
function PartyAuras.Place(row, frame, place)
  local buffs, scale = place.buffs, place.scale
  for _, part in ipairs({ row.others, row.line }) do part.container:SetShown(buffs.others == true) end
  row.container:SetScale(scale)
  row.container:SetPoint("TOPLEFT", frame, "TOPLEFT", buffs.x / scale, buffs.y / scale) -- in units of its scale
  for key, most in pairs({ buffs = buffs.most, debuffs = buffs.debuffs }) do
    Try(row.container.SetAuraGroupMaxFrameCount, row.container, key, most)
  end
end

-- Whose buffs the row shows. Allowed in combat.
function PartyAuras.SetUnit(row, unit)
  for _, part in ipairs({ row, row.others, row.line }) do ns.Buttons.SetUnit(part, unit) end
end

-- Leaves out of the row the buffs that the slots show: { [spellID] = true }.
function PartyAuras.Without(row, ids)
  for _, container in ipairs({ row.container, row.others.container }) do
    Try(container.SetAuraGroupCandidateFilters, container, "buffs", { excludeSpellIDs = ids })
  end
  local line = row.line.container
  Try(line.SetAuraSlotCandidateFilters, line, "line", { excludeSpellIDs = ids })
end
