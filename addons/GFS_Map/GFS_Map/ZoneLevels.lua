-- The region's level range beside its name, which the game shows at the top of the world map under
-- the mouse. Nothing of the game's is written: our own text hangs on the right of its name.
local _, ns = ...

local YELLOW = { r = 1, g = 0.82, b = 0 }

-- [region's name in the client's language] = { lowest, highest }; filled when the map is hooked.
local byName = {}

-- As the game colours a range where it has one: yellow inside it, else by how far the character is
-- (two levels off the top, so that a range just outgrown is not yellow).
local function Color(range, level)
  local color
  if type(level) ~= "number" or (level >= range[1] and level <= range[2]) then
    color = QuestDifficultyColors and QuestDifficultyColors.difficult
  else
    color = ns.Try(GetQuestDifficultyColor, level < range[1] and range[1] or range[2] - 2)
  end
  return color or YELLOW
end

-- The game's label: the frame of the one data provider of the map that has such a Label.
local function FindLabel()
  local providers = WorldMapFrame and WorldMapFrame.dataProviders
  if type(providers) ~= "table" then return nil end
  for provider in pairs(providers) do
    local label = type(provider) == "table" and provider.Label
    if type(label) == "table" and label.Name and label.EvaluateLabels then return label end
  end
end

local hooked = false
function ns.HookZoneLevels()
  if hooked or not hooksecurefunc then return end
  local label = FindLabel()
  if not label then return end
  hooked = true

  for id, range in pairs(ns.ZONE_LEVELS) do
    local info = ns.Try(C_Map.GetMapInfo, id)
    if type(info) == "table" and info.name then byName[info.name] = range end
  end

  local frame = CreateFrame("Frame", nil, label)
  frame:SetAllPoints()
  local text = frame:CreateFontString(nil, "OVERLAY", "WorldMapTextFont")
  text:SetPoint("LEFT", label.Name, "RIGHT", 12, 0)
  ns.zoneLevelText = text

  -- The game writes the name again at every frame while the mouse is on the map: work only when it
  -- changes. A name that already holds a range (should the game get them) is not in byName.
  local last
  hooksecurefunc(label.Name, "SetText", function(_, name)
    if name == last then return end
    last = name
    local range = name and byName[name]
    if not range then
      text:SetText("")
      return
    end
    local color = Color(range, ns.Try(UnitLevel, "player"))
    text:SetText(("(%d-%d)"):format(range[1], range[2]))
    text:SetTextColor(color.r, color.g, color.b)
  end)
end
