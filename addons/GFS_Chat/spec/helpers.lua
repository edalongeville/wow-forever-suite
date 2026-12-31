-- A stubbed WoW API, enough to load the addon files and drive them through events.
-- The stub is strict: a widget method it does not know is missing, like on a plain frame of the
-- game. Add a real game method to NOOP or implement it; never make unknown methods succeed.
local M = {}

local ADDON = "GFS_Chat"

M.noop = function() end
local NOOP = {}
for _, name in ipairs({
  "SetFrameStrata", "SetJustifyH", "SetToplevel", "SetClampedToScreen", "SetMovable",
  "RegisterForDrag", "StartMoving",
  "SetUserPlaced", "SetAtlas", "StopMovingOrSizing", "SetTitle", "SetPortraitToAsset", "SetFontObject",
  "SetFocus", "HighlightText", "SetAllPoints", "SetHighlightTexture", "SetAutoFocus", "ClearFocus",
  "SetBlendMode", "SetHeight", "SetDesaturated", "SetOwner", "AddLine",
  "SetFrameLevel",
}) do NOOP[name] = true end

local FrameMethods = {}
local newFrame

function FrameMethods.SetScript(self, n, fn) self._scripts[n] = fn end
function FrameMethods.GetScript(self, n) return self._scripts[n] end
function FrameMethods.HookScript(self, n, fn) self._hooks[n] = fn end
function FrameMethods.SetParent(self, parent) self._parent = parent end
function FrameMethods.IsVisible(self)
  while self do
    if not self._shown then return false end
    self = self._parent
  end
  return true
end
function FrameMethods.GetParent(self) return self._parent end
function FrameMethods.SetShown(self, on) if on then self:Show() else self:Hide() end end
function FrameMethods.SetEnabled(self, on) self._enabled = on end
function FrameMethods.SetChecked(self, on) self._checked = on end
function FrameMethods.GetChecked(self) return self._checked end
function FrameMethods.GetFrameLevel() return 1 end
function FrameMethods.HasFocus(self) return self._focus or false end
function FrameMethods.SetVertexColor(self, ...) self._vertex = { ... } end
function FrameMethods.SetTextColor(self, ...) self._textColor = { ... } end
function FrameMethods.SetFormattedText(self, f, ...)
  self._args = { ... }
  self._text = self._args[1] == M.SECRET and f or f:format(...)
end
function FrameMethods.SetAttribute(self, k, v)
  self._attributes = self._attributes or {}
  self._attributes[k] = v
end
function FrameMethods.GetAttribute(self, k) return self._attributes and self._attributes[k] end
function FrameMethods.GetFontString(self) return self.Text end
function FrameMethods.SetTexture(self, t) self._texture = t end
function FrameMethods.RegisterEvent(self, e)
  M.events[e] = M.events[e] or {}
  table.insert(M.events[e], self)
end
function FrameMethods.SetAlpha(self, alpha) self._alpha = alpha end
function FrameMethods.GetAlpha(self) return self._alpha or 1 end
function FrameMethods.GetName(self) return self._name end
function FrameMethods.SetAtlas(self, atlas) self._atlas = atlas end
function FrameMethods.SetHorizTile(self, on) self._horizTile = on end
function FrameMethods.SetVertTile(self, on) self._vertTile = on end
function FrameMethods.SetDesaturated(self, on) self._grey = on end
function FrameMethods.SetBlendMode(self, mode) self._blend = mode end
function FrameMethods.EnableMouse(self, on) self._mouse = on end
function FrameMethods.IsMouseOver(self) return self._over or false end
function FrameMethods.GetOwner() end
function FrameMethods.GetNumPoints(self) return #self._points end
function FrameMethods.GetPoint(self, i) return unpack(self._points[i or 1]) end
function FrameMethods.GetTop(self) return self._top or 0 end
function FrameMethods.GetHeight(self) return self._h or 0 end
function FrameMethods.GetLeft(self) return self._left end
function FrameMethods.GetRight(self) return self._right end
function FrameMethods.GetEffectiveScale() return 1 end
function FrameMethods.IsProtected() return false end
function FrameMethods.UnregisterEvent(self, event)
  for i, f in ipairs(M.events[event] or {}) do if f == self then return table.remove(M.events[event], i) end end
end
function FrameMethods.Show(self)
  self._shown = true
  if self._hooks.OnShow then self._hooks.OnShow(self) end
