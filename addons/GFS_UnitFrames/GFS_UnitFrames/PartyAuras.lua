-- The buffs and debuffs of a party member: a line of the player's own buffs, and one of debuffs, edged in
-- red; where there is room for one line only, the debuffs then the buffs. While the mouse is over the bars,
-- everyone else's buffs come after, behind a thin gold line.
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
  size = Layout.BUFF, gap = Layout.BUFF_GAP, most = 5 }
local GOLD = { 1, 0.82, 0 }
local LINE = { before = 2, width = 1.5, after = 4 } -- between the player's buffs and the others'
local TIME_SIZE = 8 -- "36 m" no wider than a buff, so that two neighbours do not touch
local INTERVAL = 0.1 -- seconds between two looks at the mouse

-- Its icon, to fill, and the red edge of a debuff.
local function picture(button, kind)
  button:SetSize(kind.size, kind.size)
  local icon = button:CreateTexture(nil, "ARTWORK")
  icon:SetAllPoints(button)
  if kind.edge then -- the game's own
    local edge = button:CreateTexture(nil, "OVERLAY")
    edge:SetTexture("Interface\\Buttons\\UI-Debuff-Overlays")
    edge:SetTexCoord(0.296875, 0.5703125, 0, 0.515625)
    edge:SetVertexColor(0.8, 0, 0)
    edge:SetPoint("TOPLEFT", button, "TOPLEFT", -1, 1)
    edge:SetSize(kind.size + 2, kind.size + 2)
  end
  return icon
end

-- One buff: its icon, the time left as a shade that turns, its charges. timed: also in figures.
local function setUp(button, kind)
  local icon = picture(button, kind)
  button:SetIcon(icon)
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
  if kind.timed then ns.Buttons.TimeLeft(button, button:GetFrameLevel() + 5, TIME_SIZE) end
end

-- newLine: starts one, when there is something before.
local function flow(kind, index, newLine)
  return { elementSpacing = kind.gap, lineSpacing = kind.gap, groupSpacing = kind.gap, layoutIndex = index,
    elementWidth = kind.size, elementHeight = kind.size,
    forceNewLine = newLine or false, groupLineSpacing = newLine and Layout.LINES or kind.gap }
end

