-- A stubbed WoW API, enough to load the addon files and drive them through events.
-- The stub is strict: a widget method it does not know is missing, like on a plain frame of the
-- game. Add a real game method to NOOP or implement it; never make unknown methods succeed.
local M = {}

local ADDON = "GFS_Quests"

M.noop = function() end
local NOOP = {}
for _, name in ipairs({
  "SetFrameStrata", "SetJustifyH", "SetAllPoints", "SetBlendMode", "RegisterForClicks", "SetHitRectInsets",
  "SetMinMaxValues", "EnableMouse", "SetTexture", "SetVertexColor", "SetFrameLevel", "SetHighlightTexture",
  "SetValueStep", "SetObeyStepOnDrag",
}) do NOOP[name] = true end

local FrameMethods = {}
local newFrame

function FrameMethods.SetScript(self, n, fn) self._scripts[n] = fn end
function FrameMethods.GetScript(self, n) return self._scripts[n] end
function FrameMethods.HookScript(self, n, fn) self._hooks[n] = fn end
function FrameMethods.SetHeight(self, h) self._h = h end
function FrameMethods.GetHeight(self) return self._h or 0 end
function FrameMethods.GetWidth(self) return self._w or 0 end
function FrameMethods.GetParent(self) return self._parent end
function FrameMethods.SetParent(self, p) self._parent = p end
function FrameMethods.GetNumPoints(self) return #self._points end
function FrameMethods.GetPoint(self, i) return unpack(self._points[i or 1] or {}) end
function FrameMethods.SetShown(self, on) self._shown = on and true or false end
function FrameMethods.SetMouseClickEnabled(self, on) self._clicks = on end
function FrameMethods.SetAlpha(self, a) self._alpha = a end
function FrameMethods.SetAtlas(self, a) self._atlas = a end
function FrameMethods.SetDesaturated(self, on) self._grey = on end
function FrameMethods.IsProtected() return false end
function FrameMethods.IsMouseOver(self) return self._over == true end
function FrameMethods.GetEffectiveScale() return 1 end
function FrameMethods.EnableMouseWheel(self, on) self._wheel = on end
function FrameMethods.SetScrollChild(self, c) self._child = c end
function FrameMethods.SetVerticalScroll(self, v) self._scroll = v end
function FrameMethods.SetClampRectInsets(self, ...) self._insets = { ... } end
function FrameMethods.SetDesaturated(self, on) self._grey = on end
function FrameMethods.ClearAllPoints(self) self._points = {} end
function FrameMethods.SetChecked(self, on) self._checked = on end
function FrameMethods.GetChecked(self) return self._checked end
function FrameMethods.SetValue(self, v)
  self._value = v
  if self._scripts.OnValueChanged then self._scripts.OnValueChanged(self, v) end
end
function FrameMethods.RegisterEvent(self, e)
  M.events[e] = M.events[e] or {}
  table.insert(M.events[e], self)
