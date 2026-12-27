-- A stubbed WoW API, enough to load the addon files and drive them through events.
-- The stub is strict: a widget method it does not know is missing, like on a plain frame of the
-- game. Add a real game method to NOOP or implement it; never make unknown methods succeed.
local M = {}

local ADDON = "__ADDON__"

M.noop = function() end
local NOOP = {}
for _, name in ipairs({
  "SetFrameStrata", "SetJustifyH",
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
  _G[ADDON .. "DB"] = nil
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
  for file in toc:gmatch("\n([%w_/]+%.lua)") do
    local chunk = assert(loadfile(ADDON .. "/" .. file))
    chunk(ADDON, ns)
  end
  M.fire("ADDON_LOADED", ADDON)
  return ns
end

function M.fire(event, ...)
  for _, f in ipairs(M.events[event] or {}) do f._scripts.OnEvent(f, event, ...) end
end

function M.slash(msg) _G.SlashCmdList.__UPPER__(msg or "") end

-- The y offset of an element anchored to its page's top left (the page grows downwards).
function M.y(region)
  local p = region._points[1]
  return p and p[5]
end

return M
