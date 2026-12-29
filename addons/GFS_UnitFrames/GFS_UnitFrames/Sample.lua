-- Fills a party's frame with an invented member, who has no unit: for the sample party (Preview.lua). What the
-- game draws on a real one is drawn here by the addon, at the same places.
local _, ns = ...
local Try, View, Art, Auras, PartyAuras = ns.Try, ns.View, ns.Art, ns.Auras, ns.PartyAuras
local Buttons, Dispel = ns.Buttons, ns.Dispel
local KINDS = PartyAuras.KINDS

local Sample = {}
ns.Sample = Sample

local function setView(view, who)
  local offline = who.offline == true
  view.life:SetMinMaxValues(0, 100)
  view.life:SetValue(who.life)
  if offline or not view.simple or not View.PaintByHealth(view.life, View.ColourAt(who.life / 100)) then
    View.Paint(view.life, offline and View.LIFE.offline or View.LIFE.ally)
  end
  View.WriteWord(view, offline and PLAYER_OFFLINE or nil)
  if not offline then view.percent:SetText(who.life .. "%") end
  if view.power then
    view.power:SetMinMaxValues(0, 100)
    view.power:SetValue(who.power)
    View.Paint(view.power, View.POWERS[who.kind])
    view.powerText:SetText(offline and "" or who.power .. "%")
  end
  local first = who.name:match("%S+")
  View.WriteName(view, offline, function(fs) fs:SetText(view.simple and first or who.name) end)
  if view.label then View.WriteLabel(view, function(fs) fs:SetText(first) end) end
  view.role:SetAtlas(View.ROLES[who.role])
  view.role:Show()
  view.leader:SetShown(who.leader == true and not view.simple)
  view.frame:SetAlpha(offline and View.FADED or 1)
  if view.portrait then Try(SetPortraitTexture, view.portrait.face, "player") end
  if view.threat then
    Art.Colour(view.threat, 1, 0, 0)
    Art.Show(view.threat, who.attacked == true and not view.simple)
  end
end

-- colour: { r, g, b } to light the button, and the frame's edge with it, or nil.
local function setDispel(overlay, colour)
  local round, known = overlay.dispel, Dispel.Known()
  Buttons.SetShown(round, known ~= nil, false)
  if not known then return end
  local texture = ns.Spells.Texture(known.left or known.right)
  round.idle:SetTexture(texture)
  local light = round.sample
  if colour and not light then
    light = CreateFrame("Frame", nil, round.back)
    light:SetAllPoints(round.back)
    light:SetFrameLevel(round.unitFrame:GetFrameLevel() + Buttons.LEVELS.container + 1)
    light.icon = Buttons.RoundIcon(light, round.size)
    local holder, disc, pulse = Dispel.Cover(round, light)
    light.disc = disc
    round.draw(light)
    holder:SetScript("OnShow", function() pulse:Play() end) -- the game stops a hidden frame's
    pulse:Play()
    round.sample = light
  end
  if light then light:SetShown(colour ~= nil) end
  if not colour then return end
  light.icon:SetTexture(texture)
  light.disc:SetVertexColor(unpack(colour))
  for _, edge in ipairs(overlay.edges) do Art.Colour(edge, unpack(colour)) end
end

-- state: the slot's first buff is "there" or "missing", or the choice is "unchosen".
local function setSlot(round, slot, state)
  Buttons.SetShown(round, slot ~= nil, false)
  if not slot then return end
  local texture = ns.Spells.Texture(ns.Buffs.Known(slot)[1].ids[1])
  round.idle:SetTexture(texture)
  round.idle:SetDesaturated(state ~= "there")
  round.idle:SetShown(state ~= "unchosen")
  ns.Blink.Set(round, state == "missing" and texture or state == "unchosen" and "?" or nil)
end

-- As PartyAuras.Create, with plain frames in place of the game's containers.
function Sample.CreateAuras(frame, bars)
  local function newRow(parent)
    local container = CreateFrame("Frame", nil, parent)
    container:SetFrameLevel(frame:GetFrameLevel() + 8)
    container:SetSize(1, 1)
    return { container = container, icons = {} }
  end
  local set = { frame = frame, over = false, newRow = newRow, main = newRow(frame) }
  set.others = newRow(set.main.container)
  set.others.container:Hide()
  PartyAuras.GoldLine(CreateFrame("Frame", nil, set.others.container), set.others.container)
  PartyAuras.Watch(set, bars)
  return set
end

-- Draws icons in a line of the row, from x, y. Returns where the next one would be.
local function draw(row, kind, textures, most, x, y)
  row.icons[kind] = row.icons[kind] or {}
  local icons, parent = row.icons[kind], row.container
  for i = 1, math.max(#textures, #icons) do
    local shown = i <= #textures and i <= most
    if shown and not icons[i] then
      local frame = CreateFrame("Frame", nil, parent)
      icons[i] = { frame = frame, icon = Auras.Picture(frame, kind) }
    end
    if icons[i] then icons[i].frame:SetShown(shown) end
    if shown then
      icons[i].icon:SetTexture(textures[i])
      icons[i].frame:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
      x = x + kind.size + kind.gap
    end
  end
  return x
end

local function under(kind) return -kind.size - ns.Layout.LINES end

-- auras: { buffs, debuffs, others }, lists of textures.
local function setAuras(set, place, auras)
  local debuffs, x = place.debuffs, 0
  if debuffs.x then
    draw(set.apart, KINDS.debuffs, auras.debuffs, debuffs.most, 0, 0)
    draw(set.main, KINDS.debuffs, {}, 0, 0, 0) -- those of another layout
  else
    x = draw(set.main, KINDS.debuffs, auras.debuffs, debuffs.most, 0, debuffs.newLine and under(KINDS.mine) or 0)
  end
  local last = draw(set.main, KINDS.mine, auras.buffs, place.buffs.most, debuffs.newLine and 0 or x, 0)
  set.others.container:SetPoint("TOPLEFT", set.main.container, "TOPLEFT",
    math.max(x, last) - KINDS.mine.gap + PartyAuras.AFTER, -2)
  draw(set.others, KINDS.others, auras.others, KINDS.others.most, 0, 0)
  if not place.detail then return end
  local all = {}
  for _, list in ipairs({ auras.buffs, auras.others }) do
    for _, texture in ipairs(list) do all[#all + 1] = texture end
  end
  draw(set.detail, KINDS.all, all, PartyAuras.PER_LINE, 0, 0)
  draw(set.detail, KINDS.allDebuffs, auras.debuffs, PartyAuras.PER_LINE, 0, #all > 0 and under(KINDS.all) or 0)
end

-- overlay: from Member.Create, in its place. who: { name, role, life and power in %, kind = of power, leader,
-- attacked, offline, slots = a state each, buffs, others, debuffs = textures, colour = of the dispel button's
-- light or nil }. Out of combat only.
function Sample.Fill(overlay, who)
  setView(overlay.view, who)
  setDispel(overlay, who.colour)
  local slots = ns.Buffs.Slots()
  for i, round in ipairs(overlay.buffs) do setSlot(round, slots[i], who.slots[i]) end
  if overlay.focus then
    local id = ns.Focus.Known()
    Buttons.SetShown(overlay.focus, id ~= nil, false)
    if id then
      overlay.focus.idle:SetTexture(ns.Spells.Texture(id))
      ns.Blink.Set(overlay.focus, ns.Spells.Texture(id))
    end
  end
  if overlay.auras then setAuras(overlay.auras, overlay.place, who) end
end
