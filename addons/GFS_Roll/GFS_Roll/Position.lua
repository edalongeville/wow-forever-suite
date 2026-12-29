-- Where the loot rolls and the "you won" notification show (/gfsroll move): a green and a blue box to
-- drag. The game's own holder is pinned to its box: GroupLootContainer (or the first roll frame on
-- clients without one), whose panels follow because they hang off it, and AlertFrame, from which the
-- game's notifications stack up. AlertFrame is left where the game puts it until a place is chosen.
local _, ns = ...
local L = ns.L

local function S() return GFS_RollDB.settings end

-- Where the roll windows go until you move them: well above the action bars, with room for
-- the bar under each one. (The game's own spot is low, on top of the bars.)
local ROLL_DEFAULT = { "BOTTOM", "BOTTOM", 0, 300 }
local ALERT_FALLBACK = { "BOTTOM", "BOTTOM", 0, 128 }

local function RollRoot() return _G.GroupLootContainer or _G.GroupLootFrame1 end
local function AlertRoot() return _G.AlertFrame end

-- A "Center horizontally" button at the bottom of a move box: puts the box in the middle of the
-- screen's width, at the same height, then saves it through the box's OnDragStop.
local function AddCenterButton(box)
  local b = CreateFrame("Button", nil, box, "UIPanelButtonTemplate")
  b:SetSize(170, 20)
  b:SetPoint("BOTTOM", box, "BOTTOM", 0, 6)
  b:SetText(L.MOVE_CENTER)
  b:SetScript("OnClick", function()
    local bottom = box:GetBottom()
    if not bottom then
      local _, _, _, _, y = box:GetPoint(1)
      bottom = y or 0
    end
    box:ClearAllPoints()
    box:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, bottom)
    box:GetScript("OnDragStop")(box)
  end)
  box.center = b
end

-- A move box: { name, height, color, label, textY }. Dragging it saves its place in settings[key] and
-- calls apply.
local function CreateBox(def, key, apply)
  local box = CreateFrame("Frame", def.name, UIParent, ns.BACKDROP_TEMPLATE)
  box:SetSize(280, def.height)
  box:SetFrameStrata("DIALOG")
  box:SetMovable(true)
  box:SetClampedToScreen(true)
  box:EnableMouse(true)
  box:RegisterForDrag("LeftButton")
  ns.ApplyBackdrop(box)
  if box.SetBackdropColor then box:SetBackdropColor(def.color[1], def.color[2], def.color[3], 0.8) end
  box.text = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  box.text:SetPoint("TOP", box, "TOP", 0, def.textY)
  box.text:SetText(def.label)
  -- close button = lock, so nothing has to be typed
  local close = CreateFrame("Button", nil, box, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", box, "TOPRIGHT", 2, 2)
  close:SetScript("OnClick", function() ns.ToggleMove() end)
  box:SetScript("OnDragStart", box.StartMoving)
  box:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local point, _, relPoint, x, y = self:GetPoint(1)
    S()[key] = { point, relPoint, x, y }
    apply()
  end)
  AddCenterButton(box)
  box:Hide()
  return box
end

-- Pinned holders: pin(root) puts root's bottom on the box; the game re-positions its holders, so it is
-- done again after each SetPoint of the game's. wanted() says whether the holder is ours to place.
local function NewPin(getBox, wanted)
  local pin = { busy = false }
  function pin.Put(root)
    if pin.busy or not wanted() then return end
    pin.busy = true
    root:ClearAllPoints()
    root:SetPoint("BOTTOM", getBox(), "BOTTOM", 0, 0)
    pin.busy = false
  end
  function pin.Hook(root)
    if pin.root == root or not hooksecurefunc then return end
    pin.root = root
    hooksecurefunc(root, "SetPoint", pin.Put)
  end
  return pin
end

---------------------------------------------------------------------------
-- The loot rolls
---------------------------------------------------------------------------
local rollBox
local rollPin = NewPin(function() return rollBox end, function() return true end)

-- The box at its place, created on first use.
function ns.RollAnchor()
  rollBox = rollBox or CreateBox({ name = "GFS_RollRollAnchor", height = 66, color = { 0.1, 0.4, 0.1 },
    label = L.MOVE_LABEL, textY = -8 }, "rollPos", function() ns.ApplyRollPosition() end)
  local pos = S().rollPos or ROLL_DEFAULT
  rollBox:ClearAllPoints()
  rollBox:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
  return rollBox
end

function ns.ApplyRollPosition()
  ns.RollAnchor()
  local root = RollRoot()
  if not root then return end
  rollPin.Hook(root)
  rollPin.Put(root)
end

---------------------------------------------------------------------------
-- The "you won" notification
---------------------------------------------------------------------------
local alertBox
local gamePoints -- where the game had AlertFrame, to give it back on reset
local alertPin = NewPin(function() return alertBox end, function() return S().alertPos ~= nil end)

-- Where the blue box sits: the saved place, else where the game has its notifications.
local function AlertPos()
  if S().alertPos then return S().alertPos end
  local root = AlertRoot()
  if root and root.GetPoint then
    local point, rel, relPoint, x, y = root:GetPoint(1)
    if point and (rel == nil or rel == UIParent) then return { point, relPoint or point, x or 0, y or 0 } end
  end
  return ALERT_FALLBACK
end

local function AlertAnchor()
  -- about the size of the game's "you won" notification
  alertBox = alertBox or CreateBox({ name = "GFS_RollAlertAnchor", height = 90, color = { 0.1, 0.25, 0.55 },
    label = L.MOVE_ALERT_LABEL, textY = -14 }, "alertPos", function() ns.ApplyAlertPosition() end)
  local pos = AlertPos()
  alertBox:ClearAllPoints()
  alertBox:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
  return alertBox
end

function ns.ApplyAlertPosition()
  local root = AlertRoot()
  if not root then return end
  if not gamePoints and root.GetPoint then
    gamePoints = {}
    for i = 1, (root.GetNumPoints and root:GetNumPoints()) or 1 do
      local p = { root:GetPoint(i) }
      if p[1] then gamePoints[#gamePoints + 1] = p end
    end
  end
  if not S().alertPos then return end -- the game's own place
  AlertAnchor()
  alertPin.Hook(root)
  alertPin.Put(root)
end

-- Gives the notifications back to the game's place, at once.
local function ReleaseAlert()
  local root = AlertRoot()
  local moved = S().alertPos ~= nil
  S().alertPos = nil -- the pin does nothing without a saved place
  if moved and root and gamePoints and #gamePoints > 0 then
    root:ClearAllPoints()
    for _, p in ipairs(gamePoints) do root:SetPoint(unpack(p)) end
  end
end

---------------------------------------------------------------------------
-- Moving
---------------------------------------------------------------------------
function ns.IsMoving()
  return rollBox ~= nil and rollBox:IsShown()
end

function ns.ToggleMove()
  local box = ns.RollAnchor()
  if box:IsShown() then
    box:Hide()
    if alertBox then alertBox:Hide() end
    ns.Print(L.MOVE_LOCKED)
  else
    box:Show()
    if AlertRoot() then AlertAnchor():Show() end
    ns.Print(L.MOVE_UNLOCKED)
  end
end

function ns.ResetRollPosition()
  S().rollPos = nil
  if rollBox then rollBox:Hide() end
  ReleaseAlert()
  if alertBox then alertBox:Hide() end
  ns.Print(L.MOVE_RESET)
end
