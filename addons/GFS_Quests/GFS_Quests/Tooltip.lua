-- The lines of a quest item's tooltip: its quests, coloured by level, with their status, and a
-- note when the item may no longer serve any purpose.
local _, ns = ...
local L, Read, Try = ns.L, ns.Read, ns.Try

local Tooltip = {}
ns.Tooltip = Tooltip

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
  -- "maybe": the data may lack a quest that asks for it (SPEC.md). Only for an item the character has.
  if useless and (Read(C_Item.GetItemCount, itemID) or 0) > 0 then tooltip:AddLine(L.ITEM_USELESS, 1, 0.6, 0.2) end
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
end
