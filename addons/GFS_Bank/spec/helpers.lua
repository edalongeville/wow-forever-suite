-- A stubbed WoW API, enough to load the addon files and drive them through events.
-- The stub is strict: a widget method it does not know is missing, like on a plain frame of the
-- game. Add a real game method to NOOP or implement it; never make unknown methods succeed.
local M = {}

local ADDON = "GFS_Bank"

M.noop = function() end
local NOOP = {}
for _, name in ipairs({
  "SetJustifyH", "SetAllPoints", "RegisterForClicks", "SetHighlightTexture", "SetScrollChild",
  "SetBlendMode", "SetMinMaxValues", "SetValueStep", "SetObeyStepOnDrag",
}) do NOOP[name] = true end

local FrameMethods = {}
local newFrame

function FrameMethods.SetScript(self, n, fn) self._scripts[n] = fn end
function FrameMethods.GetScript(self, n) return self._scripts[n] end
-- a hook runs after the script (M.run does both)
function FrameMethods.HookScript(self, n, fn) self._hooks[n] = fn end
function FrameMethods.RegisterEvent(self, e)
  M.events[e] = M.events[e] or {}
  table.insert(M.events[e], self)
end
function FrameMethods.Show(self)
  if self._shown then return end
  self._shown = true
  M.run(self, "OnShow")
end
function FrameMethods.Hide(self)
  if not self._shown then return end
  self._shown = false
  M.run(self, "OnHide")
end
function FrameMethods.SetShown(self, on)
  assert(type(on) == "boolean", "SetShown takes a boolean")
  if on then self:Show() else self:Hide() end
