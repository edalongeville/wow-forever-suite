-- What the player's characters own, shown in the game's tooltips: item counts under every item,
-- gold when the mouse is over the money bar.
local _, ns = ...
local L, Try, Plain = ns.L, ns.Try, ns.Plain
local Characters = ns.Characters

local Owners = {}
ns.Owners = Owners

local function Icon(texture)
  return "|T" .. texture .. ":14:14:0:0:64:64:5:59:5:59|t" -- without the icon's border
end
local PLACE_ICON = {
  bags = Icon("Interface\\Icons\\INV_Misc_Bag_08"),
  equipped = Icon("Interface\\Icons\\INV_Chest_Cloth_17"),
  bank = Icon("Interface\\Icons\\INV_SideTab_Bank_c60"),
  mail = Icon("Interface\\Icons\\INV_Letter_15"),
  auctions = Icon("Interface\\Icons\\INV_Misc_Coin_01"),
}
local GUILD_ICON = Icon("Interface\\Icons\\INV_Shirt_GuildTabard_01")
local CHECK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:12:12|t "

local function RaceIcon(char)
  if type(char.race) ~= "string" or type(GetRaceAtlas) ~= "function" then return "" end
  local atlas = Try(GetRaceAtlas, char.race:lower(), char.sex == 3 and "female" or "male")
  if not atlas or not Try(C_Texture and C_Texture.GetAtlasInfo, atlas) then return "" end
  return "|A:" .. atlas .. ":16:16|a "
end

-- "[race] [check] Name", in the class colour, the check mark on the logged-in character.
function Owners.Name(entry)
  local char = entry.char
  local color = char.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[char.class]
  local name = char.name or "?"
  if color and color.colorStr then name = "|c" .. color.colorStr .. name .. "|r" end
  return RaceIcon(char) .. (entry.current and CHECK or "") .. name
end

-- "[bag] 8", or "12 ([bag] 8  [bank] 4)" when the item is in several places.
function Owners.Counts(entry)
  local parts = {}
  for i, p in ipairs(entry.places) do parts[i] = PLACE_ICON[p.place] .. " " .. p.count end
  local text = table.concat(parts, "  ")
  if #parts > 1 then text = entry.count .. " (" .. text .. ")" end
  return text
end

function Owners.AddItemLines(tooltip, itemID)
  if not ns.db.settings.tooltips then return end
  local owners, total = Characters.Owners(ns.db.characters, itemID, ns.guid, ns.Time())
  local banks = Characters.GuildBanks(ns.db.characters, ns.db.guilds, itemID, ns.guid)
  if #owners == 0 and #banks == 0 then return end
  tooltip:AddLine(" ")
  for _, entry in ipairs(owners) do
    tooltip:AddDoubleLine(Owners.Name(entry), Owners.Counts(entry), 1, 1, 1, 1, 1, 1)
  end
  if #owners > 1 then tooltip:AddDoubleLine(L["Total"], total, 1, 0.82, 0, 1, 1, 1) end
  -- the guild's items are not only the player's: below the total, never in it
  for _, bank in ipairs(banks) do
    local name, count = L["Guild bank: %s"]:format(bank.name), GUILD_ICON .. " " .. bank.count
    tooltip:AddDoubleLine(name, count, 0.25, 1, 0.25, 1, 1, 1)
  end
end

-- Under the item of the main tooltip and of a clicked chat link; not in the comparison tooltips.
function Owners.HookTooltips()
  local itemType = Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item
  if not itemType or not TooltipDataProcessor then return end
  Try(TooltipDataProcessor.AddTooltipPostCall, itemType, function(tooltip, data)
    if tooltip ~= GameTooltip and tooltip ~= _G.ItemRefTooltip then return end
    local id = Plain(data and data.id)
    if id then Try(Owners.AddItemLines, tooltip, id) end
  end)
end

-- The money bar's tooltip: the gold of each character, by name, and the total.
function Owners.ShowGold(frame)
  local list = Characters.List(ns.db.characters, ns.guid)
  local total = 0
  GameTooltip:SetOwner(frame, "ANCHOR_TOPRIGHT")
  GameTooltip:SetText(L["Gold of your characters"])
  for _, entry in ipairs(list) do
    local money = entry.char.money
    if money then
      total = total + money
      GameTooltip:AddDoubleLine(Owners.Name(entry), ns.Money.Format(money), 1, 1, 1, 1, 1, 1)
    end
  end
  if #list > 1 then GameTooltip:AddDoubleLine(L["Total"], ns.Money.Format(total), 1, 0.82, 0, 1, 1, 1) end
  GameTooltip:Show()
end
