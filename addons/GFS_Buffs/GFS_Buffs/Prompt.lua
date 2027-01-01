-- The button: the first offer, which a click or its key casts. A secure button, since it casts
-- spells: in combat an addon may neither change nor show it, so it goes away when a fight starts.
local _, ns = ...
local L = ns.L
local Try, Read, Book = ns.Try, ns.Read, ns.Book

local Prompt = {}
ns.Prompt = Prompt

local WIDTH, HEIGHT, ICON = 230, 46, 30
local TABS, GAP = 24, 6 -- above the chat: its tabs, then a little room
local HOME = { "CENTER", "CENTER", 0, -130 } -- while there is no chat window to be above
local GOLD, GREY = { 1, 0.78, 0.2 }, { 0.5, 0.5, 0.5 } -- the frame, when a click casts and when it does not
local SMALLEST = 0.7 -- how far a text shrinks to fit, before the game cuts it
local BINDING = "CLICK GFS_BuffsButton:Key"
local NEXT = 10 -- seconds before a stranger is offered again: the cast may have failed (a wall, a step away)
-- The left button, and the key: a click of its own, so that Shift may be part of the player's key while
-- Shift + click only moves the button.
local CASTS = { "1", "-Key" }

_G["BINDING_NAME_" .. BINDING] = L.BINDING

local button, back, icon, title, line, count, key, hover
local content -- what moves when the button is pressed
local titleWidth, lineWidth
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

-- The first name and surname of a unit, in its class's colour.
local function who(unit, byName)
  if unit == "player" and not byName then return L.YOU end
  local name, surname = Read(UnitName, unit)
  name = name or L.SOMEONE
  if surname and surname ~= "" then name = name .. " " .. surname end
  local _, class = Read(UnitClass, unit)
  local color = unit ~= "pet" and class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
  return color and color.colorStr and "|c" .. color.colorStr .. name .. "|r" or name
end

-- The first line: whose buff it is, the player's own name included.
local function whose(what)
  if what.pet then return Read(UnitName, "pet") or L.PET end
  return who(what.unit, true)
end

-- The second: the spell, or the pet's food.
local function spellLine(what)
  if what.item then return L.FEED:format(Read(C_Item.GetItemNameByID, what.item) or "?") end
  return Book.Name(what.spell)
end

-- Smaller until it fits.
local function write(fs, text, room)
  fs:SetText(text)
  Try(fs.SetTextScale, fs, 1)
  local width = Read(fs.GetUnboundedStringWidth, fs) or 0
  if width > room then Try(fs.SetTextScale, fs, math.max(SMALLEST, room / width)) end
end

local function writeTooltip()
  GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
  if offer then
    if not Try(function() GameTooltip:SetSpellByID(offer.spell) return true end) then
      GameTooltip:SetText(Book.Name(offer.spell) or "?")
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(L["REASON_" .. offer.reason]:format(who(offer.unit)))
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
    or ns.ICON)
  Try(icon.SetDesaturated, icon, offer == nil)
  write(title, offer and whose(offer) or ns.TITLE, titleWidth)
  write(line, offer and spellLine(offer) or L.EMPTY, lineWidth)
  back:SetBackdropBorderColor(unpack(offer and GOLD or GREY))
  count:SetText(more > 0 and "+" .. more or "")
  local bound = Try(GetBindingKey, BINDING)
  key:SetText(bound and (Try(GetBindingText, bound, true) or bound) or "")
  if GameTooltip:IsOwned(button) then writeTooltip() end
end

-- Above the chat's tabs, as numbers: anchored to the chat, this button would make the game lock it too
-- in combat, for the button casts spells.
local function aboveChat()
  local chat, tab = _G.ChatFrame1, _G.ChatFrame1Tab
  local left, top = chat and Read(chat.GetLeft, chat), chat and Read(chat.GetTop, chat)
  if not left or not top then return HOME end
  local scale = (Read(chat.GetEffectiveScale, chat) or 1) / (Read(UIParent.GetEffectiveScale, UIParent) or 1)
  local above = (top + TABS) * scale
  local tabTop = tab and Read(tab.GetTop, tab)
  if tabTop then
    above = math.max(above, tabTop * (Read(tab.GetEffectiveScale, tab) or 1)
      / (Read(UIParent.GetEffectiveScale, UIParent) or 1))
  end
  return { "BOTTOMLEFT", "BOTTOMLEFT", math.floor(left * scale + 0.5), math.floor(above + GAP + 0.5) }