end
function FrameMethods.Show(self) self._shown = true end
function FrameMethods.Hide(self) self._shown = false end
function FrameMethods.IsShown(self) return self._shown end
-- one anchor per point, like the game
function FrameMethods.SetPoint(self, point, ...)
  local anchor = { point, ... }
  for i, p in ipairs(self._points) do
    if p[1] == point then self._points[i] = anchor return end
  end
  self._points[#self._points + 1] = anchor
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
  M.printed, M.warned = {}, {} -- in the chat, in the middle of the screen
  _G.UIErrorsFrame = {
    AddExternalWarningMessage = function(_, text) M.warned[#M.warned + 1] = text end,
  }
  M.settings = { registered = nil, opened = nil }
  _G[ADDON .. "DB"] = opts.db
  _G[ADDON .. "CharDB"] = opts.char
  M.timers = {}
  _G.C_Timer = { After = function(_, fn) table.insert(M.timers, fn) end }
  M.world(opts)
  M.tooltips()
  _G.SlashCmdList = {}
  _G.CreateFrame = newFrame
  _G.C_Texture = { GetAtlasInfo = function() return { width = 64, height = 32 } end }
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

  -- the world map: M.shownMap is the map on it, nil while it is closed
  M.shownMap, M.level, M.pins, M.offered = nil, 10, {}, {}
  _G.GFS_MapBar = opts.bar
  _G.UIParent = newFrame("Frame")
  _G.HBD_PINS_WORLDMAP_SHOW_CONTINENT = 2
  _G.WorldMapFrame = newFrame("Frame")
  rawset(_G.WorldMapFrame, "IsVisible", function() return M.shownMap ~= nil end)
  rawset(_G.WorldMapFrame, "GetMapID", function() return M.shownMap end)
  rawset(_G.WorldMapFrame, "OnMapChanged", M.noop)
  _G.LibStub = function()
    return {
      RemoveAllWorldMapIcons = function() M.pins = {} end,
      AddWorldMapIconMap = function(_, _, icon, map, x, y, flag, level)
        table.insert(M.pins, { icon = icon, map = map, x = x, y = y, flag = flag, level = level })
      end,
    }
  end
  _G.UnitLevel = function() return M.level end
  _G.UnitFactionGroup = function() return "Alliance" end
  _G.UnitQuestTrivialLevelRange = function() return 5 end
  _G.C_QuestLine = { GetAvailableQuestLines = function() return M.offered end }
  _G.GetProfessions = function() return 1, nil, 2 end
  _G.GetProfessionInfo = function(i)
    if i == 2 then return "Skinning", 0, 50, 75, 0, 0, 393 end
    return "Mining", 0, 1, 75, 0, 0, 186
  end
  _G.C_Reputation = { GetFactionDataByID = function(id) return id == 72 and { currentStanding = 3000 } or nil end }
  _G.IsPlayerSpell = function(id) return id == 33388 end

  local ns = {}
  M.requested = {}
  local toc = assert(io.open(ADDON .. "/" .. ADDON .. ".toc")):read("*a")
  for file in toc:gmatch("\n([%w_/\\]+%.lua)") do
    file = file:gsub("\\", "/")
    if not file:find("^Libs/") then
      local chunk = assert(loadfile(ADDON .. "/" .. file))
      chunk(ADDON, ns)
      -- the tests have their own quests, unless they ask for the addon's data
      if file == "Data.lua" and not opts.realData then
        ns.Data = opts.data or { quests = {}, items = {}, starts = {}, races = {} }
        ns.Data.instances = ns.Data.instances or {}
        ns.Data.offers = ns.Data.offers or {}
      end
    end
  end
  M.fire("ADDON_LOADED", ADDON)
  return ns
end

function M.runTimers()
  for _ = 1, 20 do
    local due = M.timers
    if #due == 0 then return end
    M.timers = {}
    for _, fn in ipairs(due) do fn() end
  end
end

---------------------------------------------------------------------------
-- Maps, quests and bags. Tests change M.map, M.log, M.watched, M.markers, M.questMap, M.done, M.bag.
---------------------------------------------------------------------------
-- 10 and 20 are zones, 11 a cave in 10, 31 and 30 the floors of a dungeon
M.MAPS = {
  [1] = { name = "Continent", mapType = 2, parentMapID = 0 },
  [10] = { name = "Westfall", mapType = 3, parentMapID = 1 },
  [11] = { name = "A mine", mapType = 5, parentMapID = 10 },
  [20] = { name = "Duskwood", mapType = 3, parentMapID = 1 },
  [30] = { name = "The Deadmines", mapType = 4, parentMapID = 10 },
  [31] = { name = "The Deadmines", mapType = 4, parentMapID = 10 },
}

local function index(list, id)
  for i, v in ipairs(list) do if v == id then return i end end
end

function M.world(opts)
  M.map, M.log, M.watched, M.markers, M.questMap = 10, {}, {}, {}, {}
  M.done, M.bag, M.special, M.sorted, M.taxi = {}, {}, {}, 0, false
  M.instance, M.zoneText = nil, "" -- M.instance: { name, type, ID }
  local function quest(id)
    for _, q in ipairs(M.log) do if q.questID == id then return q end end
  end
  _G.C_Map = {
    GetBestMapForUnit = function() return M.map end,
    GetMapInfo = function(id) return M.MAPS[id] end,
    GetAreaInfo = function(id) return "Area " .. id end,
    GetMapGroupID = function(id) return (id == 30 or id == 31) and 7 or nil end,
    GetMapGroupMembersInfo = function() return { { mapID = 30 }, { mapID = 31 } } end,
  }
  _G.C_QuestLog = {
    GetNumQuestLogEntries = function() return #M.log, #M.log end,
    GetInfo = function(i) return M.log[i] end,
    IsOnQuest = function(id) return quest(id) ~= nil end,
    ReadyForTurnIn = function(id) return quest(id) and quest(id).ready or nil end,
    IsComplete = function(id) return quest(id) ~= nil and quest(id).ready == true end,
    IsQuestFlaggedCompleted = function(id) return M.done[id] == true end,
    GetNumQuestWatches = function() return #M.watched end,
    GetQuestIDForQuestWatchIndex = function(i) return M.watched[i] end,
    AddQuestWatch = function(id) table.insert(M.watched, id) return true end,
    RemoveQuestWatch = function(id) table.remove(M.watched, index(M.watched, id)) return true end,
    SortQuestWatches = function() M.sorted = M.sorted + 1 end,
    GetQuestTagInfo = function(id) return quest(id) and quest(id).tag and { tagID = quest(id).tag } or nil end,
    GetQuestsOnMap = function(map) return M.markers[map] end,
    GetQuestObjectives = function(id) return quest(id) and quest(id).objectives or {} end,
    GetTitleForQuestID = function(id) return quest(id) and quest(id).title end,
    RequestLoadQuestByID = function(id) table.insert(M.requested, id) end,
    GetQuestDifficultyLevel = function(id) return quest(id) and quest(id).level or 0 end,
  }
  _G.GetQuestUiMapID = function(id) return M.questMap[id] or 0 end
  _G.GetQuestLogSpecialItemInfo = function(i) return M.special[i] end
  _G.GetQuestDifficultyColor = function(level) return { r = level / 100, g = 0.5, b = 0 } end
  _G.GetInstanceInfo = function()
    local i = M.instance or { "Continent", "none", 1 }
    return i[1], i[2], 0, "", 5, 0, false, i[3]
  end
  _G.GetRealZoneText = function() return M.zoneText end
  _G.UnitOnTaxi = function() return M.taxi end
  _G.UnitRace = function() return "Human", "Human", 1 end
  _G.UnitClass = function() return "Paladin", "PALADIN", 2 end
  -- items: [id] = { name, class, bind }
  M.items = opts.items or {}
  _G.C_Container = {
    GetContainerNumSlots = function(bag) return bag == 0 and #M.bag or 0 end,
    GetContainerItemID = function(_, slot) return M.bag[slot] end,
  }
  _G.C_Item = {
    GetItemNameByID = function(id) return M.items[id] and M.items[id][1] end,
    GetItemInfoInstant = function(id) return id, "", "", "", 0, M.items[id] and M.items[id][2] end,
    GetItemInfo = function(id)
      local bind = M.items[id] and M.items[id][3]
      return "", "", 1, 1, 1, "", "", 1, "", 0, 0, 0, 0, bind
    end,
    GetItemCount = function(id) return index(M.bag, id) and 1 or 0 end,
  }
  _G.hooksecurefunc = function(t, name, fn)
    local old = assert(t[name], "hook of a missing function " .. name)
    rawset(t, name, function(...)
      local out = { old(...) }
      fn(...)
      return unpack(out)
    end)
  end
end

function M.quest(id, fields)
  local q = { questID = id, title = "Quest " .. id, level = 10, isHeader = false }
  for k, v in pairs(fields or {}) do q[k] = v end
  return q
end
function M.header(title) return { title = title, isHeader = true, questID = 0 } end

---------------------------------------------------------------------------
-- Tooltips: M.hover(id) shows an item's tooltip and returns GameTooltip, its lines in ._lines
---------------------------------------------------------------------------
function M.tooltips()
  local function make(name)
    local t = newFrame("GameTooltip", name)
    t._lines = {}
    rawset(t, "GetName", function() return name end)
    rawset(t, "AddDoubleLine", function(self, l, r2, ...) table.insert(self._lines, { l, r2, ... }) end)
    rawset(t, "AddLine", function(self, l) table.insert(self._lines, { l }) end)
    rawset(t, "SetOwner", function(self, owner) self._lines, self._owner = {}, owner end)
    rawset(t, "IsOwned", function(self, owner) return self._owner == owner end)
    return t
  end
  make("GameTooltip")
  make("ItemRefTooltip")
  _G.Enum = { TooltipDataType = { Item = 0 } }
  _G.TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) M.itemTooltip = fn end }