-- A container of buffs or debuffs in a line, on a frame. line: the width at which it goes to the next.
function PartyAuras.Container(frame, kinds, line)
  local container = CreateFrame("AuraContainer", nil, frame, "CustomAuraContainerTemplate")
  container:SetFrameLevel(frame:GetFrameLevel() + 8)
  for i, kind in ipairs(kinds) do
    container:AddAuraGroup(kind.key or "buffs", kind.filter, {
      maxFrameCount = kind.most,
      layout = flow(kind, i),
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

-- The gold line, before the others' buffs: in their container, a slot for any of them, which the game shows
-- only when there is one. Not on the first button of the buffs: the game takes its buttons in an order of its
-- own. Not in a container of its own: the game refuses to anchor one without buffs to the player's buffs.
local function addLine(container)
  container:AddAuraSlot("line", OTHERS.filter, {
    initializeFrame = function(slot)
      slot:SetSize(LINE.width, MINE.size)
      slot:SetPoint("TOPLEFT", container, "TOPLEFT", -LINE.after - LINE.width, 2)
      local line = slot:CreateTexture(nil, "ARTWORK")
      line:SetAllPoints(slot)
      line:SetColorTexture(unpack(GOLD))
    end,
  })
end

-- Shows the others' buffs while the mouse is over the bars, and then over the row, to read them.
--
-- Looked at regularly rather than from the button's OnEnter: a guard shown over it (Guard.lua) may take
-- the mouse, and that event would then not come.
local function watch(frame, row, bars)
  local zone = CreateFrame("Frame", nil, frame) -- where the row is; its own size is not for addons to know
  row.zone = zone
  zone:SetSize((DEBUFFS.most + MINE.most) * (MINE.size + MINE.gap) + 10
    + OTHERS.most * (OTHERS.size + OTHERS.gap), 2 * Layout.BUFF + Layout.LINES + 6)
  ns.Every(zone, INTERVAL, function()
    local over = row.hover
      and (Read(bars.IsMouseOver, bars) == true or row.over and Read(zone.IsMouseOver, zone) == true) or false
    if over == row.over then return end
    row.over = over
    row.others.container:SetShown(over)
  end)
end

-- bars: the button over the bars. Returns { container = debuffs and own buffs, others = { container = },
-- zone =, over = }; nil on a client without aura
-- containers. Out of combat only.
function PartyAuras.Create(frame, bars)
  local row = { over = false, hover = false }
  local ok, err = pcall(function()
    row.container = PartyAuras.Container(frame, { DEBUFFS, MINE })
    row.others = { container = PartyAuras.Container(frame, { OTHERS }) }
    placeAfter(row.container, row.others.container, LINE.before + LINE.width + LINE.after, -2)
    row.others.container:Hide()
  end)
  if ok then
    local lined, why = pcall(addLine, row.others.container) -- the buffs do without it
    if not lined then PartyAuras.error = why end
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
  row.zone:SetPoint("TOPLEFT", frame, "TOPLEFT", buffs.x, buffs.y + 3)
  row.container:SetScale(scale)
  row.container:SetPoint("TOPLEFT", frame, "TOPLEFT", buffs.x / scale, buffs.y / scale) -- in units of its scale
  for key, most in pairs({ buffs = buffs.most, debuffs = buffs.debuffs }) do
    Try(row.container.SetAuraGroupMaxFrameCount, row.container, key, most)
  end
  local two = buffs.twoLines == true
  Try(row.container.SetAuraGroupLayout, row.container, "buffs", flow(MINE, two and 1 or 2))
  Try(row.container.SetAuraGroupLayout, row.container, "debuffs", flow(DEBUFFS, two and 2 or 1, two))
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
  local others = row.others.container
  Try(others.SetAuraSlotCandidateFilters, others, "line", { excludeSpellIDs = ids })
end

-- For an invented member (Preview.lua), whose buffs no container of the game could show: plain frames, at
-- the same places.
function PartyAuras.CreateSample(frame, bars)
  local row = { over = false, hover = false, icons = {} }
  local function plain(parent)
    local container = CreateFrame("Frame", nil, parent)
    container:SetFrameLevel(frame:GetFrameLevel() + 8)
    container:SetSize(1, 1)
    return container
  end
  row.container = plain(frame)
  row.others = { container = plain(row.container) }
  local line = row.others.container:CreateTexture(nil, "ARTWORK")
  line:SetSize(LINE.width, MINE.size)
  line:SetPoint("TOPLEFT", row.others.container, "TOPLEFT", -LINE.after - LINE.width, 2)
  line:SetColorTexture(unpack(GOLD))
  row.others.container:Hide()
  watch(frame, row, bars)
  return row
end

-- Draws icons in a line, from x, y. Returns where the next one would be.
local function drawLine(row, key, parent, kind, textures, most, x, y)
  row.icons[key] = row.icons[key] or {}
  local icons = row.icons[key]
  for i = 1, math.max(#textures, #icons) do
    local shown = i <= #textures and i <= most
    if shown and not icons[i] then
      local button = CreateFrame("Frame", nil, parent)
      icons[i] = { button = button, icon = picture(button, kind) }
    end
    if icons[i] then icons[i].button:SetShown(shown) end
    if shown then
      icons[i].icon:SetTexture(textures[i])
      icons[i].button:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
      x = x + kind.size + kind.gap
    end
  end
  return x
end

-- sample: { buffs, debuffs, others }, lists of textures. After Place.
function PartyAuras.Sample(row, place, sample)
  local buffs, two = place.buffs, place.buffs.twoLines == true
  local x = drawLine(row, "debuffs", row.container, DEBUFFS, sample.debuffs, buffs.debuffs,
    0, two and -MINE.size - Layout.LINES or 0)
  local last = drawLine(row, "buffs", row.container, MINE, sample.buffs, buffs.most, two and 0 or x, 0)
  local others = row.others.container
  others:SetPoint("TOPLEFT", row.container, "TOPLEFT",
    math.max(x, last) - MINE.gap + LINE.before + LINE.width + LINE.after, -2)
  drawLine(row, "others", others, OTHERS, sample.others, OTHERS.most, 0, 0)
end
