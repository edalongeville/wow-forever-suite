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

-- The game's fonts, 10, 14 and 12 pixels high: the place stands out from the region.
local REGION, PLACE = "GameFontHighlightSmall", "GameFontHighlightMedium"
local PLACE_WRAPPED = "GameFontHighlight" -- two lines of PLACE would touch the bar's border

function ZoneText.Build(button)
  local function line(font, point, y, lines)
    local fs = button:CreateFontString(nil, "OVERLAY", font)
    fs:SetPoint(point, button, point, 0, y)
    fs:SetJustifyH("CENTER")
    fs:SetMaxLines(lines)
    return fs
  end
  top = line(REGION, "TOP", -4, 1)
  bottom = line(PLACE, "BOTTOM", 4, 1)
  whole = line(PLACE, "CENTER", 0, 2)
  MinimapZoneText:SetAlpha(0) -- the game keeps filling it, and its colour is read from it
  hooksecurefunc("Minimap_Update", ZoneText.Update)
end

function ZoneText.SetWidth(width)
  for _, fs in ipairs({ top, bottom, whole }) do fs:SetWidth(width) end
end

function ZoneText.Update()
  local width = Read(whole.GetWidth, whole) or G.BAR_WIDTH - 2 * G.TEXT_PADDING
  local function fits(text)
    bottom:SetText(text)
    return (Read(bottom.GetUnboundedStringWidth, bottom) or 0) <= width
  end
  local region, place = ZoneText.Lines(Read(GetZoneText), Read(GetMinimapZoneText), fits)
  if not region then whole:SetFontObject(fits(place) and PLACE or PLACE_WRAPPED) end
  local r, g, b = MinimapZoneText:GetTextColor()
  top:SetText(region or "")
  bottom:SetText(region and place or "")
  whole:SetText(region and "" or place)
  top:SetTextColor(1, 1, 1)
  bottom:SetTextColor(r, g, b)
  whole:SetTextColor(r, g, b)
end
