-- Personal markers on the world map: Alt+click on a regional map adds one, right-clicking a marker
-- renames or deletes it, and a hint on the map says how to add one.
local _, ns = ...
local L = ns.L

local DIALOG, CONFIRM = "GFS_MAP_MARKER", "GFS_MAP_MARKER_DELETE"
local hint, hooked

local function Markers() return ns.Layer("markers") end

-- Markers are added on regional maps only: a point of a continent map has no minimap position.
-- Also while the map button hides the markers: adding one shows them again.
local function CanAdd()
  return ns.settings.map.zone and ns.ShownMapKind() == "zone"
end

local function EditBox(dialog)
  return dialog.editBox or dialog.EditBox or (dialog.GetEditBox and dialog:GetEditBox())
end

local function Save(data, text)
  if data.point then
    Markers().Rename(data.point, text)
  else
    Markers().Add(data.map, data.x, data.y, text)
    ns.settings.layers.markers.enabled = true -- a new marker is always seen
    ns.settings.map.shown = true
  end
  ns.SettingsChanged()
end

local function Delete(point)
  Markers().Remove(point)
  ns.SettingsChanged()
end

local function DefineDialogs()
  if not StaticPopupDialogs or StaticPopupDialogs[DIALOG] then return end
  local base = {
    text = L["Marker name"],
    button1 = SAVE or "Save",
    button2 = CANCEL or "Cancel",
    hasEditBox = true,
    maxLetters = ns.MARKER_NAME_LENGTH,
    OnShow = function(self, data)
      local box = EditBox(self)
      box:SetText(data and data.point and data.point.name or "")
      box:SetFocus()
    end,
    OnAccept = function(self, data) Save(data, EditBox(self):GetText()) end,
    EditBoxOnEnterPressed = function(box, data)
      Save(data, box:GetText())
      box:GetParent():Hide()
    end,
    EditBoxOnEscapePressed = function(box) box:GetParent():Hide() end,
    timeout = 0, whileDead = true, hideOnEscape = true,
  }
  StaticPopupDialogs[DIALOG] = base
  -- the same, with a Delete button, for an existing marker
  local edit = {}
  for k, v in pairs(base) do edit[k] = v end
  edit.button3 = DELETE or "Delete"
  edit.OnAlt = function(_, data) StaticPopup_Show(CONFIRM, data.point.name, nil, data) end
  StaticPopupDialogs[DIALOG .. "_EDIT"] = edit
  StaticPopupDialogs[CONFIRM] = {
    text = L["Delete the marker \"%s\"?"],
    button1 = DELETE or "Delete",
    button2 = CANCEL or "Cancel",
    OnAccept = function(_, data) Delete(data.point) end,
    timeout = 0, whileDead = true, hideOnEscape = true,
  }
end

function ns.EditMarker(point)
  DefineDialogs()
  if StaticPopup_Show then StaticPopup_Show(DIALOG .. "_EDIT", nil, nil, { point = point }) end
end

-- A click on the world map (x, y from 0 to 1). Returns true when it was ours, so the map ignores it.
function ns.MapClick(mouseButton, x, y)
  if mouseButton ~= "LeftButton" or not ns.Try(IsAltKeyDown) or not CanAdd() then return false end
  if not (x and y and x >= 0 and x <= 1 and y >= 0 and y <= 1) then return false end
  local mapID = ns.Try(WorldMapFrame.GetMapID, WorldMapFrame)
  if not mapID then return false end
  DefineDialogs()
  if StaticPopup_Show then StaticPopup_Show(DIALOG, nil, nil, { map = mapID, x = x * 100, y = y * 100 }) end
  return true
end

local function UpdateHint()
  if not hint then return end
  if CanAdd() then hint:Show() else hint:Hide() end
end
ns.onWorldMapUpdate[#ns.onWorldMapUpdate + 1] = UpdateHint

-- The click handler of the map, and the hint right of the map button (after ns.BuildMapButton).
function ns.BuildMarkerEditor()
  local map = WorldMapFrame
  if hooked or not map then return end
  hooked = true
  local container = map.ScrollContainer
  local function Cursor(x, y)
    if container then
      local cx, cy = ns.Try(container.GetNormalizedCursorPosition, container)
      if cx then return cx, cy end
    end
    return x, y
  end
  if map.AddCanvasClickHandler then
    ns.Try(map.AddCanvasClickHandler, map, function(_, mouseButton, x, y)
      return ns.MapClick(mouseButton, Cursor(x, y))
    end)
  elseif container and container.HookScript then
    container:HookScript("OnMouseUp", function(_, mouseButton) ns.MapClick(mouseButton, Cursor()) end)
  end
  if ns.mapButton then
    hint = ns.mapButton:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    hint:SetPoint("LEFT", ns.mapButton, "RIGHT", 4, 0)
    hint:SetShadowOffset(1, -1)
    hint:SetText(L["Alt+click: add a marker"])
    ns.markerHint = hint
    UpdateHint()
  end
end
