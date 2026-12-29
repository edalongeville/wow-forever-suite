-- Compact mode.

local _, ns = ...
local Core = ns.Core
local P = ns.Plate

local BarPart, chevrons, DriveAlpha, Factor, Field = P.BarPart, P.chevrons, P.DriveAlpha, P.Factor, P.Field
local FindName, FullHealthAlpha, HealthAlpha = P.FindName, P.FullHealthAlpha, P.HealthAlpha
local HideFullName, iconCaches, labels, marks = P.HideFullName, P.iconCaches, P.labels, P.marks
local Method, QuestMarks, RaidIcon, ReadColor = P.Method, P.QuestMarks, P.RaidIcon, P.ReadColor
local RestoreBar, Results, SafeCall, ScaleBar = P.RestoreBar, P.Results, P.SafeCall, P.ScaleBar
local ShowFullName, singles, unitAPI = P.ShowFullName, P.singles, P.unitAPI

-- ---------------------------------------------------------------------------------------
-- Compact mode: name only on friendly non-member players
--
-- There is no per-plate "show only the name" setter, so the parts of the plate are faded out
-- with SetAlpha(0) (the game calls Show() on them all the time). Nothing is ever hidden on the
-- plate itself, on UnitFrame, on the name FontString or its ancestors, or on our chevron.

-- MAX_DEPTH bounds the walk from the name FontString up to UnitFrame.
local MAX_DEPTH = 10