end
function FrameMethods.Hide(self)
  self._shown = false
  if self._hooks.OnHide then self._hooks.OnHide(self) end
end
function FrameMethods.IsShown(self) return self._shown end
function FrameMethods.ClearAllPoints(self) self._points = {} end
function FrameMethods.SetPoint(self, ...) -- like the game: a point already set is replaced
  for i, point in ipairs(self._points) do
    if point[1] == (...) then
      self._points[i] = { ... }
      return
    end
  end
  self._points[#self._points + 1] = { ... }
end
function FrameMethods.SetSize(self, w, h) self._w, self._h = w, h end
function FrameMethods.SetWidth(self, w) self._w = w end
function FrameMethods.SetText(self, t) self._text = t end
function FrameMethods.GetText(self) return self._text end
function FrameMethods.GetStringHeight() return 28 end
function FrameMethods.SetColorTexture(self, ...) self._color = { ... } end
function FrameMethods.SetGradient(self, ...) self._gradient = { ... } end
function FrameMethods.SetRotation(self, r) self._rotation = r end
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

newFrame = function(kind, name, parent, template)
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
  if kind == "ScrollFrame" then -- InputScrollFrameTemplate
    f.EditBox, f.CharCount = newFrame("EditBox"), newFrame("FontString")
  end
  if template == "GlowBoxArrowTemplate" then f.Arrow, f.Glow = newFrame("Texture"), newFrame("Texture") end
  if name then _G[name] = f end
  return f
end
M.newFrame = newFrame

---------------------------------------------------------------------------
-- The game's chat windows. M.windows[id]: what the game saves; ChatFrame<id>: what is on the screen
---------------------------------------------------------------------------
M.SECRET = setmetatable({}, { __tostring = function() error("a secret value was read") end })

local function placeBackground(frame)
  frame.Background:SetPoint("TOPLEFT", frame, "TOPLEFT", -2, 3)
  frame.Background:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 15, 3)
  frame.Background:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", -2, -6)
  frame.Background:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 15, -6)
end

