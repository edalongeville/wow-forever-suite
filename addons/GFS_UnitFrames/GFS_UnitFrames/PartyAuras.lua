-- The buffs of the party's members, in a row under their frame, instead of the box that the game opens
-- when the mouse is over it: the player's own always, larger, in gold; the others' after them, while the
-- mouse is over the name or the bars. The game's own debuffs were there: they go to the right.
--
-- The row is one of the game's aura containers: it draws the buffs by itself, in combat too, without
-- telling the addon which they are. It has a group for each kind, one after the other.
local _, ns = ...
local Try, Read = ns.Try, ns.Read

local PartyAuras = {}
ns.PartyAuras = PartyAuras

local GAP = 1
local MINE = { size = 18, most = 5 }
local OTHERS = { size = 14, most = 8 }
local GOLD = { 1, 0.82, 0 }
local LEFT, TOP = 48, -44 -- of the row, from the frame's top left corner: right under the bars
local SLOT = { size = 20, step = 21 } -- the buff slots come first in it
local PETS = 21 -- lower when the game shows the members' pets, which are there
local DEBUFFS = { 159, -4 } -- right of the bars, above the dispel button
local INTERVAL = 0.1 -- seconds between two looks at the mouse

local rows = {} -- party frame -> { container =, zone =, over = } or false
PartyAuras.rows = rows

local function drop() return Read(C_CVar.GetCVar, "showPartyPets") == "1" and PETS or 0 end

-- One buff: its icon, the time left as a shade that turns, its charges. mine: also a gold edge, and
-- the time left in figures.
local function setUp(button, kind, mine)
  button:SetSize(kind.size, kind.size)
  local icon = button:CreateTexture(nil, "ARTWORK")
  if mine then
    local edge = button:CreateTexture(nil, "BACKGROUND")
    edge:SetAllPoints(button)
    edge:SetColorTexture(unpack(GOLD))
    icon:SetPoint("TOPLEFT", button, "TOPLEFT", 1, -1)
    icon:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -1, 1)
  else
    icon:SetAllPoints(button)
  end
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
  if mine then ns.Buttons.TimeLeft(button, button:GetFrameLevel() + 5) end
end

-- What a group shows: the buffs of the player, or everyone else's, without those of the slots.
local function filters(mine, without)
  return { isFromPlayerOrPlayerPet = mine, excludeSpellIDs = without }
end

local function create(frame)
  local container = Try(CreateFrame, "AuraContainer", nil, frame, "CustomAuraContainerTemplate")
  if not container then return false end
  container:SetFrameLevel(frame:GetFrameLevel() + 5)
  local ok, err = pcall(function()
    for i, group in ipairs({ { "mine", MINE, true }, { "others", OTHERS, false } }) do
      local key, kind, mine = unpack(group)
      container:AddAuraGroup(key, "HELPFUL", {
        maxFrameCount = kind.most,
        candidateFilters = filters(mine),
        layout = {
          elementSpacing = GAP, elementWidth = kind.size, elementHeight = kind.size,
          groupSpacing = 4, layoutIndex = i,
        },
        initializeFrame = function(button) setUp(button, kind, mine) end,
      })
    end
    container:SetAuraGroupEnabled("others", false)
  end)
  if not ok then
    PartyAuras.error = err
    container:Hide()
    return false
  end
  return { container = container, over = false }
end

-- Shows the others' buffs while the mouse is over the bars, and then over the row, to read them.
--
-- Looked at regularly rather than from the button's OnEnter: a guard shown over it (Guard.lua) may take
-- the mouse, and that event would then not come.
local function watch(frame, row, bars)
  local zone = CreateFrame("Frame", nil, frame) -- where the row is; its own size is not for addons to know
  row.zone = zone
  zone:SetSize(3 * SLOT.step + MINE.most * (MINE.size + GAP) + OTHERS.most * (OTHERS.size + GAP), MINE.size + 6)
  local elapsed = 0
  zone:SetScript("OnUpdate", function(_, passed)
    elapsed = elapsed + passed
    if elapsed < INTERVAL then return end
    elapsed = 0
    local over = Read(bars.IsMouseOver, bars) == true or row.over and Read(zone.IsMouseOver, zone) == true
    if over == row.over then return end
    row.over = over
    Try(row.container.SetAuraGroupEnabled, row.container, "others", over)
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
  return { LEFT + SLOT.size / 2 + (i - 1) * SLOT.step, TOP - SLOT.size / 2 + 1 - drop(), SLOT.size }
end

-- Only with the longer bars, which leave the room. bars: the button over them; slots: how many buff
-- slots come before the buffs. Returns the row, for Buttons.SetUnit; nil where the game keeps its own
-- box. Out of combat only.
function PartyAuras.Attach(frame, bars, slots)
  if rows[frame] == nil then
    rows[frame] = ns.PartyBars.Has(frame) and create(frame) or false
    if rows[frame] then
      watch(frame, rows[frame], bars)
      hideBox()
    end
    if ns.PartyBars.Has(frame) then frame.AuraFrameContainer:SetPoint("TOPLEFT", DEBUFFS[1], DEBUFFS[2]) end
  end
  local row = rows[frame]
  if not row then return nil end
  row.container:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT + slots * SLOT.step, TOP - drop())
  row.zone:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT, TOP + 4 - drop())
  return row
end

-- Leaves out of the row the buffs that the slots show: { [spellID] = true }.
function PartyAuras.Without(row, ids)
  Try(row.container.SetAuraGroupCandidateFilters, row.container, "mine", filters(true, ids))
  Try(row.container.SetAuraGroupCandidateFilters, row.container, "others", filters(false, ids))
end
