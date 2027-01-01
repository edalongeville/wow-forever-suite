-- The button: the first offer, which a click or its key casts. A secure button, since it casts
-- spells: in combat an addon may neither change nor show it, so it goes away when a fight starts.
local _, ns = ...
local L = ns.L
local Try, Read, Book = ns.Try, ns.Read, ns.Book

local Prompt = {}
ns.Prompt = Prompt

local WIDTH, HEIGHT, ICON = 210, 44, 32
local HOME = { "CENTER", "CENTER", 0, -130 } -- until the player moves it
local BINDING = "CLICK GFS_BuffsButton:Key"
local NEXT = 10 -- seconds before a stranger is offered again: the cast may have failed (a wall, a step away)
-- The left button, and the key: a click of its own, so that Shift may be part of the player's key while
-- Shift + click only moves the button.
local CASTS = { "1", "-Key" }

_G["BINDING_NAME_" .. BINDING] = L.BINDING

local button, icon, title, line, count, key
local offer, armed -- the offer on the button, and what its click was last set to

function Prompt.Offer() return offer end
function Prompt.Built() return button ~= nil end

-- What a click does, as { type, spell or macro text, unit }.
local function cast(what)
  if what.macro then return "macro", what.macro end
  if what.pet then return "macro", "/cast " .. Book.Name(what.spell) end
  if what.stranger and what.unit ~= "target" then
    -- a nameplate cannot be given to a secure button: target them by name, and give the target back
    local name = ns.Others.FullName(what.unit)
    if not name then return nil end
    return "macro", "/target " .. name .. "\n/cast [help] " .. Book.MacroName(what.spell) .. "\n"
      .. (Read(UnitExists, "target") == true and "/targetlasttarget" or "/cleartarget")
  end
  -- by its name, the game casts the highest rank; by its ID, that rank
  local highest = Book.Rank(what.spell) == what.spell
  return "spell", highest and Book.Name(what.spell) or what.spell, what.unit
end

-- Out of combat only, like every change to a secure button.
local function arm(kind, value, unit)
  local signature = tostring(kind) .. "\1" .. tostring(value) .. "\1" .. tostring(unit)
  if signature == armed then return end
  armed = signature
  for _, suffix in ipairs(CASTS) do
    button:SetAttribute("*type" .. suffix, kind)
    button:SetAttribute("*spell" .. suffix, kind == "spell" and value or nil)
    button:SetAttribute("*macrotext" .. suffix, kind == "macro" and value or nil)
    button:SetAttribute("*unit" .. suffix, unit)
  end
end

-- The name of a unit, in its class's colour.
local function who(unit)
  if unit == "player" then return L.YOU end
  local name = Read(UnitName, unit) or L.SOMEONE
  local _, class = Read(UnitClass, unit)
  local color = unit ~= "pet" and class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
  return color and color.colorStr and "|c" .. color.colorStr .. name .. "|r" or name
end

local function reason(what)
  if what.item then return L.REASON_PET_FEED:format(Read(C_Item.GetItemNameByID, what.item) or "?") end
  return L["REASON_" .. what.reason]:format(who(what.unit))
end

local function writeTooltip()
  GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
  if offer then
    if not Try(function() GameTooltip:SetSpellByID(offer.spell) return true end) then
      GameTooltip:SetText(Book.Name(offer.spell) or "?")
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(L.TIP_CAST:format(who(offer.unit)), 1, 1, 1)
    GameTooltip:AddLine(L.TIP_LATER, 1, 1, 1)
  else
    GameTooltip:SetText(ns.TITLE)
  end
  GameTooltip:AddLine(L.TIP_MOVE, 1, 1, 1)
  GameTooltip:Show()
end

local function draw(more)
  icon:SetTexture(offer and (offer.item and Try(C_Item.GetItemIconByID, offer.item) or Book.Icon(offer.spell))
    or "Interface\\Icons\\Spell_Holy_MagicalSentry")
  title:SetText(offer and Book.Name(offer.spell) or ns.TITLE)
  line:SetText(offer and reason(offer) or L.EMPTY)
  count:SetText(more > 0 and "+" .. more or "")
  local bound = Try(GetBindingKey, BINDING)
  key:SetText(bound and (Try(GetBindingText, bound, true) or bound) or "")
  if GameTooltip:IsOwned(button) then writeTooltip() end
