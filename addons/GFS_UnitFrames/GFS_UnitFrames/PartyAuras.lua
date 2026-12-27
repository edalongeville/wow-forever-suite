-- The buffs of the party's members, always shown in a row under their frame, instead of the box that
-- the game opens when the mouse is over it. The game's own debuffs were there: they go to the right.
--
-- The row is one of the game's aura containers: it draws the buffs by itself, in combat too, without
-- telling the addon which they are.
local _, ns = ...
local Try = ns.Try

local PartyAuras = {}
ns.PartyAuras = PartyAuras

local SIZE, GAP = 14, 0.5
PartyAuras.MOST = 7 -- as many as fit before the dispel button
local ROW = { 48, -47 } -- from the frame's top left corner, right of the first buff slot
local PETS = 21 -- lower when the game shows the members' pets, which are there
local DEBUFFS = { 160, -4 }

local rows = {} -- party frame -> { container = } or false

-- One buff: its icon, the time left as a shade that turns, its charges.
local function setUp(button)
  button:SetSize(SIZE, SIZE)
  local icon = button:CreateTexture(nil, "ARTWORK")
  icon:SetAllPoints(button)
  button:SetIcon(icon)
  Try(function()
    local cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
    cooldown:SetAllPoints(button)
    cooldown:SetReverse(true)
    cooldown:SetHideCountdownNumbers(true)
    button:SetDurationCooldown(cooldown)
  end)
  Try(function()
    local count = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    count:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 3, -1)
    button:SetApplicationCount(count)
  end)
end

local function create(frame)
  local container = Try(CreateFrame, "AuraContainer", nil, frame, "CustomAuraContainerTemplate")
  if not container then return false end
  container:SetFrameLevel(frame:GetFrameLevel() + 5)
  local row = { container = container }
  local ok, err = pcall(container.AddAuraGroup, container, "buffs", "HELPFUL", {
    maxFrameCount = PartyAuras.MOST,
    layout = { elementSpacing = GAP, elementWidth = SIZE, elementHeight = SIZE },
    initializeFrame = setUp,
  })
  if not ok then
    PartyAuras.error = err
    container:Hide()
    return false
  end
  return row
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

-- Only with the longer bars, which leave the room. Returns the row, for Buttons.SetUnit; nil where
-- the game keeps its own box.
function PartyAuras.Attach(frame)
  if rows[frame] == nil then
    rows[frame] = ns.PartyBars.Has(frame) and create(frame) or false
    if rows[frame] then
      frame.AuraFrameContainer:SetPoint("TOPLEFT", DEBUFFS[1], DEBUFFS[2])
      hideBox()
    end
  end
  local row = rows[frame]
  if not row then return nil end
  local pets = ns.Read(C_CVar.GetCVar, "showPartyPets") == "1"
  row.container:SetPoint("TOPLEFT", frame, "TOPLEFT", ROW[1], ROW[2] - (pets and PETS or 0))
  return row
end
