-- Whether the character made an item: the game gives no creator in the bag data, only the
-- "<Made by Name>" line of the item's tooltip (the global string ITEM_CREATED_BY).
local _, ns = ...

local SCAN = "GFS_BagsScanTooltip"
local scan

local function Strip(text)
  return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end

-- Whether one of the tooltip lines is the "made by" line with this name. format: ITEM_CREATED_BY.
function ns.HasCreatorLine(lines, format, name)
  if type(format) ~= "string" or type(name) ~= "string" then return false end
  local wanted = Strip(format:format(name))
  for _, line in ipairs(lines) do
    if type(line) == "string" and Strip(line) == wanted then return true end
  end
  return false
end

-- The left texts of a bag item's tooltip: from C_TooltipInfo, else read off a hidden tooltip.
local function TooltipLines(bag, slot)
  local lines = {}
  if C_TooltipInfo and C_TooltipInfo.GetBagItem then
    local data = ns.Try(C_TooltipInfo.GetBagItem, bag, slot)
    for _, line in ipairs(data and data.lines or {}) do lines[#lines + 1] = line.leftText end
    return lines
  end
  scan = scan or ns.Try(CreateFrame, "GameTooltip", SCAN, nil, "GameTooltipTemplate")
  if not (scan and scan.SetBagItem) then return lines end
  scan:SetOwner(UIParent, "ANCHOR_NONE")
  scan:ClearLines()
  ns.Try(scan.SetBagItem, scan, bag, slot)
  for i = 1, scan:NumLines() do
    local text = _G[SCAN .. "TextLeft" .. i]
    lines[#lines + 1] = text and text:GetText()
  end
  return lines
end

function ns.CraftedByMe(bag, slot)
  return ns.HasCreatorLine(TooltipLines(bag, slot), ITEM_CREATED_BY, ns.Try(UnitName, "player"))
end
