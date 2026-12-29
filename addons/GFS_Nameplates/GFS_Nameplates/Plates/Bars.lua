-- The size of Blizzard's health bar.

local _, ns = ...
local Core = ns.Core
local P = ns.Plate

local Field, Method, NoticeOnce, Try = P.Field, P.Method, P.NoticeOnce, P.Try

-- ---------------------------------------------------------------------------------------
-- Bar size: SetScale on Blizzard's health bar container, the original
-- scale recorded per plate and given back when the plate leaves the mode that scaled it.

-- BarPart returns the plate's health bar part to scale (HealthBarsContainer, else healthBar).
local function BarPart(uf)
  local part = Field(uf, "HealthBarsContainer")
  if type(part) ~= "table" then
    part = Field(uf, "healthBar")
  end
  return type(part) == "table" and part or nil
end

-- The health bar is stretched by Blizzard between the top corners of the cast bar container,
-- so SetScale alone only made it taller. Nameplate regions cannot be measured (GetPoint,
-- GetWidth: "Can't measure restricted regions"), so the bar is laid out again from what
-- Blizzard's own layout uses (NamePlateUnitFrameMixin: BOTTOMLEFT / BOTTOMRIGHT on
-- CastBarsContainer's TOPLEFT / TOPRIGHT, y = NamePlateSetupOptions.castBarToHealthBarSpacing)
-- and the content width it computes (nameplate width minus both insets). When any of it is
-- missing, the bar is only scaled.

-- bars: plate -> { part, scale, moved }: the bar's scale before ours, and whether we laid it out
-- (then its Blizzard layout is set back by RestoreBar).
local bars = setmetatable({}, { __mode = "k" })

-- BlizzardNumber returns a number Blizzard keeps in a global table (t[key]), or nil.
local function BlizzardNumber(t, key)
  local v = Field(t, key)
  return type(v) == "number" and v or nil
end

-- ContentWidth returns the width of the plate's content (cast bar and health bar) as Blizzard
-- computes it, or nil.
local function ContentWidth()
  local driver = _G.NamePlateDriverFrame
  local consts, opts = _G.NamePlateConstants, _G.NamePlateSetupOptions
  local cvar = Field(consts, "STYLE_CVAR")
  if type(driver) ~= "table" or type(cvar) ~= "string" then
    return nil
  end
  local style
  if type(C_CVar) == "table" then
    style = tonumber(Try(C_CVar.GetCVar, cvar))
  end
  local scale = Method(driver, "GetNamePlateScale", style)
  local width = Method(driver, "GetNamePlateWidth", style, scale)
  local inset = BlizzardNumber(opts, "insetWidth")
  if type(width) ~= "number" or not inset then
    return nil
  end
  return width - 2 * inset
end

-- LayBar anchors bar on uf's cast bar container like Blizzard does, widened for factor f with
-- the bar's own scale being scale x f. It returns false (nothing changed) when Blizzard's
-- layout cannot be known.
local function LayBar(uf, bar, scale, f)
  local cast = Field(uf, "CastBarsContainer")
  local spacing = BlizzardNumber(_G.NamePlateSetupOptions, "castBarToHealthBarSpacing")
  if type(cast) ~= "table" or not spacing then
    return false
  end
  local left, right, y = Core.BarOffsets(ContentWidth(), spacing, scale, f)
  if not left then
    return false
  end
  Method(bar, "ClearAllPoints")
  Method(bar, "SetPoint", "BOTTOMLEFT", cast, "TOPLEFT", left, y)
  Method(bar, "SetPoint", "BOTTOMRIGHT", cast, "TOPRIGHT", right, y)
  return true
end

-- RestoreBar gives the plate's health bar its original scale and, if we moved it, Blizzard's
-- layout back.
local function RestoreBar(uf)
  local rec = bars[uf]
  if not rec then
    return
  end
  bars[uf] = nil
  Method(rec.part, "SetScale", rec.scale)
  if rec.moved and not LayBar(rec.uf, rec.part, rec.scale, 1) then
    NoticeOnce("barlayout", "could not give a health bar Blizzard's layout back: /reload fixes it")
  end
end

-- ScaleBar makes the plate's health bar part f times Blizzard's size (no-op without SetScale).
local function ScaleBar(uf, part, f)
  if not part or type(Field(part, "SetScale")) ~= "function" then
    return
  end
  local rec = bars[uf]
  if rec and rec.part ~= part then
    RestoreBar(uf)
    rec = nil
  end
  if not rec then
    local orig = Method(part, "GetScale")
    rec = { part = part, uf = uf, scale = (type(orig) == "number" and orig > 0) and orig or 1 }
    bars[uf] = rec
  end
  Method(part, "SetScale", rec.scale * f)
  -- Only the HealthBarsContainer is laid out by Blizzard as above.
  if part == Field(uf, "HealthBarsContainer") and (f ~= 1 or rec.moved) then
    if LayBar(uf, part, rec.scale, f) then
      rec.moved = true
    else
      NoticeOnce("barwidth", "nameplate layout not found: health bar size changes the height only")
    end
  end
end

P.BarPart = BarPart
P.bars = bars
P.ContentWidth = ContentWidth
P.RestoreBar = RestoreBar
P.ScaleBar = ScaleBar