-- hidden: plate -> { set = part -> true, list = { parts in order }, drive = part -> true (the
-- health bar parts driven by the health curve's alpha, a subset of set), curve = the curve
-- answered, hurt = the fallback's answer, unit } while the plate is in compact mode; absent
-- otherwise (so "hidden[plate] ~= nil" means "compact").
local hidden = setmetatable({}, { __mode = "k" })
-- owners: part -> the plate whose record holds it (for the OnShow hook).
local owners = setmetatable({}, { __mode = "k" })
-- hooked: frame -> true once its OnShow is hooked (never hooked twice).
local hooked = setmetatable({}, { __mode = "k" })

-- FollowBar makes the compact plate's own name follow its health bar. Nameplate regions cannot be
-- measured and, with the health curve, whether the bar is shown cannot be read (its alpha may be
-- secret), so every text it switches is drawn beforehand and only alphas change: with the curve
-- they get the bar's alpha or FullHealthAlpha, both possibly secret, applied, never compared.
--
-- Friendly NPCs (ShowFullName's low copy, rec.low): the name and subtitle (and service icon) are shown
-- either above the health bar, where Blizzard puts its name (rec.text, rec.sub, iconCaches.high),
-- or in the faded bar's place (rec.lowtext, rec.lowsub, iconCaches.low): low while the bar is
-- hidden, high while it is shown, so the name never covers the bar. With the curve the high copy
-- gets the bar's alpha and the low copy FullHealthAlpha. In doubt (an alpha that cannot be
-- applied) the name stays above the bar. NPCs always keep "(level)" (keepLevel).
--
-- Other compact plates: the "(level)" after the name (Core.LevelSuffix; nothing to do when
-- ShowFullName drew no level there): Blizzard's bar shows the level beside it, so the suffix goes
-- while the bar is shown and comes back at full health. With the curve, the name with the level
-- gets FullHealthAlpha and the name alone (rec.short) the bar's alpha; if either cannot be
-- applied, the suffix stays (name with the level at 1, the name alone at 0). Without the curve,
-- the text is chosen from hurt. Only our own FontStrings are touched, never Blizzard's name.
local function FollowBar(uf, unit, curve, alpha, barDriven, hurt)
  local rec = labels[uf]
  local mode = Core.LevelSuffix(curve and true or false, barDriven, hurt)
  if rec and rec.low and rec.lowtext then
    local high, low = { rec.text }, { rec.lowtext }
    if rec.sub then
      high[#high + 1] = rec.sub
    end
    if rec.lowsub then
      low[#low + 1] = rec.lowsub
    end
    if iconCaches.high[uf] then
      high[#high + 1] = iconCaches.high[uf]
    end
    if iconCaches.low[uf] then
      low[#low + 1] = iconCaches.low[uf]
    end
    if mode == "curve" then
      local ok, full = FullHealthAlpha(unit)
      local done = ok
      if ok then
        for _, part in ipairs(high) do
          done = DriveAlpha(part, alpha) and done
        end
        for _, part in ipairs(low) do
          done = DriveAlpha(part, full) and done
        end
      end
      if done then
        rec.place = "curve"
        return
      end
      mode = "hide"
    end
    -- "hide": the bar is known shown, so the name goes above it.
    local up = mode == "hide"
    for _, part in ipairs(high) do
      Method(part, "SetAlpha", up and 1 or 0)
    end
    for _, part in ipairs(low) do
      Method(part, "SetAlpha", up and 0 or 1)
    end
    rec.place = up and "high" or "low"
    return
  end
  if not rec or not rec.full or not rec.short or rec.keepLevel then
    -- Friendly NPCs (keepLevel) always show "<name> (<level>)", as ShowFullName drew it.
    return
  end
  if mode == "curve" then
    local ok, full = FullHealthAlpha(unit)
    rec.text:SetText(rec.full)
    if ok and DriveAlpha(rec.text, full) and DriveAlpha(rec.short, alpha) then
      return
    end
    mode = "show"
  end
  rec.text:SetText(mode == "hide" and rec.plain or rec.full)
  Method(rec.text, "SetAlpha", 1)
  Method(rec.short, "SetAlpha", 0)
end

-- HealthBarParts returns UnitFrame's health bar parts (HealthBarsContainer, healthBar), the
-- ones compact mode shows while the unit is hurt; with levelBox, the game's level beside the
-- bar too (LevelFrame, PlayerLevelDiffFrame), which the name's "(level)" suffix then replaces.
local function HealthBarParts(uf, levelBox, raid)
  local out = {}
  local keys = { "HealthBarsContainer", "healthBar" }
  if levelBox then
    keys[3], keys[4] = "LevelFrame", "PlayerLevelDiffFrame"
  end
  -- Blizzard's raid target icon beside the bar comes and goes with it, when ours takes over
  -- without the bar (RaidIcon.Place).
  if raid then
    keys[#keys + 1] = "RaidTargetFrame"
  end
  for _, key in ipairs(keys) do
    local part = Field(uf, key)
    if type(part) == "table" then
      out[#out + 1] = part
    end
  end
  return out
end

-- CompactParts returns the parts compact mode hides on a plate: for each ancestor of the name
-- FontString up to UnitFrame, its other child frames and regions, except the health bar when
-- showHealth (the unit is hurt). nil when there is no name, or the name is not inside
-- UnitFrame (then nothing is hidden).
local function CompactParts(uf, showHealth, levelBox, raid)
  local fs = FindName(uf)
  if not fs then
    return nil
  end
  local keep = { [fs] = true }
  if showHealth then
    for _, part in ipairs(HealthBarParts(uf, levelBox, raid)) do
      keep[part] = true
    end
  end
  -- Without an icon of ours to replace it, Blizzard's stays whatever the bar does.
  local blizzard = Field(uf, "RaidTargetFrame")
  if not raid and blizzard then
    keep[blizzard] = true
  end
  local chain = {}
  local node = fs
  for _ = 1, MAX_DEPTH do
    local parent = Method(node, "GetParent")
    if type(parent) ~= "table" then
      return nil
    end
    chain[#chain + 1] = parent
    keep[parent] = true
    if parent == uf then
      break
    end
    node = parent
  end
  if chain[#chain] ~= uf then
    return nil
  end
  for _, cache in ipairs({ chevrons, singles, iconCaches.high, iconCaches.low, QuestMarks.frames, RaidIcon.high,
    iconCaches.focus }) do
    if cache[uf] then
      keep[cache[uf]] = true
    end
  end
  if labels[uf] then
    keep[labels[uf].frame] = true
  end
  local parts = {}
  for _, ancestor in ipairs(chain) do
    for _, getter in ipairs({ "GetChildren", "GetRegions" }) do
      local list = Results(ancestor, getter)
      if list then
        for i = 1, list.n do
          local part = list[i]
          if type(part) == "table" and not keep[part] then
            keep[part] = true
            parts[#parts + 1] = part
          end
        end
      end
    end
  end
  return parts
end

-- OnPartShown fades a part out again when the game shows it, only while its plate is still
-- in compact mode; a health bar part driven by the health curve gets the curve's alpha again.
local function OnPartShown(part)
  local uf = owners[part]
  local rec = uf and hidden[uf]
  if not rec or not rec.set[part] then
    return
  end
  if rec.drive[part] then
    local ok, alpha = HealthAlpha(rec.unit)
    if ok then
      DriveAlpha(part, alpha)
      return
    end
  end
  Method(part, "SetAlpha", 0)
end

local function HookPart(part)
  if hooked[part] or type(Field(part, "HookScript")) ~= "function" then
    return
  end
  local ok = Results(part, "HookScript", "OnShow", function(self)
    SafeCall("OnShow hook", OnPartShown, self)
  end)
  if ok then
    hooked[part] = true
  end
end

-- Uncompact gives every part this addon faded on the plate its alpha back and forgets them.
local function Uncompact(uf)
  local rec = hidden[uf]
  if not rec then
    return
  end
  if not marks[uf] then
    HideFullName(uf)
    RestoreBar(uf)
  end
  RaidIcon.Hide(uf)
  if rec.light then
    Method(uf, "SetAlpha", 1)
  end
  hidden[uf] = nil
  for _, part in ipairs(rec.list) do
    owners[part] = nil
    Method(part, "SetAlpha", 1)
  end
end

-- Compact fades out every part of the plate but the name, and the health bar while unit is
-- hurt (again on each call, so parts that appeared since, or whose alpha the game reset, are
-- caught; a part no longer to hide, e.g. the health bar once hurt, gets its alpha back).
-- The health bar's alpha comes from the health curve when the client has it (HealthAlpha: the
-- alpha may be secret, so it is applied, never compared); else from Core.HealthMissing (the
-- readable-health fallback: an unknown health keeps the plate name-only).
-- Without a usable name, the plate keeps its default look.
-- A friend's plate is marked (Mark, friend colour and chevron) before it is compacted: its name
-- is then already ours, and stays so (the plate keeps the friend look) when compact cannot
-- apply. level is the level shown after the name of an unmarked plate (see Level), or nil; on
-- any compact plate, FollowBar then drops the suffix while the health bar is shown. bar is the
-- health bar's size (default otherbarsize, the friendlies'; service NPCs keep Blizzard's).
-- subtitle is the second line of an unmarked plate's name (a player's "<guild>"), or nil. light
-- (the opacity of Core.CapitalAlpha, or nil) never shows the health bar, draws the name at
-- CAPITAL_NAME_SIZE and gives the whole UnitFrame that opacity (0: hidden).
local function Compact(uf, unit, level, bar, subtitle, light)
  local curve, alpha, hurt = false, nil, false
  if not light then
    curve, alpha = HealthAlpha(unit)
    hurt = not curve and Core.HealthMissing(unitAPI, unit)
  end
  local marked = marks[uf] ~= nil
  -- The full name first, so its frame exists when the parts to fade are listed (it is kept).
  local fs = FindName(uf)
  if fs and not marked then
    local c = ReadColor(fs)
    local shown
    if c then
      local size = light and Core.CAPITAL_NAME_SIZE or Factor("othersize")
      shown = ShowFullName(uf, fs, size, c[1], c[2], c[3], Core.NAME_GAP, level, subtitle)
    else
      HideFullName(uf)
    end
    RaidIcon.anchors[uf] = { high = shown or fs }
  end
  -- Before the parts are listed: our icons are kept out of the fade.
  local raid = RaidIcon.Place(uf, unit)
  -- Players only: a friendly NPC's name always carries its level.
  local levelBox = not (labels[uf] and labels[uf].keepLevel)
  local parts = CompactParts(uf, hurt, levelBox, raid)
  if not parts then
    RaidIcon.Hide(uf)
    Uncompact(uf)
    if marked then
      RestoreBar(uf)
    else
      HideFullName(uf)
    end
    return
  end
  ScaleBar(uf, BarPart(uf), bar or Factor("otherbarsize"))
  local rec = hidden[uf]
  if not rec then
    rec = { set = {}, list = {}, drive = {} }
    hidden[uf] = rec
  end
  rec.hurt, rec.curve, rec.unit = hurt, curve, unit
  rec.bar = bar -- kept for OnHealth's refresh
  if light then
    Method(uf, "SetAlpha", light)
  elseif rec.light then
    Method(uf, "SetAlpha", 1)
  end
  rec.light = light or nil
  -- With the curve, the health bar parts compact would hide are driven by its alpha instead.
  local drive = {}
  if curve then
    for _, part in ipairs(HealthBarParts(uf, levelBox, raid)) do
      drive[part] = true
    end
  end
  local wanted = {}
  for _, part in ipairs(parts) do
    wanted[part] = true
  end
  local list = {}
  for _, part in ipairs(rec.list) do
    if wanted[part] then
      list[#list + 1] = part
    else
      rec.set[part], owners[part] = nil, nil
      Method(part, "SetAlpha", 1)
    end
  end
  rec.list = list
  rec.drive = {}
  -- barDriven: the curve's alpha reached every health bar part it was given (at least one), so
  -- the bar is shown exactly while hurt (FollowBar).
  local driven, barDriven = false, curve and true or false
  for _, part in ipairs(parts) do
    if not rec.set[part] then
      rec.set[part] = true
      rec.list[#rec.list + 1] = part
      owners[part] = uf
      HookPart(part)
    end
    if drive[part] then
      rec.drive[part] = true
      driven = true
      if not DriveAlpha(part, alpha) then
        barDriven = false
      end
    else
      Method(part, "SetAlpha", 0)
    end
  end
  FollowBar(uf, unit, curve, alpha, barDriven and driven, hurt)
  RaidIcon.Follow(uf, unit, curve, barDriven and driven, hurt)
end

P.MAX_DEPTH = MAX_DEPTH
P.Compact = Compact
P.CompactParts = CompactParts
P.FollowBar = FollowBar
P.HealthBarParts = HealthBarParts
P.hidden = hidden
P.Uncompact = Uncompact