end
function FrameMethods.IsShown(self) return self._shown end
function FrameMethods.IsMouseOver(self) return self._mouseOver or false end
function FrameMethods.EnableMouse(self, on) self._mouse = on end
function FrameMethods.GetParent(self) return self._parent end
function FrameMethods.SetParent(self, p) self._parent = p end
function FrameMethods.SetID(self, id) self._id = id end
function FrameMethods.GetID(self) return self._id or 0 end
function FrameMethods.SetFrameLevel(self, l) self._level = l end
function FrameMethods.GetFrameLevel(self) return self._level or 1 end
function FrameMethods.SetScale(self, scale) self._scale = scale end
-- one offset pair per anchor point, as in the game
function FrameMethods.SetPoint(self, point, ...)
  for i, p in ipairs(self._points) do
    if p[1] == point then table.remove(self._points, i) break end
  end
  self._points[#self._points + 1] = { point, ... }
end
function FrameMethods.ClearAllPoints(self) self._points = {} end
function FrameMethods.SetSize(self, w, h) self._w, self._h = w, h end
function FrameMethods.SetWidth(self, w) self._w = w end
function FrameMethods.SetHeight(self, h) self._h = h end
function FrameMethods.GetWidth(self) return self._w or 0 end
function FrameMethods.GetHeight(self) return self._h or 0 end
function FrameMethods.SetText(self, t) self._text = t end
function FrameMethods.GetText(self) return self._text end
function FrameMethods.GetStringHeight() return 28 end
function FrameMethods.SetTexture(self, t) self._texture = t end
function FrameMethods.SetNormalTexture(self, t) self._normal = t end
function FrameMethods.SetColorTexture(self, ...) self._color = { ... } end
function FrameMethods.SetGradient(self, ...) self._gradient = { ... } end
function FrameMethods.SetRotation(self, r) self._rotation = r end
function FrameMethods.SetChecked(self, on) self._checked = on end
function FrameMethods.GetChecked(self) return self._checked end
function FrameMethods.SetValue(self, v)
  local changed = v ~= self._value
  self._value = v
  if changed then M.run(self, "OnValueChanged", v) end
end
function FrameMethods.CreateTexture(self)
  local t = newFrame("Texture", nil, self)
  table.insert(self._textures, t)
  return t
end
-- font strings are listed on their parent in creation order, so a test can read the page
function FrameMethods.CreateFontString(self, _, _, template)
  local fs = newFrame("FontString", nil, self)
  fs._template = template
  table.insert(self._fontStrings, fs)
  return fs
end

newFrame = function(kind, name, parent)
  local f = {
    _kind = kind, _name = name, _parent = parent, _scripts = {}, _hooks = {}, _shown = true,
    _points = {}, _textures = {}, _fontStrings = {},
  }
  setmetatable(f, {
    __index = function(_, k)
      if FrameMethods[k] then return FrameMethods[k] end
      if NOOP[k] then return M.noop end
    end,
  })
  if name then _G[name] = f end
  return f
end
M.newFrame = newFrame

-- Runs a script of a frame, then its hooks, as the game does.
function M.run(f, script, ...)
  if f._scripts[script] then f._scripts[script](f, ...) end
  if f._hooks[script] then f._hooks[script](f, ...) end
end

local GAME_BUTTON = "BankItemButton" -- the game's own bank slots, made by the fake BankPanel

-- The parts a template of the game gives to a frame.
local function createFrame(kind, name, parent, template)
  local f = newFrame(kind, name, parent)
  f._template = template
  M.frames[#M.frames + 1] = f
  if template == "ContainerFrameItemButtonTemplate" then
    M.madeInCombat = M.madeInCombat or M.combat
    f.NewItemTexture = newFrame("Texture", nil, f)
    f.newitemglowAnim = { playing = true, Stop = function(a) a.playing = false end }
    f.IconQuestTexture = newFrame("Texture", nil, f)
    f.BagIndicator = newFrame("Texture", nil, f)
    f.BagIndicator._shown = false
    f.Cooldown = newFrame("Cooldown", nil, f)
    f.SetMatchesSearch = function(b, matches) b._matches = matches end
  elseif template == "UIPanelScrollFrameTemplate" then
    f.ScrollBar = newFrame("Slider", nil, f)
  end
  return f
end

-- An item as C_Container.GetContainerItemInfo returns it. extra: fields to change.
function M.info(id, extra)
  local i = { iconFileID = 100 + id, stackCount = 1, itemID = id, hyperlink = "|Hitem:" .. id .. "|h[x]|h",
              isBound = false, isFiltered = false }
  for k, v in pairs(extra or {}) do i[k] = v end
  return i
end

local function setItems(items)
  local function data(ref)
    return items[type(ref) == "number" and ref or tonumber(tostring(ref):match("item:(%d+)"))]
  end
  _G.C_Item = {
    GetItemInfoInstant = function(ref)
      local d = data(ref)
      if d then return ref, "", d.subType, d.equipLoc or "", 0, d.classID, d.subclassID or 0 end
    end,
    GetItemInfo = function(ref)
      local d = data(ref)
      if d and not d.uncached then return d.name, ref, d.quality, 1, 1, "", "", 1, "", 0, d.sellPrice or 0 end
    end,
    GetItemSpell = function(ref) local d = data(ref) return d and d.spell end,
    GetItemGUID = function(loc) return "guid-" .. loc.item end,
    CanBeRefunded = function(loc) return items[loc.item].refundable or false end,
  }
  for name, field in pairs({ Texture = "_icon", Count = "_count", Desaturated = "_desat", Quality = "_quality" }) do
    _G["SetItemButton" .. name] = function(b, v) b[field] = v end
  end
  _G.CooldownFrame_Set = function() end
end

local function setContainers(bags)
  local function item(bag, slot) return bags[bag] and bags[bag].items and bags[bag].items[slot] end
  _G.C_Container = {
    GetContainerNumSlots = function(bag) return bags[bag] and bags[bag].size or 0 end,
    GetContainerNumFreeSlots = function(bag) return 0, bags[bag].family or 0 end,
    GetBagName = function(bag) return bags[bag].name end,
    GetContainerItemInfo = item,
    GetContainerItemQuestInfo = function(bag, slot)
      local i = item(bag, slot)
      return { isQuestItem = i and i.quest or false, questID = i and i.questID, isActive = false }
    end,
    GetContainerItemCooldown = function() return 0, 0, 1 end,
    PickupContainerItem = function(bag, slot)
      assert(not M.combat, "PickupContainerItem is protected in combat")
      M.pickedUp[#M.pickedUp + 1] = { bag, slot }
      local held = M.cursor
      M.cursor = item(bag, slot) and bags[bag].items[slot].itemID or nil
      bags[bag].items = bags[bag].items or {}
      bags[bag].items[slot] = held and M.info(held) or nil
    end,
  }
  _G.GetCursorInfo = function() if M.cursor then return "item", M.cursor end end
  _G.C_Cursor = { GetCursorItem = function() return M.cursor and { item = M.cursor } end }
  _G.Item = { CreateFromItemGUID = function(_, guid) return guid end }
  _G.ItemLocation = { CreateFromBagAndSlot = function(_, bag, slot) return { bag, slot } end }
  _G.StaticPopup_Show = function(which, _, _, data) M.popup = { which = which, data = data } end
end

-- The game's bank window, closed. character, account: the bag IDs of each bank. Like the game, it
-- makes the slots of the shown page only, each time it is refreshed, with a pool of buttons.
local PAGE = 88
local function setBank(opts)
  _G.Enum = { BankType = { Character = 0, Guild = 1, Account = 2 } }
  local tabs = { [0] = opts.character or {}, [2] = opts.account or {} }
  M.tabs = tabs
  _G.C_Bank = { FetchPurchasedBankTabIDs = function(bankType) return tabs[bankType] end }
  createFrame("Frame", "BankFrame")
  local panel = createFrame("Frame", "BankPanel", _G.BankFrame)
  panel._shown, panel._w, panel._h = false, 480, 460
  panel.bankType, panel.page, panel.pool, panel.active = 0, 1, {}, 0
  for _, prompt in ipairs({ "PurchasePrompt", "LockPrompt" }) do
    panel[prompt] = newFrame("Frame", nil, panel)
    panel[prompt]._shown = false
  end
  function panel:GetActiveBankType() return self.bankType end
  function panel:EnumerateValidItems()
    local i = 0
    return function() i = i + 1 if i <= self.active then return self.pool[i] end end
  end
  function panel:GenerateItemSlotsForSelectedTab()
    for _, b in ipairs(self.pool) do b._shown = false end
    self.active = 0
    local n, first = 0, (self.page - 1) * PAGE
    for _, bag in ipairs(tabs[self.bankType]) do
      for slot = 1, _G.C_Container.GetContainerNumSlots(bag) do
        n = n + 1
        if n > first and n <= first + PAGE then
          self.active = self.active + 1
          local b = self.pool[self.active] or newFrame("ItemButton", nil, self)
          self.pool[self.active] = b
          b._kind, b._shown, b._bag, b._slot = GAME_BUTTON, true, bag, slot
        end
      end
    end
    self._h = 460 + math.max(0, math.ceil(self.active / 8) - 6) * 47
  end
  function panel:ShowPurchasePrompt() self.PurchasePrompt:Show() end
  function panel:ShowLockPrompt() self.LockPrompt:Show() end
  function panel.ToggleButtonGlowForItemsOfBankBag() end
  -- not the game's: what it does when the bank opens, or a tab is clicked
  function panel:_refresh(bankType, page)
    self.bankType, self.page = bankType or self.bankType, page or 1
    self.PurchasePrompt:Hide()
    self.LockPrompt:Hide()
    if #tabs[self.bankType] == 0 then
      self.active = 0
      self:ShowPurchasePrompt()
    else
      self:GenerateItemSlotsForSelectedTab()
    end
  end
  panel._scripts.OnShow = function(self) self:_refresh(0) end
  createFrame("EditBox", "BankItemSearchBox", panel)._text = ""
end

-- Types in the game's search field: it marks the items that do not match, then tells everyone.
function M.search(text)
  for _, bag in pairs(M.bags) do
    for _, i in pairs(bag.items or {}) do
      i.isFiltered = text ~= "" and not M.items[i.itemID].name:lower():find(text:lower(), 1, true)
    end
  end
  _G.BankItemSearchBox:SetText(text)
  M.run(_G.BankItemSearchBox, "OnTextChanged")
  M.fire("INVENTORY_SEARCH_UPDATE")
end

function M.openBank()
  _G.BankPanel:Show()
end

-- Runs the timers, those they start included.
function M.runTimers()
  while #M.timers > 0 do
    local t = M.timers
    M.timers = {}
    for _, fn in ipairs(t) do fn() end
  end
end

-- What our list shows, top to bottom: { "Title (n): name name..." }, "-" for an empty slot.
function M.list(ns)
  local out = {}
  local heads, slots = {}, {}
  for _, f in ipairs(M.frames) do
    if f._shown and f._parent == ns.UI.child and f.toggle then heads[#heads + 1] = f end
  end
  for _, b in pairs(ns.UI.Buttons()) do if b._shown then slots[#slots + 1] = b end end
  local function pos(f) local p, s = f._points[1], f._scale or 1 return -p[5] * s, p[4] * s end
  table.sort(heads, function(a, b) return pos(a) < pos(b) end)
  table.sort(slots, function(a, b)
    local ay, ax = pos(a)
    local by, bx = pos(b)
    if math.abs(ay - by) > 0.01 then return ay < by end
    return ax < bx
  end)
  for i, h in ipairs(heads) do
    local top, bottom = pos(h), heads[i + 1] and pos(heads[i + 1]) or math.huge
    local names = {}
    for _, b in ipairs(slots) do
      local y = pos(b)
      if y > top and y < bottom then
        local info = _G.C_Container.GetContainerItemInfo(b._parent._id, b._id)
        names[#names + 1] = info and M.items[info.itemID].name or "-"
      end
    end
    out[i] = h.text._text .. ": " .. table.concat(names, " ")
  end
  return out
end

function M.header(ns, title)
  for _, f in ipairs(M.frames) do
    if f._shown and f._parent == ns.UI.child and f.toggle and f.text._text:find(title, 1, true) then return f end
  end
end

-- Loads the addon's files in .toc order with a fresh game state.
-- opts.locale: the client language (default "enUS").
-- opts.settings: false for a client without the game's Settings panel.
-- opts.items: { [id] = { name, classID, subclassID, subType, quality, ... } }
-- opts.bags: { [bag] = { size, family, name, items = { [slot] = M.info(id) } } }
-- opts.character, opts.account: the bags of each bank. opts.bank: false for a client without the bank window.
-- opts.db, opts.charDB: the saved variables.
function M.load(opts)
  opts = opts or {}
  M.events = {}
  M.combat = false
  _G.InCombatLockdown = function() return M.combat end
  M.printed = {}
  M.settings = { registered = nil, opened = nil }
  _G[ADDON .. "DB"], _G[ADDON .. "CharDB"] = opts.db, opts.charDB
  M.frames, M.timers, M.errors, M.pickedUp = {}, {}, {}, {}
  M.cursor, M.popup, M.madeInCombat, M.now = nil, nil, nil, 100
  M.items, M.bags = opts.items or {}, opts.bags or {}
  _G.GetTime = function() return M.now end
  _G.C_Timer = { After = function(_, fn) M.timers[#M.timers + 1] = fn end }
  _G.UIErrorsFrame = { AddMessage = function(_, msg) M.errors[#M.errors + 1] = msg end }
  _G.GameTooltip = { SetOwner = M.noop, Show = M.noop, Hide = M.noop, SetText = function(t, text) t.text = text end }
  _G.hooksecurefunc = function(t, name, fn)
    local orig = t[name]
    t[name] = function(...) orig(...) fn(...) end
  end
  setItems(M.items)
  setContainers(M.bags)
  if opts.bank == false then
    _G.BankFrame, _G.BankPanel, _G.BankItemSearchBox = nil, nil, nil
  else
    setBank(opts)
  end
  _G.SlashCmdList = {}
  _G.CreateFrame = createFrame
  _G.CreateColor = function(r, g, b, a) return { r, g, b, a } end
  _G.GetLocale = function() return opts.locale or "enUS" end
  _G.C_AddOns = {
    GetAddOnMetadata = function(addon, key)
      if addon == ADDON and key == "Version" then return "9.9.9" end
    end,
  }
  if opts.settings == false then
    _G.Settings = nil
  else
    _G.Settings = {
      RegisterCanvasLayoutCategory = function(panel, name)
        return { panel = panel, name = name, GetID = function() return name end }
      end,
      RegisterAddOnCategory = function(c) M.settings.registered = c end,
      OpenToCategory = function(id)
        if id == M.settings.registered:GetID() then M.settings.opened = M.settings.registered end
      end,
    }
  end
  _G.print = function(...)
    local parts = {}
    for i = 1, select("#", ...) do parts[i] = tostring(select(i, ...)) end
    M.printed[#M.printed + 1] = table.concat(parts, " ")
  end

  local ns = {}
  local toc = assert(io.open(ADDON .. "/" .. ADDON .. ".toc")):read("*a")
  for file in toc:gmatch("\n([%w_/]+%.lua)") do
    local chunk = assert(loadfile(ADDON .. "/" .. file))
    chunk(ADDON, ns)
  end
  M.fire("ADDON_LOADED", ADDON)
  M.fire("PLAYER_LOGIN")
  return ns
end

function M.fire(event, ...)
  for _, f in ipairs(M.events[event] or {}) do f._scripts.OnEvent(f, event, ...) end
end

function M.slash(msg) _G.SlashCmdList.GFSBANK(msg or "") end

-- The y offset of an element anchored to its page's top left (the page grows downwards).
function M.y(region)
  local p = region._points[1]
  return p and p[5]
end

return M
