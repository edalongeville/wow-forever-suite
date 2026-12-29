-- The recommendation on screen (Advice.lua): a soft glow around the recommended button (the dice or
-- the coin) of each roll window. The game's window is not touched: the glow is a separate frame laid
-- over the button that lets the mouse through. The reason is in the tooltip of the bar under the window.
local _, ns = ...
local L = ns.L

local GLOW_TEXTURE = "Interface\\Buttons\\UI-ActionButton-Border"
local COLORS = { need = { 0.2, 1, 0.2 }, greed = { 1, 0.82, 0 }, other = { 0.3, 0.7, 1 } }
local glows = {}  -- [roll window] = glow frame
ns.adviceTags = glows -- for the tests and /gfsroll windows
local RETRIES = 10

-- A button of the game's window, whatever the client names it.
local BUTTON_NAMES = {
  need = { "NeedButton", "RollButton" },
  greed = { "GreedButton" },
}
local BUTTON_HINTS = { need = { "need", "dice" }, greed = { "greed", "coin" } }

local function LooksLike(button, choice)
  local normal = ns.Try(function() return button:GetNormalTexture() end)
  if not normal then return false end
  local what = ""
  for _, get in ipairs({ normal.GetAtlas or false, normal.GetTexture or false }) do
    local name = ns.Try(get, normal)
    if type(name) == "string" then what = what .. name end
  end
  what = what:lower()
  for _, hint in ipairs(BUTTON_HINTS[choice]) do
    if what:find(hint, 1, true) then return true end
  end
  return false
end

local function FindButton(f, choice)
  for _, key in ipairs(BUTTON_NAMES[choice]) do
    local b = f[key]
    if type(b) == "table" and b.GetObjectType then return b end
    local name = f.GetName and f:GetName()
    if name and _G[name .. key] then return _G[name .. key] end
  end
  if f.buttons then -- our test windows
    for _, b in ipairs(f.buttons) do
      if b.choice == choice then return b end
    end
  end
  if f.GetChildren then
    for _, child in ipairs({ f:GetChildren() }) do
      if type(child) == "table" and child.GetObjectType and child:GetObjectType() == "Button"
        and LooksLike(child, choice) then
        return child
      end
    end
  end
  return nil
end

local function CreateGlow(f)
  local g = CreateFrame("Frame", nil, UIParent)
  g:SetFrameStrata("FULLSCREEN_DIALOG")
  g:SetFrameLevel(40)
  g:EnableMouse(false)
  g.tex = g:CreateTexture(nil, "OVERLAY")
  g.tex:SetTexture(GLOW_TEXTURE)
  g.tex:SetBlendMode("ADD")
  g.tex:SetAllPoints(g)
  g:SetScript("OnUpdate", function(self)
    self.tex:SetAlpha(0.55 + 0.35 * math.sin(GetTime() * 4))
  end)
  f:HookScript("OnHide", function() g:Hide() end)
  glows[f] = g
  return g
end

-- Shows the recommendation for link on roll window f.
function ns.ShowAdvice(f, link, tries)
  local g = glows[f]
  if not GFS_RollDB.settings.advice or not link then
    if g then g:Hide() end
    return
  end
  g = g or CreateGlow(f)
  g.link = link
  local a = ns.Advise(link)
  if not a then
    -- the game hasn't loaded the item yet: ask again shortly
    g:Hide()
    tries = (tries or 0) + 1
    if tries <= RETRIES then
      C_Timer.After(0.3, function()
        if g.link == link and f:IsShown() then ns.ShowAdvice(f, link, tries) end
      end)
    end
    return
  end
  g.advice = a
  local color = COLORS[a.other and "other" or a.choice] -- blue: Greed, but an upgrade for another spec
  g.tex:SetVertexColor(color[1], color[2], color[3])
  g:ClearAllPoints()
  local button = FindButton(f, a.choice)
  if button then
    local w, h = button:GetSize()
    g:SetSize((w or 32) * 1.9, (h or 32) * 1.9)
    g:SetPoint("CENTER", button, "CENTER", 0, 0)
  else
    -- no button found: where the game draws them on a 277 x 67 window
    local scale = (f:GetWidth() or 277) / 277
    g:SetSize(60 * scale, 60 * scale)
    g:SetPoint("CENTER", f, "TOPLEFT", 218 * scale, (a.choice == "need" and -23 or -50) * scale)
  end
  g:Show()
end

-- Adds the recommendation and its reason to a tooltip (the bar under roll window f).
function ns.AddAdviceToTooltip(f)
  local g = glows[f]
  if not (g and g.advice and g:IsShown()) then return end
  local a = g.advice
  GameTooltip:AddLine(" ")
  local c = COLORS[a.other and "other" or a.choice]
  GameTooltip:AddLine(L.ADV_TITLE .. " : " .. ns.STATE_LABEL[a.choice], c[1], c[2], c[3])
  GameTooltip:AddLine(a.reason, 1, 1, 1, true)
  for _, line in ipairs(a.lines) do GameTooltip:AddLine(line, 0.7, 0.7, 0.7, true) end
  local _, picked = ns.GetSpec()
  if not picked then GameTooltip:AddLine(L.ADV_PICK_SPEC, 1, 0.5, 0.25, true) end
end

function ns.RefreshAdvice()
  for f, g in pairs(glows) do
    if f:IsShown() and g.link then ns.ShowAdvice(f, g.link) end
  end
end

-- /gfsroll advice [item]: the working in the chat
function ns.PrintAdvice(link)
  if not link or link == "" then
    ns.Print(L.ADV_USAGE)
    return
  end
  local a = ns.Advise(link)
  if not a then
    ns.Print(L.ADV_LOADING)
    return
  end
  ns.Print(("%s: %s – %s"):format(link, ns.STATE_LABEL[a.choice], a.reason))
  for _, line in ipairs(a.lines) do ns.Print("  " .. line) end
end