end

-- Where the player put it, else above the chat, which it follows.
local placed
local function place()
  if button.moving then return end
  local at = ns.account.at or aboveChat()
  local signature = table.concat(at, " ")
  if signature == placed then return end
  placed = signature
  button:ClearAllPoints()
  button:SetPoint(at[1], UIParent, at[2], at[3], at[4])
end

-- Also called when a fight starts: from then on the game would refuse it.
local function drop()
  if not button.moving then return end
  button.moving = false
  button:StopMovingOrSizing()
  placed = nil
  local point, _, toPoint, x, y = button:GetPoint(1)
  if point then ns.account.at = { point, toPoint, x, y } end
end

local function press(down)
  local by = down and 1 or 0
  content:SetPoint("TOPLEFT", back, "TOPLEFT", by, -by)
  content:SetPoint("BOTTOMRIGHT", back, "BOTTOMRIGHT", by, -by)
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
  button:SetScript("OnEnter", function()
    hover:Show()
    writeTooltip()
  end)
  button:SetScript("OnLeave", function()
    hover:Hide()
    GameTooltip:Hide()
  end)
  -- by the mouse button and not by the game's drag events: with these, a click during which the mouse
  -- moves a little casts nothing
  button:HookScript("OnMouseDown", function(_, mouse)
    if offer and not IsShiftKeyDown() then press(true) end
    if mouse ~= "LeftButton" or not IsShiftKeyDown() or InCombatLockdown() then return end
    button.moving = true
    button:StartMoving()
  end)
  for _, script in ipairs({ "OnMouseUp", "OnHide" }) do
    button:HookScript(script, function()
      press(false)
      drop()
    end)
  end

  back = CreateFrame("Frame", nil, button, "BackdropTemplate")
  back:SetAllPoints(button)
  back:SetFrameLevel(button:GetFrameLevel())
  back:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 },
  })
  back:SetBackdropColor(0, 0, 0, 0.8)
  hover = back:CreateTexture(nil, "BORDER")
  hover:SetPoint("TOPLEFT", back, "TOPLEFT", 4, -4)
  hover:SetPoint("BOTTOMRIGHT", back, "BOTTOMRIGHT", -4, 4)
  hover:SetColorTexture(1, 0.82, 0, 0.18)
  hover:Hide()
  content = CreateFrame("Frame", nil, back)
  press(false)

  icon = content:CreateTexture(nil, "ARTWORK")
  icon:SetSize(ICON, ICON)
  icon:SetPoint("LEFT", content, "LEFT", 8, 0)
  local ring = content:CreateTexture(nil, "OVERLAY") -- as around the spells of the action bars
  ring:SetPoint("TOPLEFT", icon, "TOPLEFT", -1, 1)
  ring:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 2, -2)
  Try(ring.SetAtlas, ring, "UI-HUD-ActionBar-IconFrame")

  local function text(template, x, y, width)
    local fs = content:CreateFontString(nil, "OVERLAY", template)
    fs:SetPoint("TOPLEFT", content, "TOPLEFT", x, y)
    fs:SetWidth(width)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    return fs
  end
  titleWidth, lineWidth = WIDTH - 86, WIDTH - 60 -- the number of other suggestions is beside the title
  title = text("GameFontNormal", 48, -9, titleWidth)
  line = text("GameFontHighlightSmall", 48, -26, lineWidth)
  count = content:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  count:SetPoint("TOPRIGHT", content, "TOPRIGHT", -11, -10)
  key = content:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
  key:SetPoint("TOPRIGHT", icon, "TOPRIGHT", 0, -1)
  place()
end

-- Looks for what to suggest and puts it on the button. Nothing in combat.
function Prompt.Update()
  if not button or InCombatLockdown() then return end
  place()
  local list = ns.Offers.List()
  local shown = ns.account.shown
  ns.BarButton.Notify(not shown and #list > 0)
  offer = shown and list[1] or nil
  if not offer then
    arm(nil)
    if shown and ns.account.empty then draw(0) end
    button:SetShown(shown and ns.account.empty)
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
  ns.BarButton.Notify(false) -- nothing is known during a fight
  button:Hide()
end

-- Out of combat; during a fight, the next look after it.
function Prompt.ResetPlace()
  ns.account.at = nil
  Prompt.Update()
end