end

function M.hover(id)
  local t = _G.GameTooltip
  t._lines = {}
  M.itemTooltip(t, { id = id })
  return t
end

---------------------------------------------------------------------------
-- The game's list of tracked quests: sections of the given heights, in a frame `height` high
---------------------------------------------------------------------------
function M.tracker(height, sections, anchor)
  local t = newFrame("Frame", "ObjectiveTrackerFrame")
  t:SetSize(260, height)
  t:SetPoint(unpack(anchor or { "TOPRIGHT", nil, "TOPRIGHT", -5, -200 }))
  rawset(t, "topModulePadding", 38)
  rawset(t, "moduleSpacing", 10)
  rawset(t, "Header", newFrame("Frame", nil, t))
  rawset(t.Header, "MinimizeButton", newFrame("Button", nil, t.Header))
  rawset(t, "NineSlice", newFrame("Frame", nil, t))
  t._scripts.OnSizeChanged = function() M.redrawn = true end
  M.gameHeight = height
  rawset(t, "UpdateHeight", function(self) self:SetHeight(M.gameHeight) end)
  rawset(t, "UpdateHeaderPosition", function() end)
  rawset(t, "SetPointBase", FrameMethods.SetPoint)
  local modules = {}
  for i, h in ipairs(sections) do
    local m = newFrame("Frame", nil, t)
    m:SetSize(260, h)
    m:SetPoint("TOP", i == 1 and t or modules[i - 1], i == 1 and "TOP" or "BOTTOM", 0, i == 1 and -38 or -10)
    m:SetPoint("LEFT", t, "LEFT", 0, 0)
    modules[i] = m
  end
  rawset(t, "modules", modules)
  M.editing = false
  _G.EditModeManagerFrame = { IsEditModeActive = function() return M.editing end }
  M.editEvents = {}
  _G.EventRegistry = { RegisterCallback = function(_, event, fn) M.editEvents[event] = fn end }
  local function font(name)
    _G[name] = {
      _object = name .. "Game",
      GetFontObject = function(self) return self._object end,
      SetFontObject = function(self, o) self._object = o end,
      GetFont = function(self)
        return "file", type(self._object) == "string" and tonumber(self._object:match("%d+$")) or 12, ""
      end,
    }
  end
  font("ObjectiveTrackerLineFont")
  font("ObjectiveTrackerHeaderFont")
  for size = 12, 22 do _G["ObjectiveTrackerFont" .. size] = "font" .. size end
  _G.ObjectiveTrackerFont12 = { GetFontObjectForAlphabet = function()
    return { GetFont = function() return "file", 12, "" end }
  end }
  _G.CreateFontFamily = function(_, members) return "small" .. members[1].height end
  _G.ObjectiveTrackerManager = { SetTextSize = function(_, size)
    _G.ObjectiveTrackerLineFont:SetFontObject("game" .. size)
    _G.ObjectiveTrackerHeaderFont:SetFontObject("game" .. size + 2)
  end }
  return t
end

function M.fire(event, ...)
  for _, f in ipairs(M.events[event] or {}) do f._scripts.OnEvent(f, event, ...) end
end

function M.slash(msg) _G.SlashCmdList.GFSQUESTS(msg or "") end

-- The y offset of an element anchored to its page's top left (the page grows downwards).
function M.y(region)
  local p = region._points[1]
  return p and p[5]
end

return M