local function chatFrame(id)
  local f = newFrame("ScrollingMessageFrame", "ChatFrame" .. id)
  local tab = newFrame("Button", "ChatFrame" .. id .. "Tab")
  rawset(f, "Background", newFrame("Texture", "ChatFrame" .. id .. "Background", f))
  rawset(f, "ResizeButton", newFrame("Button", nil, f))
  f.ResizeButton:SetPoint("BOTTOMRIGHT", f.Background, "BOTTOMRIGHT", 0, 0)
  _G.FloatingChatFrame_UpdateBackgroundAnchors(f)
  rawset(tab, "GetID", function() return id end)
  rawset(tab, "Text", newFrame("FontString"))
  rawset(tab, "ActiveLeft", newFrame("Texture"))
  local lines = {} -- newest first
  rawset(f, "_lines", lines)
  rawset(f, "buttonFrame", newFrame("Frame", nil, f))
  rawset(f, "GetID", function() return id end)
  rawset(f, "historyBuffer", { GetEntryAtIndex = function(_, i) return lines[i] end })
  rawset(f, "AddMessage", function(_, text, r, g, b)
    table.insert(lines, 1, { message = text, r = r, g = g, b = b })
  end)
  rawset(f, "BackFillMessage", function(_, text, r, g, b)
    table.insert(lines, { message = text, r = r, g = g, b = b })
  end)
  rawset(f, "GetNumMessages", function() return #lines end)
  rawset(f, "GetMessageInfo", function(_, i) return lines[#lines - i + 1].message end) -- 1 is the oldest
  local box = newFrame("EditBox", nil, f)
  rawset(box, "SetAltArrowKeyMode", function(_, on) f._alt = on end)
  rawset(box, "header", newFrame("FontString", nil, box))
  box:Hide()
  box:SetAttribute("chatType", "SAY")
  box:SetAttribute("stickyType", "SAY")
  rawset(box, "chatFrame", f)
  rawset(f, "editBox", box)
  return f
end

local function chat()
  M.windows = {
    { name = "General", shown = true, docked = 1,
      groups = { "SAY", "GUILD", "OFFICER", "WHISPER", "BN_WHISPER", "PARTY" }, channels = { "Trade", 2 } },
    { name = "Combat Log", docked = 2, groups = {}, channels = {} },
  }
  for id = 3, 10 do M.windows[id] = { name = "", groups = {}, channels = {} } end
  _G.FloatingChatFrame_UpdateBackgroundAnchors = placeBackground
  for id = 1, 10 do chatFrame(id) end
  local w = M.windows
  _G.DEFAULT_CHAT_FRAME = _G.ChatFrame1
  _G.GENERAL_CHAT_DOCK = { selected = _G.ChatFrame1 }
  _G.FCFDock_GetSelectedWindow = function(dock) return dock.selected end
  -- the game draws the row: every docked tab shown, at its size, in the game's colour
  _G.FCFTab_UpdateColors = function(tab) tab.Text:SetTextColor(1, 0.82, 0) end
  _G.FCFDock_UpdateTabs = function()
    for id = 1, 10 do
      if _G["ChatFrame" .. id].isDocked then
        local tab = _G["ChatFrame" .. id .. "Tab"]
        tab:Show()
        tab:SetWidth(90)
        _G.FCFTab_UpdateColors(tab)
      end
    end
  end
  _G.FCFDock_SelectWindow = function(dock, f)
    dock.selected = f
    _G.FCFDock_UpdateTabs(dock)
  end
  _G.FCF_SelectDockFrame = function(f) _G.FCFDock_SelectWindow(_G.GENERAL_CHAT_DOCK, f) end
  _G.FCF_FadeInChatFrame = function(f) _G["ChatFrame" .. f:GetID() .. "Tab"]:Show() end
  M.callbacks = {}
  _G.EventRegistry = { RegisterCallback = function(_, event, fn)
    local others = M.callbacks[event] or M.noop
    M.callbacks[event] = function(...)
      others(...)
      fn(...)
    end
  end }
  _G.ChatTypeInfo = { SAY = { r = 1, g = 1, b = 1 }, YELL = { r = 1, g = 0, b = 0 },
    PARTY = { r = 0.67, g = 0.67, b = 1 }, RAID = { r = 1, g = 0.5, b = 0 }, GUILD = { r = 0.25, g = 1, b = 0.25 },
    WHISPER = { r = 1, g = 0.5, b = 1 }, CHANNEL2 = { r = 1, g = 0.75, b = 0.75 } }
  _G.CHAT_SAY_SEND, _G.CHAT_PARTY_SEND, _G.CHAT_WHISPER_SEND = "Say: ", "Party: ", "Tell %s: "
  _G.CHAT_GUILD_SEND, _G.CHAT_RAID_SEND = "Guild: ", "Raid: "
  _G.CHAT_CHANNEL_SEND = "[%d. %s]: "
  _G.ChatFrameUtil = { ChooseBoxForSend = function() return _G.ChatFrame1.editBox end,
    SetLastActiveWindow = M.noop }
  _G.GetChannelName = function(which)
    if which == 2 or which == "Trade" then return 2, "Trade", 0, false end
    return 0
  end
  _G.IsInGuild = function() return true end
  M.group, M.raid = false, false
  _G.IsInGroup = function(category) return M.group and category == 1 end
  _G.IsInRaid = function() return M.raid == true end
  _G.GetChatWindowInfo = function(id)
    return w[id].name, w[id].size or 14, 0, 0, 0, 0.25, w[id].shown, false, w[id].docked
  end
  _G.GetChatWindowMessages = function(id) return unpack(w[id].groups) end
  _G.GetChatWindowChannels = function(id) return unpack(w[id].channels) end
  _G.AddChatWindowMessages = function(id, group) table.insert(w[id].groups, group) end
  _G.RemoveChatWindowMessages = function(id, group)
    for i, g in ipairs(w[id].groups) do if g == group then table.remove(w[id].groups, i) return end end
  end
  _G.RemoveChatWindowChannel = function(id, name)
    for i, c in ipairs(w[id].channels) do
      if c == name then
        table.remove(w[id].channels, i)
        table.remove(w[id].channels, i)
        return
      end
    end
  end
  for _, field in ipairs({ "Name", "Size", "Locked", "Docked", "Shown", "Color", "Alpha" }) do
    _G["SetChatWindow" .. field] = function(id, v) w[id][field:lower()] = v end
  end
  -- the background of each window: { r, g, b, alpha }, and the game's colour window
  M.looks, _G.CHAT_FRAMES = {}, {}
  for id = 1, 11 do
    if id == 11 then chatFrame(11) end -- a conversation's window
    M.looks[id] = { 0, 0, 0, id / 100 }
    _G.CHAT_FRAMES[id] = "ChatFrame" .. id
  end
  M.saved = {}
  _G.FCF_GetChatWindowInfo = function(id) return "", 14, unpack(M.looks[id]) end
  _G.FCF_SetWindowColor = function(f, r, g, b, unsaved)
    local look = M.looks[f:GetID()]
    look[1], look[2], look[3] = r, g, b
    if not unsaved then M.saved[f:GetID()] = true end
  end
  _G.FCF_SetWindowAlpha = function(f, alpha) M.looks[f:GetID()][4] = alpha end
  local function current() return _G["ChatFrame" .. _G.CURRENT_CHAT_FRAME_ID] end
  _G.FCF_SetChatWindowBackGroundColor = function() _G.FCF_SetWindowColor(current(), unpack(M.picked)) end
  _G.FCF_SetChatWindowOpacity = function() _G.FCF_SetWindowAlpha(current(), M.picked[4]) end
  _G.FCF_CancelWindowColorSettings = function(old)
    _G.FCF_SetWindowColor(current(), old[1], old[2], old[3])
    _G.FCF_SetWindowAlpha(current(), old[4])
  end
  _G.FCF_OpenNewWindow = function() _G.GENERAL_CHAT_DOCK.selected = _G.ChatFrame7 end
  newFrame("Frame", "ColorPickerFrame")
  _G.ReloadUI = function() M.reloaded = true end
  M.cvars = { whisperMode = "popout", showTimestamps = "none" }
  _G.GetCVar = function(k) return M.cvars[k] end
  _G.SetCVar = function(k, v) M.cvars[k] = v end
  -- like the game's: the original first, then the hook
  _G.hooksecurefunc = function(a, b, c)
    local t, k, fn = _G, a, b
    if type(a) == "table" then t, k, fn = a, b, c end
    local old = t[k]
    rawset(t, k, function(...)
      old(...)
      fn(...)
    end)
  end
  _G.SetItemRef, _G.FCF_SetTemporaryWindowType = M.noop, M.noop
  _G.C_BattleNet = {
    GetAccountInfoByID = function(id) return M.friends[id] end,
    GetFriendAccountInfo = function(i) return M.friendList[i] end,
  }
  _G.BNGetNumFriends = function() return #M.friendList end
  M.friends, M.friendList = {}, {}
end

-- Someone says something: the message in a window, with what the game passes along.
function M.say(id, event, shown, said, more)
  more = more or {}
  local args = { said, more.sender or "Thrall", n = 17, [11] = more.line or 1, [12] = more.guid or "other",
    [13] = more.friend }
  _G["ChatFrame" .. id]:AddMessage(shown, 1, 1, 1, 1, 1, 1, event, args, M.noop)
  return _G["ChatFrame" .. id]._lines[1]
end

-- The game's yellow boxes (HelpTip.lua): one frame, used again and again.
function M.helpTips()
  local tip, active = newFrame("Frame"), false
  tip.Arrow = newFrame("Frame", nil, tip)
  M.tip = tip
  function tip.AnchorAndRotate(self, alignment)
    alignment = alignment or 2
    if self.appliedAlignment == alignment then return end
    self.appliedAlignment = alignment
    self:ClearAllPoints()
    self:SetPoint(({ "BOTTOMLEFT", "BOTTOM", "BOTTOMRIGHT" })[alignment], self.relativeRegion, "TOP",
      ({ -35, 0, 35 })[alignment], 20)
  end
  function tip.Reset(self) self.info, self.relativeRegion, self.appliedAlignment = nil, nil, nil end
  function M.closeTip()
    active = false
    tip:Reset()
  end
  _G.SetClampedTextureRotation = function(texture, degrees) texture._degrees = degrees end
  _G.HelpTip = {
    framePool = { EnumerateActive = function() return pairs(active and { [tip] = true } or {}) end },
    Show = function(_, _, info, region)
      active, tip.info, tip.relativeRegion = true, info, region
      tip:AnchorAndRotate()
      return true
    end,
  }
end

-- Loads the addon's files in .toc order with a fresh game state.
-- opts.locale: the client language (default "enUS").
-- opts.settings: false for a client without the game's Settings panel.
function M.load(opts)
  opts = opts or {}
  M.events = {}
  M.combat = false
  _G.InCombatLockdown = function() return M.combat end
  M.printed = {}
  M.settings = { registered = nil, opened = nil }
  _G[ADDON .. "DB"] = opts.db
  _G[ADDON .. "CharDB"] = opts.char
  M.reloaded, M.sounds, M.emotes, M.now, M.timers = false, {}, {}, opts.now or 1000, {}
  _G.GFS_ChatBar, _G.QuickJoinToastButton = opts.bar, nil
  chat()
  if opts.windows then opts.windows(M.windows) end
  _G.UIParent, _G.UISpecialFrames = newFrame("Frame"), {}
  _G.GameTooltip = newFrame("GameTooltip")
  newFrame("Button", "ChatFrameMenuButton", _G.ChatFrame1.buttonFrame)
  newFrame("Frame", "MicroMenuContainer", _G.UIParent)
  newFrame("Frame", "MicroMenu", _G.MicroMenuContainer)
  M.micro = { newFrame("Button", nil, _G.MicroMenu), newFrame("Button", nil, _G.MicroMenu) }
  for i, button in ipairs(M.micro) do
    rawset(button, "layoutIndex", i)
    rawset(button, "SetHasNotification", function(self, on) self._point = on end)
    rawset(button, "HasNotification", function(self) return self._point or false end)
  end
  _G.UIParent._top, _G.MicroMenu._h = 768, 40
  _G.MicroMenu:SetPoint("BOTTOMRIGHT", _G.MicroMenuContainer, "BOTTOMRIGHT", 0, 0)
  rawset(_G.MicroMenu, "AnchorToMenuContainer", function(self)
    self:ClearAllPoints()
    self:SetPoint("BOTTOMRIGHT", _G.MicroMenuContainer, "BOTTOMRIGHT", 0, 0)
  end)
  rawset(_G.MicroMenu, "GetChildren", function() return unpack(M.micro) end)
  newFrame("Button", "ChatFrameChannelButton", _G.ChatFrame1.buttonFrame)
  M.helpTips()
  _G.issecretvalue = function(v) return v == M.SECRET end
  _G.time = function() return M.now end
  _G.date = function() return "12:34" end
  _G.C_Timer = { After = function(_, fn) table.insert(M.timers, fn) end }
  _G.PlaySound = function(id) table.insert(M.sounds, id) end
  _G.C_ChatInfo = { PerformEmote = function(e) table.insert(M.emotes, e) end }
  _G.UnitName = function() return "Garzak" end
  _G.UnitGUID = function() return "me" end
  _G.UnitFactionGroup = function() return opts.faction or "Alliance" end
  _G.InputUtil = { IsGamepadUIEnabled = function() return opts.gamepad == true end }
  M.inside, M.place = false, nil
  _G.IsInInstance = function() return M.inside, M.inside and (M.place or "party") or "none" end
  _G.SlashCmdList = {}
  _G.CreateFrame = newFrame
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
  for file in toc:gmatch("\n([%w_/\\]+%.lua)") do
    local chunk = assert(loadfile(ADDON .. "/" .. file:gsub("\\", "/")))
    chunk(ADDON, ns)
  end
  M.fire("ADDON_LOADED", ADDON)
  return ns
end

function M.fire(event, ...)
  for _, f in ipairs(M.events[event] or {}) do f._scripts.OnEvent(f, event, ...) end
end

function M.runTimers()
  local timers = M.timers
  M.timers = {}
  for _, fn in ipairs(timers) do fn() end
end

-- The player writes in a box, as the game does it: the kind of the message stays in the box.
function M.write(box, kind, target)
  box:Show()
  box._focus = true
  M.callbacks["ChatFrame.OnEditBoxFocusGained"]()
  M.runTimers()
  box:SetAttribute(kind == "WHISPER" and "tellTarget" or "channelTarget", target)
  box:SetAttribute("chatType", kind)
  box:SetAttribute("stickyType", kind)
  box._focus = false
  box:Hide()
  M.callbacks["ChatFrame.OnEditBoxHide"]()
  M.runTimers()
end

function M.enter(login, reload)
  M.fire("PLAYER_ENTERING_WORLD", login or false, reload or false)
  M.runTimers()
end

function M.slash(msg) _G.SlashCmdList.GFSCHAT(msg or "") end

-- The y offset of an element anchored to its page's top left (the page grows downwards).
function M.y(region)
  local p = region._points[1]
  return p and p[5]
end

return M
