-- The marker of the focused unit's target (#34): a single chevron of its own colour, above all a
-- plate shows, on the plate of "focustarget" (e.g. focus your tank to see which mob they hit).
-- Off by default. Loaded after Nameplates.lua, whose ns.Plate it uses.
local _, ns = ...

local P = ns.Plate
local Color, Enabled, Factor, Field, FindName, Flag = P.Color, P.Enabled, P.Factor, P.Field, P.FindName, P.Flag
local Method, unitAPI = P.Method, P.unitAPI
-- UnitFrame -> its marker frame.
local markers = P.iconCaches.focus

-- Match returns whether unit is the focus's target: true, false, or a secret value (second result
-- true) that must never be compared.
local function Match(unit)
  local ok, same = pcall(unitAPI.UnitIsUnit, unit, "focustarget")
  if not ok then
    return false
  end
  if type(unitAPI.issecretvalue) == "function" and unitAPI.issecretvalue(same) then
    return same, true
  end
  return same == true
end

-- Top returns what the marker sits on: the raid icon we drew, else the chevron, icon or name of a
-- marked plate, else the plate's name (ours or Blizzard's).
local function Top(uf)
  local raid = P.RaidIcon.high[uf]
  if raid and raid.drawn and Method(raid, "IsShown") then
    return raid
  end
  local totem = P.iconCaches.totem[uf]
  if totem and Method(totem, "IsShown") then
    return totem
  end
  local anchors = P.RaidIcon.anchors[uf]
  if anchors and anchors.high then
    return anchors.high
  end
  local rec = P.labels[uf]
  return rec and rec.name and rec.text or FindName(uf)
end

local function Hide(uf)
  if markers[uf] then
    markers[uf]:Hide()
  end
end

-- AfterPlate (called by Nameplates.lua once a plate is drawn, unit nil when it is forgotten)
-- shows or hides the marker of the plate uf.
function P.AfterPlate(uf, unit)
  if not unit or not Enabled() or not Flag("focus") then
    return Hide(uf)
  end
  local match, secret = Match(unit)
  if not secret and not match then
    return Hide(uf)
  end
  local frame = markers[uf]
  if not frame then
    frame = P.NewChevron(uf, true)
    if not frame then
      return
    end
    markers[uf] = frame
  end
  local outline = Factor("focusoutlinesize")
  P.LayoutChevron(frame, outline, "focuschevsize")
  P.ColorChevron(frame, Color("focuscolor"))
  P.SetOutline(frame, outline > 0)
  frame:ClearAllPoints()
  frame:SetPoint("BOTTOM", Top(uf) or uf, "TOP", 0, P.GAP)
  if secret then
    -- The client decides what shows: the alpha comes from the secret answer itself.
    local set = Field(frame, "SetAlphaFromBoolean")
    if type(set) ~= "function" or not pcall(set, frame, match, 1, 0) then
      return Hide(uf)
    end
  else
    Method(frame, "SetAlpha", 1)
  end
  frame:Show()
end
