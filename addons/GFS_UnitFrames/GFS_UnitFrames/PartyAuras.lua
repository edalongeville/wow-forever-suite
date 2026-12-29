-- The buffs and debuffs of a party member. Where each goes is in the Layout files:
--   main: the player's own buffs, with the debuffs before them or in a line under them;
--   apart: the debuffs, where they have a place of their own;
--   others: with the mouse over the bars, everyone else's buffs, after the main ones and a thin gold line;
--   detail: with the mouse over a tile, everything there is, on the right of the tiles.
local _, ns = ...
local Try, Read, Layout, Auras, Buttons = ns.Try, ns.Read, ns.Layout, ns.Auras, ns.Buttons

local PartyAuras = {}
ns.PartyAuras = PartyAuras

local BUFF, GAP = Layout.BUFF, Layout.BUFF_GAP
-- The game's filters. Not its candidate filter isFromPlayerOrPlayerPet: it means any player.
local MINE = { filter = "HELPFUL|PLAYER", size = BUFF, gap = GAP, most = 5, timed = true }
local OTHERS = { filter = "HELPFUL|!PLAYER", size = Layout.OTHER, gap = 1, most = 8 }
local DEBUFFS = { key = "debuffs", filter = "HARMFUL", edge = true, size = BUFF, gap = GAP, most = 5 }
local ALL = { filter = "HELPFUL", size = 20, gap = 3, lines = Layout.LINES, most = 16, timed = true }
local ALL_DEBUFFS = { key = "debuffs", filter = "HARMFUL", edge = true, newLine = true,
  size = 20, gap = 3, most = 8 }
PartyAuras.KINDS = { mine = MINE, others = OTHERS, debuffs = DEBUFFS, all = ALL, allDebuffs = ALL_DEBUFFS }

local PER_LINE = 8 -- in the detail
local GOLD = { 1, 0.82, 0 }
local LINE = { before = 2, width = 1.5, after = 4 } -- between the player's buffs and the others'
PartyAuras.PER_LINE, PartyAuras.AFTER = PER_LINE, LINE.before + LINE.width + LINE.after
local INTERVAL = 0.1 -- seconds between two looks at the mouse

local function width(kind, count) return count * (kind.size + kind.gap) end

-- After the player's buffs, however many they are: anchored to their container, which the game sizes.
-- Where that is refused: after the room of all of them.
local function placeAfter(main, others)
  local container, x, y = others.container, PartyAuras.AFTER, -2
  if pcall(container.SetPoint, container, "TOPLEFT", main.container, "TOPRIGHT", x, y) then return end
  container:ClearAllPoints()
  container:SetPoint("TOPLEFT", main.container, "TOPLEFT", width(MINE, MINE.most + DEBUFFS.most) + x, y)
end

-- A texture for the gold line, on a frame at the start of the others' buffs.
function PartyAuras.GoldLine(frame, container)
  frame:SetSize(LINE.width, MINE.size)
  frame:SetPoint("TOPLEFT", container, "TOPLEFT", -LINE.after - LINE.width, 2)
  local line = frame:CreateTexture(nil, "ARTWORK")
  line:SetAllPoints(frame)
  line:SetColorTexture(unpack(GOLD))
end

-- The gold line is in the others' container, a slot for any of them, which the game shows only when there is
-- one. Not on the first button of the buffs: the game takes its buttons in an order of its own. Not in a
-- container of its own: the game refuses to anchor one without buffs to the player's buffs.
local function addLine(container)
  container:AddAuraSlot("line", OTHERS.filter, {
    initializeFrame = function(slot) PartyAuras.GoldLine(slot, container) end,
  })
end

-- Opens the others' buffs, or the detail, while the mouse is over the bars, and then over them, to read them.
--
-- Looked at regularly rather than from the button's OnEnter: a guard shown over it (Guard.lua) may take
-- the mouse, and that event would then not come.
function PartyAuras.Watch(set, bars)
  local zone = CreateFrame("Frame", nil, set.frame) -- where they are; the size of a row is not for addons to know
  set.zone = zone
  ns.Every(zone, INTERVAL, function()
    local over = set.opens ~= nil and (Read(bars.IsMouseOver, bars) == true
      or set.over and Read(zone.IsMouseOver, zone) == true)
    if over == set.over then return end
    set.over = over
    if set.opens then set.opens.container:SetShown(over) end
  end)
