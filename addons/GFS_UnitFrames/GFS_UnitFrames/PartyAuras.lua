-- The buffs and debuffs of a party member: the debuffs, edged in red, then the player's own buffs; and
-- everyone else's after them, while the mouse is over the name or the bars.
--
-- They are drawn by the game's aura containers, in combat too, without telling the addon which they are.
local _, ns = ...
local Try, Read, Layout = ns.Try, ns.Read, ns.Layout

local PartyAuras = {}
ns.PartyAuras = PartyAuras

-- The game's filters. Not its candidate filter isFromPlayerOrPlayerPet: it means any player.
local MINE = { filter = "HELPFUL|PLAYER", size = Layout.BUFF, gap = Layout.BUFF_GAP, most = 5, timed = true }
local OTHERS = { filter = "HELPFUL|!PLAYER", size = Layout.OTHER, gap = 1, most = 8 }
local DEBUFFS = { key = "debuffs", filter = "HARMFUL", edge = true,
  size = Layout.BUFF, gap = Layout.BUFF_GAP, most = 3 }
local GOLD = { 1, 0.82, 0 }
local LINE = { before = 2, width = 1.5, after = 4 } -- between the player's buffs and the others'
local INTERVAL = 0.1 -- seconds between two looks at the mouse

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
-- Only frames of that template may be. Where it is refused: after the room of all of them.
local function placeOthers(frame, mine, others)
  local line = Try(CreateFrame, "Frame", nil, frame, "DisableUntrustedLayoutScriptsTemplate")
  local after = LINE.before + LINE.width + LINE.after
  if line and pcall(line.SetPoint, line, "TOPLEFT", mine, "TOPRIGHT", LINE.before, 0)
    and pcall(others.SetPoint, others, "TOPLEFT", mine, "TOPRIGHT", after, -2) then
    line:SetSize(LINE.width, MINE.size)
    line:SetFrameLevel(frame:GetFrameLevel() + 8)
    local texture = line:CreateTexture(nil, "ARTWORK")
    texture:SetAllPoints(line)
    texture:SetColorTexture(unpack(GOLD))
    line:Hide()
    return line
  end
  if line then line:Hide() end
  others:ClearAllPoints()
  local room = (DEBUFFS.most + MINE.most) * (MINE.size + MINE.gap)
  others:SetPoint("TOPLEFT", mine, "TOPLEFT", room + after, -2)
end

-- Shows the others' buffs while the mouse is over the bars, and then over the row, to read them.
--
-- Looked at regularly rather than from the button's OnEnter: a guard shown over it (Guard.lua) may take
-- the mouse, and that event would then not come.
local function watch(frame, row, bars)
  local zone = CreateFrame("Frame", nil, frame) -- where the row is; its own size is not for addons to know
  row.zone = zone
  zone:SetSize((DEBUFFS.most + MINE.most) * (MINE.size + MINE.gap) + 10
    + OTHERS.most * (OTHERS.size + OTHERS.gap), Layout.SLOT + 4)
  ns.Every(zone, INTERVAL, function()
    local over = row.hover
      and (Read(bars.IsMouseOver, bars) == true or row.over and Read(zone.IsMouseOver, zone) == true) or false
    if over == row.over then return end
    row.over = over
    row.others.container:SetShown(over)
    if row.line then row.line:SetShown(over) end
  end)
end

-- bars: the button over the bars. Returns { container = debuffs and own buffs, others = { container = },
-- line =, zone =, over = }; nil on a client without aura containers. Out of
-- combat only.
function PartyAuras.Create(frame, bars)
  local row = { over = false, hover = false }
  local ok, err = pcall(function()
    row.container = PartyAuras.Container(frame, { DEBUFFS, MINE })
    row.others = { container = PartyAuras.Container(frame, { OTHERS }) }
    row.line = placeOthers(frame, row.container, row.others.container)
    row.others.container:Hide()
  end)
  if ok then
    watch(frame, row, bars)
    return row
  end
  PartyAuras.error = err
  for _, part in ipairs({ row, row.others or false }) do
    if part and part.container then part.container:Hide() end
  end
end

-- place: from Layout.lua. Out of combat only.
function PartyAuras.Place(row, frame, place)
  local buffs, scale = place.buffs, place.scale
  row.hover = buffs.others == true
  row.container:SetScale(scale)
  row.container:SetPoint("TOPLEFT", frame, "TOPLEFT", buffs.x / scale, buffs.y / scale) -- in units of its scale
  row.zone:SetPoint("TOPLEFT", frame, "TOPLEFT", buffs.x, buffs.y + 3)
  for key, most in pairs({ buffs = buffs.most, debuffs = buffs.debuffs }) do
    Try(row.container.SetAuraGroupMaxFrameCount, row.container, key, most)
  end
end

-- Whose buffs the row shows. Allowed in combat.
function PartyAuras.SetUnit(row, unit)
  for _, part in ipairs({ row, row.others }) do ns.Buttons.SetUnit(part, unit) end
end

-- Leaves out of the row the buffs that the slots show: { [spellID] = true }.
function PartyAuras.Without(row, ids)
  for _, container in ipairs({ row.container, row.others.container }) do
    Try(container.SetAuraGroupCandidateFilters, container, "buffs", { excludeSpellIDs = ids })
  end
end
