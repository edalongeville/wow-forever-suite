-- Rows of buffs and debuffs, drawn by the game's aura containers, in combat too, without telling the addon
-- which they are.
--
-- A kind of aura is { key = "buffs" (default) or "debuffs"; filter = the game's; size; gap, to the next; lines,
-- to the next line; most; timed, the time left in figures too; edge, the red edge of a debuff; newLine }.
local _, ns = ...
local Try, Layout, Buttons = ns.Try, ns.Layout, ns.Buttons

local Auras = {}
ns.Auras = Auras

local TIME_SIZE = 8 -- "36 m" no wider than a buff, so that two neighbours do not touch

-- Sizes a frame for an aura, and returns its icon, to fill.
function Auras.Picture(frame, kind)
  frame:SetSize(kind.size, kind.size)
  local icon = frame:CreateTexture(nil, "ARTWORK")
  icon:SetAllPoints(frame)
  if kind.edge then -- the game's own
    local edge = frame:CreateTexture(nil, "OVERLAY")
    edge:SetTexture("Interface\\Buttons\\UI-Debuff-Overlays")
    edge:SetTexCoord(0.296875, 0.5703125, 0, 0.515625)
    edge:SetVertexColor(0.8, 0, 0)
    edge:SetPoint("TOPLEFT", frame, "TOPLEFT", -1, 1)
    edge:SetSize(kind.size + 2, kind.size + 2)
  end
  return icon
end

-- One of the game's buttons: the icon, the time left as a shade that turns, the charges.
local function setUp(button, kind)
  local icon = Auras.Picture(button, kind)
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
  if kind.timed then Buttons.TimeLeft(button, button:GetFrameLevel() + 5, TIME_SIZE) end
end

-- What the game wants to know to lay a kind out. index: its order in the row; newLine: starts a line, when
-- there is something before.
function Auras.Flow(kind, index, newLine)
  return { elementSpacing = kind.gap, lineSpacing = kind.lines or kind.gap, groupSpacing = kind.gap,
    layoutIndex = index, elementWidth = kind.size, elementHeight = kind.size,
    forceNewLine = newLine or false, groupLineSpacing = newLine and Layout.LINES or kind.gap }
end

-- A row on a frame, the kinds in their order. line: the width at which it goes to the next line. An error on a
-- client without aura containers.
function Auras.Row(frame, kinds, line)
  local container = CreateFrame("AuraContainer", nil, frame, "CustomAuraContainerTemplate")
  container:SetFrameLevel(frame:GetFrameLevel() + 8)
  for i, kind in ipairs(kinds) do
    container:AddAuraGroup(kind.key or "buffs", kind.filter, {
      maxFrameCount = kind.most, layout = Auras.Flow(kind, i, kind.newLine),
      initializeFrame = function(button) setUp(button, kind) end,
    })
  end
  if line then Try(container.SetFlowLayoutMaximumLineSize, container, line) end
  return { container = container }
end
