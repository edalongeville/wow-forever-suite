-- A party's frame and everything on it: the bars that take the clicks, the dispel button, the buff slots, the
-- buffs. The same for every kind of frames: only the places change, which are in the Layout files.
--
-- It is an overlay { view = the frame (View.lua), bars = secure button, dispel = round button, label = the name
-- under it, edges = the frame's edge that lights up with it, buffs = { round buttons }, focus = the button of
-- the buff kept on one ally (Focus.lua) or nil, auras = PartyAuras },
-- which Frames.lua keeps and arms.
local _, ns = ...
local Try, Buttons, View, Art = ns.Try, ns.Buttons, ns.View, ns.Art

local Member = {}
ns.Member = Member

local GREEN = { 0.3, 1, 0.35 } -- the edge, where the game does not colour it by the debuff's type

-- One secure button for the health bar, the other bar, and what is above them.
function Member.Bars(unitFrame)
  local button = Buttons.Secure(unitFrame, 20)
  -- the frame under it keeps showing the unit's tooltip
  Try(button.SetPropagateMouseMotion, button, true)
  ns.Trace.Watch(button, "bars")
  return button
end

-- above: how far above the health bar it goes, for the name.
function Member.PlaceBars(button, health, power, above)
  button:SetPoint("TOPLEFT", health, "TOPLEFT", 0, above)
  button:SetPoint("BOTTOMRIGHT", power, "BOTTOMRIGHT")
end

-- A frame on a part of the dispel button, for what does not take the button's size.
local function unscaled(overlay, part)
  local frame = CreateFrame("Frame", nil, part)
  frame:SetAllPoints(part)
  frame:SetScale(1 / overlay.dispel.scale)
  table.insert(overlay.unscaled, frame)
  return frame
end

-- The dispel button may be away from its frame: the frame's edge lights up with it.
local function lightEdge(overlay)
  overlay.edges = {}
  overlay.dispel.draw = function(light)
    -- on the light, which the game shows, but placed around the bars and at their scale
    local host = unscaled(overlay, light)
    local edge = Art.Box(host, "light", overlay.view.frame, function(piece)
      Try(ns.Dispel.ColourByType, light, piece)
    end)
    if not edge then return end
    overlay.edges[#overlay.edges + 1] = edge
    Art.Colour(edge, unpack(GREEN))
    -- placed at once: later the game may refuse it, in a dungeon for one
    Art.PlaceBox(edge, overlay.place.box)
  end
end

local function createLabel(overlay)
  local dispel = overlay.dispel
  local label = unscaled(overlay, dispel.back):CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  label:SetPoint("TOP", dispel.back, "BOTTOM", 0, 1)
  Try(label.SetWordWrap, label, false)
  return label
end

-- view: a new one, on the frame it hangs from. createAuras: PartyAuras.Create, or another for the sample party;
-- nil for none.
-- Out of combat only.
function Member.Create(view, place, createAuras)
  local frame = view.frame
  local overlay = { frame = frame, view = view, place = place, buffs = {}, unscaled = {}, own = place.own }
  overlay.bars = Member.Bars(frame)
  overlay.dispel = ns.Dispel.Create(frame, place.dispel)
  if place.labelWidth or place.slot then -- else it never has one
    overlay.label = createLabel(overlay)
    view.label = overlay.label
  end
  lightEdge(overlay)
  local slots = place.slot and ns.Buffs.Places(place.own) or 0 -- only the places the class can fill
  for i = 1, slots do overlay.buffs[i] = ns.Buffs.Create(frame, place.slot(i)) end
  overlay.auras = createAuras and createAuras(frame, overlay.bars) or nil
  overlay.setUnit = function(unit)
    View.SetUnit(view, unit)
    if overlay.auras then ns.PartyAuras.SetUnit(overlay.auras, unit) end
  end
  return overlay
end

-- party: the frame that the place is from. Out of combat only.
function Member.Place(overlay, place, party)
  local view = overlay.view
  overlay.place = place
  view.frame:SetPoint("TOPLEFT", party, "TOPLEFT", place.x, place.y)
  View.Place(view, place)
  Member.PlaceBars(overlay.bars, view.life, view.power or view.life, place.box.name or 0)
  Buttons.Move(overlay.dispel, place.dispel)
  for _, part in ipairs(overlay.unscaled) do Try(part.SetScale, part, 1 / overlay.dispel.scale) end
  if overlay.label then overlay.label:SetShown(place.labelWidth ~= nil) end
  if place.labelWidth then overlay.label:SetWidth(place.labelWidth) end
  for i, round in ipairs(overlay.buffs) do Buttons.Move(round, place.slot(i), place.scale) end
  if overlay.focus and place.kept then Buttons.Move(overlay.focus, place.kept, place.scale) end
  if overlay.auras then ns.PartyAuras.Place(overlay.auras, place) end
  for _, edge in ipairs(overlay.edges) do Try(Art.PlaceBox, edge, place.box) end
end