end

local function place()
  local at = ns.account.at or HOME
  button:ClearAllPoints()
  button:SetPoint(at[1], UIParent, at[2], at[3], at[4])
end

-- Also called when a fight starts: from then on the game would refuse it.
local function drop()
  if not button.moving then return end
  button.moving = false
  button:StopMovingOrSizing()
  local point, _, toPoint, x, y = button:GetPoint(1)
  if point then ns.account.at = { point, toPoint, x, y } end
end

local function clicked(_, mouse)
  local what = offer
  if not what or InCombatLockdown() then return end
  if mouse == "RightButton" then
    ns.Offers.PutOff(what)
    Prompt.Update()
  elseif what.pet then
    ns.Pet.Pressed(what.pet, what.item)
  elseif what.stranger and not (mouse == "LeftButton" and IsShiftKeyDown()) then
    ns.Offers.PutOff(what, NEXT)
    Prompt.Update()
  end
end

function Prompt.Build()
  button = CreateFrame("Button", "GFS_BuffsButton", UIParent, "SecureActionButtonTemplate")
  button:Hide()
  button:SetSize(WIDTH, HEIGHT)
  button:SetFrameStrata("MEDIUM")
  button:SetMovable(true)
  button:SetClampedToScreen(true)
  button:RegisterForClicks("AnyUp")
  button:SetAttribute("useOnKeyDown", false) -- cast on release, whatever the game's option says
  button:SetAttribute("shift-type1", "") -- the game's way to say: nothing
  button:SetScript("PostClick", clicked)
  button:SetScript("OnEnter", writeTooltip)
  button:SetScript("OnLeave", function() GameTooltip:Hide() end)
  -- by the mouse button and not by the game's drag events: with these, a click during which the mouse
  -- moves a little casts nothing
  button:HookScript("OnMouseDown", function(_, mouse)
    if mouse ~= "LeftButton" or not IsShiftKeyDown() or InCombatLockdown() then return end
    button.moving = true
    button:StartMoving()
  end)
  button:HookScript("OnMouseUp", drop)
  button:HookScript("OnHide", drop)

  local back = CreateFrame("Frame", nil, button, "BackdropTemplate")
  back:SetAllPoints(button)
  back:SetFrameLevel(button:GetFrameLevel())
  back:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 },
  })
  back:SetBackdropColor(0, 0, 0, 0.8)
  back:SetBackdropBorderColor(0.6, 0.6, 0.6)

  icon = back:CreateTexture(nil, "ARTWORK")
  icon:SetSize(ICON, ICON)
  icon:SetPoint("LEFT", back, "LEFT", 6, 0)
  local glow = button:CreateTexture(nil, "HIGHLIGHT")
  glow:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
  glow:SetBlendMode("ADD")
  glow:SetAllPoints(icon)

  local function text(template, x, y, width)
    local fs = back:CreateFontString(nil, "OVERLAY", template)
    fs:SetPoint("TOPLEFT", back, "TOPLEFT", x, y)
    fs:SetWidth(width)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    return fs
  end
  title = text("GameFontNormal", 44, -8, WIDTH - 76)
  line = text("GameFontHighlightSmall", 44, -24, WIDTH - 52)
  count = back:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  count:SetPoint("TOPRIGHT", back, "TOPRIGHT", -8, -8)
  key = back:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
  key:SetPoint("TOPRIGHT", icon, "TOPRIGHT", 0, -1)
  place()
end

-- Looks for what to suggest and puts it on the button. Nothing in combat.
function Prompt.Update()
  if not button or InCombatLockdown() then return end
  local list = ns.Offers.List()
  offer = list[1]
  if not offer then
    arm(nil)
    if ns.account.empty then draw(0) end
    button:SetShown(ns.account.empty)
    return
  end
  arm(cast(offer))
  draw(#list - 1)
  button:Show()
end

-- As a fight starts, just before the game locks the button: its key must not cast what was on it.
function Prompt.Clear()
  if not button then return end
  drop()
  offer = nil
  arm(nil)
  button:Hide()
end

function Prompt.ResetPlace()
  if InCombatLockdown() then return end
  ns.account.at = nil
  place()
end
