-- The rolls: saved settings, the data model, the loot history API, events, and the setters of the settings.
local ADDON, ns = ...

local RC = CreateFrame("Frame")
ns.RC = RC

local DEFAULTS = {
  maxHistory = 200,
  debug = false,
  attach = true,
  listAlways = true,
  source = "auto", -- "auto" | "api" | "chat"
  advice = true,
  -- list of recent rolls (Feed.lua)
  feed = true,
  feedOpen = false,
  feedSize = 20,  -- rolls kept in the list
  feedVisible = 5, -- boxes shown at once (the scroll bar goes through the rest)
  feedV = "auto", -- the list opens "up" / "down" / "auto" (from where the button is)
  feedH = "auto", -- and "left" / "right" / "auto"
}

-- Class of a group member by name (used when the data source doesn't give it)
local function ClassOf(name)
  if not name then return end
  local short = ns.ShortName(name)
  if UnitName("player") == short then return (select(2, UnitClass("player"))) end
  local prefix = IsInRaid() and "raid" or "party"
  for i = 1, GetNumGroupMembers() do
    local unit = prefix .. i
    if UnitName(unit) == short then return (select(2, UnitClass(unit))) end
  end
end

---------------------------------------------------------------------------
-- Roll state mapping (C_LootHistory enum -> our state names)
---------------------------------------------------------------------------
local stateMap
local function BuildStateMap()
  local E = Enum and Enum.EncounterLootDropRollState
  if E then
    stateMap = {}
    if E.NeedMainSpec then stateMap[E.NeedMainSpec] = "need" end
    if E.NeedOffSpec then stateMap[E.NeedOffSpec] = "need" end
    if E.Transmog then stateMap[E.Transmog] = "transmog" end
    if E.Greed then stateMap[E.Greed] = "greed" end
    if E.NoRoll then stateMap[E.NoRoll] = "pending" end
    if E.Pass then stateMap[E.Pass] = "pass" end
  else
    -- Values used by the Retail client when the Enum table is absent
    stateMap = { [0] = "need", [1] = "need", [2] = "transmog", [3] = "greed", [4] = "pending", [5] = "pass" }
  end
end

---------------------------------------------------------------------------
-- Data model
--   GFS_RollDB.history = array of drops, oldest first
--   drop = { key, link, itemID, time, encounterName, winner, allPassed,
--            rolls = { { name, class, state, roll, winner }, ... } }
--   RC.active[rollID] = { link, itemID, start, dropKey, ended }
---------------------------------------------------------------------------
RC.index = {}
RC.active = {}

-- The loot history API is used when the client has it, unless the chat was chosen.
function RC:UseAPI()
  if GFS_RollDB.settings.source == "chat" then return false end
  return C_LootHistory ~= nil and C_LootHistory.GetSortedInfoForDrop ~= nil
end

-- The source in use: "api" or "chat".
function RC:Source() return self:UseAPI() and "api" or "chat" end

-- Forgets the oldest drops past the history's size.
function RC:TrimHistory()
  local h = GFS_RollDB.history
  while #h > GFS_RollDB.settings.maxHistory do
    local old = table.remove(h, 1)
    if self.index[old.key] == old then self.index[old.key] = nil end -- a newer drop may have taken its key
  end
end

function RC:NewDrop(key, link)
  local d = { key = key, link = link, itemID = ns.ItemID(link), time = time(), rolls = {} }
  local h = GFS_RollDB.history
  h[#h + 1] = d
  self:TrimHistory()
  self.index[key] = d
  self:LinkActiveRoll(d)
  return d
end

-- Tie a new drop to the oldest active roll for the same item that has none yet
function RC:LinkActiveRoll(d)
  local best
  for rollID, a in pairs(self.active) do
    if not a.dropKey and a.itemID == d.itemID and (not best or a.start < self.active[best].start) then
      best = rollID
    end
  end
  if best then
    self.active[best].dropKey = d.key
    d.rollID = best
  end
end

-- A recent drop for this item that is not tied to a roll frame yet
function RC:FindUnlinkedDrop(itemID)
  local h = GFS_RollDB.history
  for i = #h, math.max(1, #h - 30), -1 do
    local d = h[i]
    if d.itemID == itemID and not d.rollID and not d.winner and not d.allPassed
      and not d.test and time() - d.time < 300 then
      return d
    end
  end
end

-- How many rolls are known to be going on, for the diagnostics.
function RC:ActiveCount()
  local n = 0
  for _ in pairs(self.active) do n = n + 1 end
  return n
end

function RC:DropForRoll(rollID)
  local a = self.active[rollID]
  return a and a.dropKey and self.index[a.dropKey]
end

function RC:SetRoll(d, name, class, state, roll, winner)
  if not name then return end
  local r
  for _, x in ipairs(d.rolls) do
    if x.name == name then r = x break end
  end
  if not r then
    r = { name = name }
    d.rolls[#d.rolls + 1] = r
  end
  r.class = class or r.class or ClassOf(name)
  if state then r.state = state end
  if roll then r.roll = roll end
  if winner then r.winner = true end
end

function RC:Changed(d) ns.OnDropChanged(d) end

---------------------------------------------------------------------------
-- Source 1: C_LootHistory (preferred). Source 2, the chat, is in Chat.lua.
---------------------------------------------------------------------------

-- Is the saved drop d the one the game tells about? The history outlives the session, and nothing says that
-- the game never gives a boss's loot the same key again: another item, or a decided roll that is open again,
-- is another drop.
local function SameDrop(d, info)
  if d.itemID ~= ns.ItemID(info.itemHyperlink) then return false end
  local decided = info.winner ~= nil or info.allPassed == true
  return decided or not (d.winner or d.allPassed)
end

function RC:ReadDrop(encounterID, lootListKey)
  if not (C_LootHistory and C_LootHistory.GetSortedInfoForDrop) then return end
  local info = C_LootHistory.GetSortedInfoForDrop(encounterID, lootListKey)
  if not info or not info.itemHyperlink then return end

  local key = "api:" .. encounterID .. ":" .. lootListKey
  local d = self.index[key]
  if not d or not SameDrop(d, info) then d = self:NewDrop(key, info.itemHyperlink) end

  if not d.encounterName and C_LootHistory.GetInfoForEncounter then
    local enc = C_LootHistory.GetInfoForEncounter(encounterID)
    d.encounterName = enc and enc.encounterName
  end

  for _, ri in ipairs(info.rollInfos or {}) do
    self:SetRoll(d, ri.playerName, ri.playerClass, stateMap[ri.state] or "pending", ri.roll, ri.isWinner)
  end
  if info.winner and info.winner.playerName then d.winner = info.winner.playerName end
  if info.allPassed then d.allPassed = true end

  ns.Debug("drop", key, d.link, #d.rolls .. " rolls", d.winner or "")
  self:Changed(d)
end

function RC:ReadEncounter(encounterID)
  if not (C_LootHistory and C_LootHistory.GetSortedDropsForEncounter) then return end
  for _, drop in ipairs(C_LootHistory.GetSortedDropsForEncounter(encounterID) or {}) do
    if drop.lootListKey then self:ReadDrop(encounterID, drop.lootListKey) end
  end
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local events = {}

function events.ADDON_LOADED(name)
  if name ~= ADDON then return end
  GFS_RollDB = GFS_RollDB or {}
  GFS_RollDB.history = GFS_RollDB.history or {}
  GFS_RollDB.settings = GFS_RollDB.settings or {}
  for k, v in pairs(DEFAULTS) do
    if GFS_RollDB.settings[k] == nil then GFS_RollDB.settings[k] = v end
  end
  GFS_RollDB.settings.resultTime = nil -- an old setting (the bar now leaves with the roll window)
  for _, d in ipairs(GFS_RollDB.history) do
    d.rollID = nil -- roll IDs don't survive a reload
    RC.index[d.key] = d
  end
  RC:UnregisterEvent("ADDON_LOADED")
end

function events.PLAYER_LOGIN()
  BuildStateMap()
  RC:BuildChatPatterns()
  ns.ApplyRollPosition()
  ns.ApplyAlertPosition()
  ns.InitFeed()
  ns.BuildOptions()
  for _, event in ipairs({ "START_LOOT_ROLL", "CANCEL_LOOT_ROLL", "CHAT_MSG_LOOT", "LOOT_HISTORY_UPDATE_DROP",
    "LOOT_HISTORY_UPDATE_ENCOUNTER" }) do
    pcall(RC.RegisterEvent, RC, event) -- a name unknown to the client would error
  end
end

function events.START_LOOT_ROLL(rollID)
  local link = ns.Try(GetLootRollItemLink, rollID) -- some legacy globals error on the Forever client
  local a = { link = link, itemID = ns.ItemID(link), start = GetTime() }
  RC.active[rollID] = a
  local d = a.itemID and RC:FindUnlinkedDrop(a.itemID)
  if d then
    a.dropKey = d.key
    d.rollID = rollID
  end
  ns.Debug("START_LOOT_ROLL", rollID, link or "?")
  ns.RefreshRollFramesSoon()
end

function events.CANCEL_LOOT_ROLL(rollID)
  local a = RC.active[rollID]
  if a then
    a.ended = true
    -- keep it a little longer: the "won" message arrives after the roll ends
    C_Timer.After(60, function()
      if RC.active[rollID] == a then RC.active[rollID] = nil end
    end)
  end
  ns.Debug("CANCEL_LOOT_ROLL", rollID)
end

function events.LOOT_HISTORY_UPDATE_DROP(...)
  if RC:UseAPI() then RC:ReadDrop(...) end
  ns.Debug("LOOT_HISTORY_UPDATE_DROP", ...)
end

function events.LOOT_HISTORY_UPDATE_ENCOUNTER(...)
  if RC:UseAPI() then RC:ReadEncounter(...) end
  ns.Debug("LOOT_HISTORY_UPDATE_ENCOUNTER", ...)
end

function events.CHAT_MSG_LOOT(msg)
  if not RC:UseAPI() then RC:OnChatLoot(msg) end
end

RC:SetScript("OnEvent", function(_, event, ...) events[event](...) end)
RC:RegisterEvent("ADDON_LOADED")
RC:RegisterEvent("PLAYER_LOGIN")

---------------------------------------------------------------------------
-- Settings changes, shared by the slash commands and the options panel
---------------------------------------------------------------------------
function ns.SetDebug(v)
  GFS_RollDB.settings.debug = v and true or false
end

function ns.SetListAlways(v)
  GFS_RollDB.settings.listAlways = v and true or false
  ns.ApplyListSetting(GFS_RollDB.settings.listAlways)
end

function ns.SetAttach(v)
  GFS_RollDB.settings.attach = v and true or false
  if not v then ns.HideAllBars() end
  ns.RefreshRollFrames()
end

function ns.SetSource(v)
  GFS_RollDB.settings.source = v
end

function ns.SetMaxHistory(n)
  GFS_RollDB.settings.maxHistory = n
  RC:TrimHistory()
  ns.RenderHistory()
end

function ns.ClearHistory()
  wipe(GFS_RollDB.history)
  wipe(RC.index)
  for _, a in pairs(RC.active) do a.dropKey = nil end -- a roll going on is tied to its next drop
  ns.RenderHistory()
  ns.FeedRefresh()
end
