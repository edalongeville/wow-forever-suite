-- The buffs of the party's members, in a row under their frame, instead of the box that the game opens
-- when the mouse is over it: the player's own always, larger; the others' after them, while the
-- mouse is over the name or the bars. The game's own debuffs were there: they go to the right.
--
-- The row is two of the game's aura containers, one after the other with a line between: they draw the
-- buffs by themselves, in combat too, without telling the addon which they are.
local _, ns = ...
local Try, Read = ns.Try, ns.Read
local ROW = ns.PartyLayout.row

local PartyAuras = {}
ns.PartyAuras = PartyAuras

local GAP = 1
-- The game's filters. Not its candidate filter isFromPlayerOrPlayerPet: it means any player.
local MINE = { filter = "HELPFUL|PLAYER", size = ROW.buff, most = 5, timed = true }
local OTHERS = { filter = "HELPFUL|!PLAYER", size = 14, most = 8 }
local GOLD = { 1, 0.82, 0 }
local LINE = { before = 4, width = 1.5, after = 4 } -- between the two
local INTERVAL = 0.1 -- seconds between two looks at the mouse

-- party frame -> { container = the player's buffs, others = { container = }, line =, zone =, over = } or false
local rows = {}
PartyAuras.rows = rows

-- How much lower the row is: the members' pets are there when the game shows them.
local function drop() return Read(C_CVar.GetCVar, "showPartyPets") == "1" and ROW.petShown or 0 end

-- One buff: its icon, the time left as a shade that turns, its charges. timed: also in figures.
local function setUp(button, kind)
  button:SetSize(kind.size, kind.size)
  local icon = button:CreateTexture(nil, "ARTWORK")
  icon:SetAllPoints(button)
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
  if kind.timed then ns.Buttons.TimeLeft(button, button:GetFrameLevel() + 5) end
end

local function createContainer(frame, kind)
  local container = CreateFrame("AuraContainer", nil, frame, "CustomAuraContainerTemplate")
  container:SetFrameLevel(frame:GetFrameLevel() + 5)
  container:AddAuraGroup("buffs", kind.filter, {
    maxFrameCount = kind.most,
    layout = { elementSpacing = GAP, elementWidth = kind.size, elementHeight = kind.size },
    initializeFrame = function(button) setUp(button, kind) end,
  })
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
    line:SetFrameLevel(frame:GetFrameLevel() + 5)
    local texture = line:CreateTexture(nil, "ARTWORK")
    texture:SetAllPoints(line)
    texture:SetColorTexture(unpack(GOLD))
    line:Hide()
    return line
  end
  if line then line:Hide() end
  others:ClearAllPoints()
  others:SetPoint("TOPLEFT", mine, "TOPLEFT", MINE.most * (MINE.size + GAP) + after, -2)
end

local function create(frame)
  local row = { over = false }
  local ok, err = pcall(function()
    row.container = createContainer(frame, MINE)
    row.others = { container = createContainer(frame, OTHERS) }
    row.line = placeOthers(frame, row.container, row.others.container)
    row.others.container:Hide()
  end)
  if ok then return row end
  PartyAuras.error = err
  if row.container then row.container:Hide() end
  if row.others then row.others.container:Hide() end
  return false
end

-- Shows the others' buffs while the mouse is over the bars, and then over the row, to read them.
--
-- Looked at regularly rather than from the button's OnEnter: a guard shown over it (Guard.lua) may take
-- the mouse, and that event would then not come.
local function watch(frame, row, bars)
  local zone = CreateFrame("Frame", nil, frame) -- where the row is; its own size is not for addons to know
  row.zone = zone
  zone:SetSize(3 * ROW.step + MINE.most * (MINE.size + GAP) + 10
    + OTHERS.most * (OTHERS.size + GAP), ROW.slot + 6)
  ns.Every(zone, INTERVAL, function()
    local over = Read(bars.IsMouseOver, bars) == true or row.over and Read(zone.IsMouseOver, zone) == true
    if over == row.over then return end
    row.over = over
    row.others.container:SetShown(over)
    if row.line then row.line:SetShown(over) end
  end)
end

local hooked = false
local function hideBox()
  if hooked or not PartyMemberBuffTooltip then return end
  hooked = true
  -- the player's pet uses the same box: only the members' is hidden
  hooksecurefunc(PartyMemberBuffTooltip, "UpdateTooltip", function(box, frame)
    if rows[frame] then box:Hide() end
  end)
end

-- The place of a buff slot, the first in the row: { x, y, size } of its centre.
function PartyAuras.SlotAt(i)
  return { ROW.left + ROW.slot / 2 + (i - 1) * ROW.step, ROW.top - ROW.slot / 2 - drop(), ROW.slot }
end

-- For an enlarged frame only, which leaves the room. bars: the button over them; slots: how many buff
-- slots come before the buffs. Returns the row; nil where the game keeps its own box. Out of combat only.
function PartyAuras.Attach(frame, bars, slots)
  if rows[frame] == nil then
    rows[frame] = create(frame)
    if rows[frame] then
      watch(frame, rows[frame], bars)
      hideBox()
    end
  end
  local row = rows[frame]
  if not row then return nil end
  row.container:SetPoint("TOPLEFT", frame, "TOPLEFT", ROW.left + slots * ROW.step, ROW.buffs - drop())
  row.zone:SetPoint("TOPLEFT", frame, "TOPLEFT", ROW.left, ROW.top + 3 - drop())
  return row
end

-- Whose buffs the row shows. Allowed in combat.
function PartyAuras.SetUnit(row, unit)
  ns.Buttons.SetUnit(row, unit)
  ns.Buttons.SetUnit(row.others, unit)
end

-- Leaves out of the row the buffs that the slots show: { [spellID] = true }.
function PartyAuras.Without(row, ids)
  for _, container in ipairs({ row.container, row.others.container }) do
    Try(container.SetAuraGroupCandidateFilters, container, "buffs", { excludeSpellIDs = ids })
  end
end
