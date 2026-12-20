-- A stubbed WoW API, enough to load the addon files and drive them through events.
-- The stub is strict: a widget method it does not know is missing, like on a plain frame of the
-- game. Add a real game method to NOOP or implement it; never make unknown methods succeed.
local M = {}

local ADDON = "__ADDON__"

M.noop = function() end
local NOOP = {}
for _, name in ipairs({
  "SetFrameStrata",
}) do NOOP[name] = true end

local FrameMethods = {}
function FrameMethods.SetScript(self, n, fn) self._scripts[n] = fn end
function FrameMethods.GetScript(self, n) return self._scripts[n] end
function FrameMethods.RegisterEvent(self, e)
  M.events[e] = M.events[e] or {}
  table.insert(M.events[e], self)
end
function FrameMethods.Show(self) self._shown = true end
function FrameMethods.Hide(self) self._shown = false end
function FrameMethods.IsShown(self) return self._shown end

local function newFrame(kind, name, parent)
  local f = { _kind = kind, _name = name, _parent = parent, _scripts = {}, _shown = true }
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
function M.load(opts)
  opts = opts or {}
  M.events = {}
  M.printed = {}
  _G[ADDON .. "DB"] = nil
  _G.SlashCmdList = {}
  _G.CreateFrame = newFrame
  _G.GetLocale = function() return opts.locale or "enUS" end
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

return M
