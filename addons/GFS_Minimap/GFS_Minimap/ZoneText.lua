-- The two lines of the bar: the region in white and the place in the game's territory colour.
local _, ns = ...
local G, Read = ns.Geometry, ns.Read

local ZoneText = {}
ns.ZoneText = ZoneText

-- What to write. fits(text): whether it holds on one line.
-- Returns the first line (or nil) and the place; without a first line the place has both lines.
function ZoneText.Lines(region, place, fits)
  if not place or place == "" then return nil, region or "" end
  if not region or region == "" or region == place or not fits(place) then return nil, place end
  return region, place
end

local top, bottom, whole

function ZoneText.Build(button)
  local function line(point, y, lines)
    local fs = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint(point, button, point, 0, y)
    fs:SetJustifyH("CENTER")
    fs:SetMaxLines(lines)
    return fs
  end
  top, bottom, whole = line("TOP", -5, 1), line("BOTTOM", 6, 1), line("CENTER", 0, 2)
  MinimapZoneText:SetAlpha(0) -- the game keeps filling it, and its colour is read from it
  hooksecurefunc("Minimap_Update", ZoneText.Update)
end

function ZoneText.SetWidth(width)
  for _, fs in ipairs({ top, bottom, whole }) do fs:SetWidth(width) end
end

function ZoneText.Update()
  local width = Read(whole.GetWidth, whole) or G.BAR_WIDTH - 2 * G.TEXT_PADDING
  local region, place = ZoneText.Lines(Read(GetZoneText), Read(GetMinimapZoneText), function(text)
    whole:SetText(text)
    return (Read(whole.GetUnboundedStringWidth, whole) or 0) <= width
  end)
  local r, g, b = MinimapZoneText:GetTextColor()
  top:SetText(region or "")
  bottom:SetText(region and place or "")
  whole:SetText(region and "" or place)
  top:SetTextColor(1, 1, 1)
  bottom:SetTextColor(r, g, b)
  whole:SetTextColor(r, g, b)
end