end

-- bars: the button over the bars. Returns { frame, main, others, apart, detail = rows; zone; over; opens = the
-- row that the mouse opens }; nil on a client without aura containers. Out of combat only.
function PartyAuras.Create(frame, bars)
  local set = { frame = frame, over = false, newRow = Auras.Row }
  local ok, err = pcall(function()
    set.main = Auras.Row(frame, { DEBUFFS, MINE })
    set.others = Auras.Row(frame, { OTHERS })
    placeAfter(set.main, set.others)
    set.others.container:Hide()
  end)
  if not ok then
    PartyAuras.error = err
    for _, row in ipairs({ set.main or false, set.others or false }) do
      if row then row.container:Hide() end
    end
    return nil
  end
  local lined, why = pcall(addLine, set.others.container) -- the buffs do without it
  if not lined then PartyAuras.error = why end
  PartyAuras.Watch(set, bars)
  return set
end

-- A row that only some layouts have: made when first needed, hidden in the others.
local function optional(set, key, at, kinds, line)
  if at and set[key] == nil then set[key] = Try(set.newRow, set.frame, kinds, line) or false end
  local row = set[key]
  if not row then return nil end
  row.container:SetShown(at ~= nil)
  if at then row.container:SetPoint("TOPLEFT", set.frame, "TOPLEFT", at.x, at.y) end
  return at and row
end

-- Where the mouse may go once the rest is open: from the bars' end to the end of what opened.
local function placeZone(set, place)
  local detail, buffs = place.detail, place.buffs
  local at = detail or buffs
  local wide = detail and width(ALL, PER_LINE)
    or width(MINE, MINE.most + DEBUFFS.most) + 10 + width(OTHERS, OTHERS.most)
  local high = detail and 3 * ALL.size + 2 * Layout.LINES or 2 * BUFF + Layout.LINES
  local x = at.zone or at.x
  set.zone:SetSize(at.x - x + wide, high + 6)
  set.zone:SetPoint("TOPLEFT", set.frame, "TOPLEFT", x, at.y + 3)
end

-- place: from Layout.lua. Out of combat only.
function PartyAuras.Place(set, place)
  local buffs, debuffs, scale = place.buffs, place.debuffs, place.scale
  local main = set.main.container
  main:SetScale(scale)
  main:SetPoint("TOPLEFT", set.frame, "TOPLEFT", buffs.x / scale, buffs.y / scale) -- in units of its scale
  local apart = optional(set, "apart", debuffs.x and debuffs or nil, { DEBUFFS })
  Try(main.SetAuraGroupEnabled, main, "debuffs", not apart)
  Try(main.SetAuraGroupMaxFrameCount, main, "buffs", buffs.most)
  Try(main.SetAuraGroupMaxFrameCount, main, "debuffs", debuffs.most)
  Try(main.SetAuraGroupLayout, main, "buffs", Auras.Flow(MINE, debuffs.newLine and 1 or 2))
  Try(main.SetAuraGroupLayout, main, "debuffs", Auras.Flow(DEBUFFS, debuffs.newLine and 2 or 1, debuffs.newLine))

  local detail = optional(set, "detail", place.detail, { ALL, ALL_DEBUFFS }, width(ALL, PER_LINE))
  set.over = false
  set.others.container:Hide()
  if detail then detail.container:Hide() end
  set.opens = detail or buffs.others and set.others or nil
  placeZone(set, place)
end

-- Whose buffs it shows. Allowed in combat.
function PartyAuras.SetUnit(set, unit)
  for _, key in ipairs({ "main", "others", "apart", "detail" }) do
    if set[key] then Buttons.SetUnit(set[key], unit) end
  end
end

-- Leaves out the buffs that the slots show: { [spellID] = true }. own: more of them, only when the player's.
-- Not from the detail, which has everything.
function PartyAuras.Without(set, ids, own)
  local filters, mine = { excludeSpellIDs = ids }, {}
  for _, list in ipairs({ ids, own }) do
    for id in pairs(list) do mine[id] = true end
  end
  local main, others = set.main.container, set.others.container
  Try(main.SetAuraGroupCandidateFilters, main, "buffs", { excludeSpellIDs = mine })
  Try(others.SetAuraGroupCandidateFilters, others, "buffs", filters)
  Try(others.SetAuraSlotCandidateFilters, others, "line", filters)
end
