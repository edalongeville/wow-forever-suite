-- The menus of the settings page that choose the spell of a click on the bars, and the gear on the
-- player's frame that opens that page.
local _, ns = ...
local L = ns.L
local Try = ns.Try

local Menus = {}
ns.Menus = Menus

-- What a click does, for the player: the spell, with its rank when an exact one was chosen, or
-- the game's own action.
function Menus.Text(click)
  local choice = ns.db.spells[click.key]
  if not choice then return L["NONE_" .. click.key:upper()] end
  local text = ns.Spells.Name(choice.id) or "?"
  local rank = choice.rank and Try(C_Spell.GetSpellSubtext, choice.id)
  if rank and rank ~= "" then text = text .. " (" .. rank .. ")" end
  return text
end

-- Adds to a menu the choices for a click: the game's own action, then the spells that can be cast
-- on an ally. A spell with several ranks opens a list of them. done(applied) is called after a
-- choice; applied is false when it waits for the end of combat.
function Menus.AddSpells(root, click, done)
  local function selected(data)
    local choice = ns.db.spells[click.key]
    if not data or not choice then return not data and not choice end
    if data.rank or choice.rank then return data.rank == choice.rank and data.id == choice.id end
    return ns.Spells.Name(data.id) == ns.Spells.Name(choice.id)
  end
  local function choose(data)
    ns.db.spells[click.key] = data and { id = data.id, rank = data.rank } or nil
    done(ns.Frames.Update())
  end

  -- no scroll mode: the game opens a spell's list of ranks over the scroll bar
  root:CreateRadio(L["NONE_" .. click.key:upper()], function() return selected(nil) end,
    function() choose(nil) end)
  for _, spell in ipairs(ns.Spells.Helpful()) do
    local best = { id = spell.id }
    if #spell.ranks < 2 then
      root:CreateRadio(spell.name, selected, choose, best)
    else
      local sub = root:CreateButton(spell.name)
      sub:CreateRadio(L.HIGHEST_RANK, selected, choose, best)
      for i = #spell.ranks, 1, -1 do
        local rank = spell.ranks[i]
        sub:CreateRadio(rank.text, selected, choose, { id = rank.id, rank = true })
      end
    end
  end
end

-- After a choice made on the unit frames: says it in chat when it waits for the end of combat.
function Menus.Done(applied)
  if not applied then ns.Print(L.AFTER_COMBAT) end
end

-- The gear on the player's frame, its centre at x, y from the frame's top left corner: opens
-- the settings page.
function Menus.CreateGear(unitFrame, x, y, size)
  local gear = CreateFrame("Button", nil, unitFrame)
  gear:SetSize(size, size)
  gear:SetPoint("CENTER", unitFrame, "TOPLEFT", x, y)
  gear:SetFrameLevel(unitFrame:GetFrameLevel() + 25)
  local icon = gear:CreateTexture(nil, "ARTWORK")
  icon:SetAtlas("questlog-icon-setting")
  icon:SetAllPoints(gear)
  icon:SetDesaturated(true)
  icon:SetVertexColor(1, 0.82, 0) -- the game's yellow
  local light = gear:CreateTexture(nil, "HIGHLIGHT")
  light:SetAtlas("questlog-icon-setting")
  light:SetBlendMode("ADD")
  light:SetAllPoints(gear)
  gear:SetScript("OnClick", function() ns.Options.Open() end)
  gear:SetScript("OnEnter", function()
    GameTooltip:SetOwner(gear, "ANCHOR_RIGHT")
    GameTooltip:SetText(L.OPTIONS)
    GameTooltip:Show()
  end)
  gear:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return gear
end
