-- A stubbed WoW API, enough to load the addon files and drive them through events.
-- The stub is strict: a widget method it does not know is missing, like on a plain frame of the
-- game. Add a real game method to NOOP or implement it; never make unknown methods succeed.
local M = {}

local ADDON = "GFS_Minimap"

M.noop = function() end
local NOOP = {}
for _, name in ipairs({
  "SetFrameStrata", "SetJustifyH", "SetMaxLines", "SetTextureSliceMargins",
}) do NOOP[name] = true end

local FrameMethods = {}
local newFrame

function FrameMethods.SetScript(self, n, fn) self._scripts[n] = fn end
function FrameMethods.GetScript(self, n) return self._scripts[n] end
function FrameMethods.HookScript(self, n, fn) self._hooks[n] = fn end
function FrameMethods.RegisterEvent(self, e)
  M.events[e] = M.events[e] or {}
  table.insert(M.events[e], self)
end
function FrameMethods.Show(self) self._shown = true end
function FrameMethods.Hide(self) self._shown = false end
function FrameMethods.IsShown(self) return self._shown end
function FrameMethods.SetPoint(self, ...) self._points[#self._points + 1] = { ... } end
function FrameMethods.ClearAllPoints(self) self._points = {} end
function FrameMethods.SetAllPoints(self) self._points = { { "ALL" } } end
function FrameMethods.GetName(self) return self._name end
function FrameMethods.GetParent(self) return self._parent end
function FrameMethods.GetChildren(self) return unpack(self._children) end
function FrameMethods.GetSize(self) return self._w, self._h end
function FrameMethods.GetWidth(self) return self._w end
function FrameMethods.GetScale(self) return self._scale or 1 end
function FrameMethods.SetFrameLevel(self, l) self._level = l end
function FrameMethods.SetScale(self, s) self._scale = s end
function FrameMethods.IsProtected(self) return self._protected or false end
function FrameMethods.SetAlpha(self, a) self._alpha = a end
function FrameMethods.SetAtlas(self, a) self._atlas, self._file, self._coords = a, nil, "atlas" end
function FrameMethods.SetTexture(self, f) self._atlas, self._file = nil, f end
function FrameMethods.SetTexCoord(self, ...) self._coords = { ... } end
function FrameMethods.SetTextColor(self, ...) self._textColor = { ... } end
function FrameMethods.GetTextColor(self) return unpack(self._textColor) end
function FrameMethods.SetFontObject(self, font) self._template = font end
function FrameMethods.GetUnboundedStringWidth(self) return 6 * #(self._text or "") end
function FrameMethods.SetChecked(self, on) self._checked = on end
function FrameMethods.GetChecked(self) return self._checked end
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

newFrame = function(kind, name, parent)
  local f = {
    _kind = kind, _name = name, _parent = parent, _scripts = {}, _hooks = {}, _shown = true,
    _points = {}, _textures = {}, _fontStrings = {}, _children = {},
  }
  setmetatable(f, {
    __index = function(_, k)
      if FrameMethods[k] then return FrameMethods[k] end
      if NOOP[k] then return M.noop end
    end,
  })
  if parent and parent._children then table.insert(parent._children, f) end
  if name then _G[name] = f end
  if kind == "CheckButton" then table.insert(M.checks, f) end
  return f
end
M.newFrame = newFrame

-- The game's minimap widgets, and what the addon hooks on them.
local function buildMinimap(opts)
  local cluster = newFrame("Frame", "MinimapCluster")
  cluster:SetSize(286, 296)
  cluster.ZoneTextButton = newFrame("Button", nil, cluster)
  cluster.ZoneTextButton.StateTexture = newFrame("Texture")
  cluster.ZoneTextButton.AddTexture = newFrame("Texture")
  cluster.ZoneTextButton.OnButtonStateChanged = M.noop
  cluster.MinimapContainer = newFrame("Frame", nil, cluster)
  cluster.MinimapContainer._scale = opts.scale
  cluster.MinimapContainer.PlayerCoords = newFrame("Frame", nil, cluster.MinimapContainer)
  cluster.MinimapContainer.PlayerCoords.CoordText = newFrame("FontString")
  cluster.Tracking = newFrame("Frame", nil, cluster)
  cluster.DielFrame = newFrame("Frame", nil, cluster)
  cluster.IndicatorFrame = newFrame("Frame", nil, cluster)
  cluster.GetSettingValueBool = function() return opts.under or false end
  cluster.SetHeaderUnderneath = M.noop
  cluster.UpdateMinimapConfig = function() _G.MinimapCompassTexture:SetAtlas("game") end
  cluster.Layout = function(self) self:SetSize(286, 296) end
  newFrame("Frame", "Minimap")
  newFrame("Texture", "MinimapCompassTexture"):SetAtlas("game")
  _G.C_Texture = { GetAtlasInfo = function() return { width = 240, height = 258 } end }
  for _, name in ipairs(opts.icons or {}) do newFrame("Button", "LibDBIcon10_" .. name, _G.Minimap) end
  newFrame("Button", "SomeMapPin", _G.Minimap):SetPoint("CENTER", _G.Minimap, "CENTER", 5, 5)
  _G.LibStub = { GetLibrary = function()
    return { RegisterCallback = function(_, event, fn) M.libCallbacks[event] = fn end }
  end }
  M.libCallbacks = {}
  newFrame("Button", "GameTimeFrame")
  newFrame("Button", "AddonCompartmentFrame")
  newFrame("FontString", "MinimapZoneText"):SetTextColor(1, 0.7, 0)
  -- strict on purpose: the addon may only read the eye, hook it, and place it with the plain methods
  _G.QueueStatusButton = setmetatable({
    GetScale = function() return opts.eyeScale or 1 end, UpdateSystemSettingSize = M.noop,
    IsInDefaultPosition = function() return not opts.eyeMoved end,
    ClearAllPointsBase = function() M.eyePoint = nil end,
    SetPointBase = function(_, ...) M.eyePoint = { ... } end,
    UpdateDefaultAnchor = function() if not opts.eyeMoved then M.eyePoint = { "game" } end end,
  }, { __newindex = function(t, k, v)
    if k ~= "UpdateSystemSettingSize" then error("the addon wrote " .. k .. " on the eye") end
    rawset(t, k, v)
  end })
  M.eyePoint = { "game" }
  _G.TimeManagerClockButton, _G.TimeManagerClockTicker = nil, nil
  _G.Minimap_Update, _G.MiniMapIndicatorFrame_UpdatePosition = M.noop, M.noop
  _G.Enum = { EditModeMinimapSetting = { HeaderUnderneath = 0 } }
  M.region, M.place, M.combat = opts.region or "Stormwind", opts.place or "Stormwind", false
  M.cvars = { rotateMinimap = opts.rotate and "1" or "0", timeMgrUseMilitaryTime = opts.clock12 and "0" or "1" }
  _G.GetZoneText = function() return M.region end
  _G.GetMinimapZoneText = function() return M.place end
  _G.InCombatLockdown = function() return M.combat end
  _G.C_CVar = {
    GetCVarBool = function(k) return M.cvars[k] == "1" end, SetCVar = function(k, v) M.cvars[k] = v end,
  }
  _G.hooksecurefunc = function(t, k, fn)
    if type(t) == "string" then t, k, fn = _G, t, k end
    local old = assert(t[k], "hook on a missing function")
    t[k] = function(...) old(...) fn(...) end
  end
end

function M.addClock()
  newFrame("Button", "TimeManagerClockButton")
  newFrame("FontString", "TimeManagerClockTicker")
end

-- Loads the addon's files in .toc order with a fresh game state.
-- opts.locale: the client language (default "enUS").
-- opts.settings: false for a client without the game's Settings panel.
function M.load(opts)
  opts = opts or {}
  M.events = {}
  M.checks = {}
  M.printed = {}
  M.settings = { registered = nil, opened = nil }
  _G[ADDON .. "DB"] = nil
  _G.SlashCmdList = {}
  _G.CreateFrame = newFrame
  buildMinimap(opts)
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

function M.slash(msg) _G.SlashCmdList.GFSMINIMAP(msg or "") end

-- The y offset of an element anchored to its page's top left (the page grows downwards).
function M.y(region)
  local p = region._points[1]
  return p and p[5]
end

return M
