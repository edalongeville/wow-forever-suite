-- The lines of a quest item's tooltip: its quests, coloured by level, with their status, and a red
-- warning no one can miss when the item no longer serves any purpose.
local _, ns = ...
local L, Read, Try = ns.L, ns.Read, ns.Try

local Tooltip = {}
ns.Tooltip = Tooltip

local RED = "|cffff1a1a"
local MAX_LINES = 5
local GREY = { 0.6, 0.6, 0.6 }
local STATUS_COLOR = { active = { 1, 1, 1 }, ready = { 0.2, 1, 0.2 }, done = GREY, none = GREY }
local STATUS = { active = L.STATUS_ACTIVE, ready = L.STATUS_READY, done = L.STATUS_DONE, none = L.STATUS_NONE }

local function LevelColor(quest)
  local level = quest.level and quest.level > 0 and quest.level or quest.savedLevel
  local c = level and Try(GetQuestDifficultyColor, level)
  if c then return c.r, c.g, c.b end
  return 1, 0.82, 0
end

local function SetBorder(tooltip, r, g, b)
  local border = tooltip.NineSlice
  if border then Try(border.SetBorderColor, border, r, g, b, 1) end
end

local alarmed = {} -- [tooltip] = true while its border is red

-- The warning goes above the item's name, in the big font of the tooltip's first line.
local function Alarm(tooltip)
  local first = _G[(Try(tooltip.GetName, tooltip) or "") .. "TextLeft1"]
  local name = first and Read(first.GetText, first)
  if name and not name:find(RED, 1, true) then first:SetText(RED .. L.ITEM_USELESS .. "|r\n" .. name) end
  SetBorder(tooltip, 1, 0.1, 0.1)
  alarmed[tooltip] = true
end

local function Calm(tooltip)
  if not alarmed[tooltip] then return end
  alarmed[tooltip] = nil
  SetBorder(tooltip, 1, 1, 1)
end

function Tooltip.Add(tooltip, itemID)
  local quests, useless = ns.Items.Look(itemID)
  if #quests == 0 then return end
  for i = 1, math.min(#quests, MAX_LINES) do
    local q = quests[i]
    local text = (q.starts and L.ITEM_STARTS or L.ITEM_QUEST):format(q.title or ("#" .. q.id))
    local r, g, b = LevelColor(q)
    local s = STATUS_COLOR[q.status]
    tooltip:AddDoubleLine(text, STATUS[q.status], r, g, b, s[1], s[2], s[3])
  end
  -- "destroy it" only makes sense for an item the character has
  if useless and (Read(C_Item.GetItemCount, itemID) or 0) > 0 then Alarm(tooltip) end
  tooltip:Show() -- its size follows the new lines
end

function Tooltip.Hook()
  local kind = Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item
  if not kind or not TooltipDataProcessor then return end
  Try(TooltipDataProcessor.AddTooltipPostCall, kind, function(tooltip, data)
    if tooltip ~= GameTooltip and tooltip ~= _G.ItemRefTooltip then return end
    local id = ns.Plain(data and data.id)
    if id then Try(Tooltip.Add, tooltip, id) end
  end)
  for _, tooltip in ipairs({ GameTooltip, _G.ItemRefTooltip }) do
    tooltip:HookScript("OnTooltipCleared", Calm)
    tooltip:HookScript("OnHide", Calm)
  end
end
