-- Smaller enemy nameplates in dungeons and raids (dungeonscale): the whole UnitFrame is scaled, so the
-- name, health bar, cast bar, level, auras and our own marks shrink together. Loaded after
-- Totems.lua, whose ns.Plate.AfterPlate it wraps.
local _, ns = ...
local Core = ns.Core

local P = ns.Plate
local Enabled, Factor, Field, Method = P.Enabled, P.Factor, P.Field, P.Method

-- UnitFrame -> { plate, scale }: the plate it is on and its scale before ours, while it is shrunk.
local shrunk = setmetatable({}, { __mode = "k" })
-- plate -> our frame the game's stacking measures instead of the plate. One per plate, for good:
-- the game has no call to go back to its own bounds, so it covers the whole plate once restored.
local bounds = setmetatable({}, { __mode = "k" })

-- PlateSize returns the size the game gives every nameplate, or nil.
local function PlateSize()
  local get = Field(C_NamePlate, "GetNamePlateSize")
  if type(get) ~= "function" then
    return nil
  end
  local ok, w, h = pcall(get)
  if not ok or type(w) ~= "number" or type(h) ~= "number" or P.unitAPI.issecretvalue
    and (P.unitAPI.issecretvalue(w) or P.unitAPI.issecretvalue(h)) or w <= 0 or h <= 0 then
    return nil
  end
  return w, h
end

-- Restore gives uf Blizzard's layout back (NamePlateBaseMixin:AcquireUnitFrame: all points on its
-- plate).
local function Restore(uf)
  local rec = shrunk[uf]
  if not rec then
    return
  end
  shrunk[uf] = nil
  Method(uf, "SetScale", rec.scale)
  Method(uf, "ClearAllPoints")
  Method(uf, "SetAllPoints", rec.plate)
  if bounds[rec.plate] then
    bounds[rec.plate]:ClearAllPoints()
    bounds[rec.plate]:SetAllPoints(rec.plate)
  end
end

-- StackingBounds makes the game's stacking use the shrunk size, so that the plates also get closer.
local function StackingBounds(plate, w, h)
  if type(Field(plate, "SetStackingBoundsFrame")) ~= "function" then
    return
  end
  local frame = bounds[plate]
  if not frame then
    frame = CreateFrame("Frame", nil, plate)
    bounds[plate] = frame
    Method(plate, "SetStackingBoundsFrame", frame)
  end
  frame:ClearAllPoints()
  frame:SetPoint("BOTTOM", plate, "BOTTOM", 0, 0)
  frame:SetSize(w, h)
end

-- Shrink makes uf f times its size about the bottom centre of its plate. Blizzard stretches it over
-- the plate, so a scale alone would leave the bars as wide as before: it gets the plate's size, in
-- its own units, instead.
local function Shrink(uf, f)
  local plate = Method(uf, "GetParent")
  local w, h = PlateSize()
  if type(plate) ~= "table" or not w then
    return Restore(uf)
  end
  local rec = shrunk[uf]
  if rec and rec.plate ~= plate then
    Restore(uf)
    rec = nil
  end
  if not rec then
    local scale = Method(uf, "GetScale")
    rec = { plate = plate, scale = type(scale) == "number" and scale > 0 and scale or 1 }
    shrunk[uf] = rec
  end
  Method(uf, "SetScale", rec.scale * f)
  Method(uf, "ClearAllPoints")
  Method(uf, "SetPoint", "BOTTOM", plate, "BOTTOM", 0, 0)
  Method(uf, "SetSize", w / rec.scale, h / rec.scale)
  StackingBounds(plate, w * f, h * f)
end

local afterPlate = P.AfterPlate
function P.AfterPlate(uf, unit)
  local f = Factor("dungeonscale")
  if unit and Enabled() and f < 1 and Core.DungeonEnemy(P.unitAPI, unit) then
    Shrink(uf, f)
  else
    Restore(uf)
  end
  afterPlate(uf, unit)
end

-- The game's nameplate size or style changed: the shrunk plates follow it.
P.onReady[#P.onReady + 1] = function()
  local driver = _G.NamePlateDriverFrame
  if type(hooksecurefunc) == "function" and type(Field(driver, "UpdateNamePlateSize")) == "function" then
    hooksecurefunc(driver, "UpdateNamePlateSize", function()
      if next(shrunk) then
        P.SafeCall("nameplate size hook", P.RefreshAll)
      end
    end)
  end
end
