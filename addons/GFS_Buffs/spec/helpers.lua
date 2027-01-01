-- A stubbed WoW API, enough to load the addon files and drive them through events.
-- The stub is strict: a widget method it does not know is missing, like on a plain frame of the
-- game. Add a real game method to NOOP or implement it; never make unknown methods succeed.
local M = {}

local ADDON = "GFS_Buffs"

M.noop = function() end
local NOOP = {}
for _, name in ipairs({
  "SetFrameStrata", "SetJustifyH", "SetMovable", "SetClampedToScreen", "RegisterForClicks", "SetBackdrop",
  "SetBackdropColor", "SetBackdropBorderColor", "SetFrameLevel", "SetAllPoints", "SetBlendMode", "SetWordWrap",
  "SetTexture", "SetChecked", "SetColorTexture", "SetHighlightTexture", "SetVertexColor", "StopMovingOrSizing",
  "SetScrollChild",
}) do NOOP[name] = true end

local FrameMethods = {}
local newFrame

function FrameMethods.SetScript(self, n, fn) self._scripts[n] = fn end
function FrameMethods.GetScript(self, n) return self._scripts[n] end
function FrameMethods.HookScript(self, n, fn) self._hooks[n] = fn end
function FrameMethods.RegisterUnitEvent(self, e) self:RegisterEvent(e) end
function FrameMethods.GetFrameLevel() return 1 end
function FrameMethods.StartMoving(self) self._moved = true end
function FrameMethods.GetPoint() return "TOPLEFT", nil, "TOPLEFT", 11, -22 end
function FrameMethods.ClearAllPoints(self) self._points = {} end
function FrameMethods.GetHeight(self) return self._h or 0 end
function FrameMethods.GetLeft(self) return self._left end
function FrameMethods.GetRight(self) return self._right end
function FrameMethods.GetTop(self) return self._top end
function FrameMethods.GetEffectiveScale(self) return self._scale or 1 end
function FrameMethods.SetTextScale(self, s) self._textScale = s end
function FrameMethods.GetUnboundedStringWidth(self) return #(self._text or "") * 6 end
function FrameMethods.GetChecked(self) return self._checked end
function FrameMethods.OverrideText(self, t) self._text = t end
function FrameMethods.SetupMenu(self, fn) self._menu = fn end
-- a secure button: the game refuses these in combat
local function secure(self)
  assert(not (M.combat and self._template == "SecureActionButtonTemplate"), "blocked in combat")
end
function FrameMethods.SetAttribute(self, k, v)
  secure(self)
  self._attributes[k] = v
end
function FrameMethods.SetShown(self, on)
  secure(self)
  self._shown = on and true or false
end
function FrameMethods.RegisterEvent(self, e)
  M.events[e] = M.events[e] or {}
  table.insert(M.events[e], self)
end
function FrameMethods.Show(self) secure(self) self._shown = true end
function FrameMethods.Hide(self) secure(self) self._shown = false end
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
function FrameMethods.SetAtlas(self, atlas) self._atlas = atlas end
function FrameMethods.GetRegions(self) return unpack(self._textures) end
function FrameMethods.GetObjectType(self) return self._kind end
function FrameMethods.GetDrawLayer(self) return self._layer end
function FrameMethods.SetDesaturated(self, on) self._grey = on end
function FrameMethods.CreateTexture(self, _, layer)
  local t = newFrame("Texture", nil, self)
  t._layer = layer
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
    _points = {}, _textures = {}, _fontStrings = {}, _attributes = {}, _template = template,
  }
  setmetatable(f, {
    __index = function(_, k)
      if FrameMethods[k] then return FrameMethods[k] end
      if NOOP[k] then return M.noop end
    end,
  })
  if name then _G[name] = f end
  if M.frames then M.frames[#M.frames + 1] = f end
  return f
end
M.newFrame = newFrame

-- The game's spells the tests use: { name, level, rank }. SECRET stands for a value hidden from addons.
M.SECRET = setmetatable({}, { __eq = function() error("compared a secret value") end })
M.SPELLS = {
  [1459] = { "Arcane Intellect", 1, "Rank 1" }, [1460] = { "Arcane Intellect", 14, "Rank 2" },
  [1461] = { "Arcane Intellect", 28, "Rank 3" }, [23028] = { "Arcane Brilliance", 56 },
  [168] = { "Frost Armor", 1 }, [7302] = { "Ice Armor", 30 }, [6117] = { "Mage Armor", 34 },
  [19740] = { "Blessing of Might", 4 }, [19742] = { "Blessing of Wisdom", 14 }, [20217] = { "Blessing of Kings", 20 },
  [25782] = { "Greater Blessing of Might", 52 }, [465] = { "Devotion Aura", 1 }, [7294] = { "Retribution Aura", 16 },
  [25780] = { "Righteous Fury", 16 },
  [13165] = { "Aspect of the Hawk", 10 }, [13163] = { "Aspect of the Monkey", 4 }, [5118] = { "Aspect of the Cheetah", 20 },
  [883] = { "Call Pet", 10 }, [982] = { "Revive Pet", 10 }, [2641] = { "Dismiss Pet", 10 }, [6991] = { "Feed Pet", 10 },
  [1539] = { "Feed Pet Effect", 1 }, [1494] = { "Track Beasts", 1 }, [2580] = { "Find Minerals", 1 },
  [8017] = { "Rockbiter Weapon", 1 }, [433] = { "Food", 1 }, [430] = { "Drink", 1 }, [1243] = { "Power Word: Fortitude", 1 },
  [2006] = { "Resurrection", 10, "Rank 1" }, [2008] = { "Ancestral Spirit", 12 }, [21562] = { "Prayer of Fortitude", 48 },
  [19705] = { "Well Fed", 1 }, [17538] = { "Elixir of the Mongoose", 1 }, [17628] = { "Supreme Power", 1 },
  [17626] = { "Flask of the Titans", 1 }, [25122] = { "Brilliant Wizard Oil", 1 }, [2379] = { "Speed", 1 },
  [467] = { "Thorns", 6 }, [1126] = { "Mark of the Wild", 1 },
}

-- A player or a pet of the tests' world.
function M.unit(token, fields)
  local u = { name = token, class = "WARRIOR", level = 40, auras = {}, player = true, guid = "guid-" .. token }
  for k, v in pairs(fields or {}) do u[k] = v end
  M.units[token] = u
  return u
end

function M.aura(id, source, left, duration)
  -- source "" for a caster the game does not name
  return { name = M.SPELLS[id][1], spellId = id, sourceUnit = source ~= "" and (source or "player") or nil,
    expirationTime = left and M.now + left or 0, duration = duration or 0 }
end

local function fieldOf(field, default)
  return function(token)
    local u = M.units[token]
    if not u then return nil end
    if u[field] == nil then return default end
    return u[field]
  end
end

local function world(opts)
  M.now, M.units, M.flags, M.book, M.bags, M.unusable = 1000, {}, {}, opts.book or {}, {}, {}
  M.noRange = nil
  M.tracking, M.happiness, M.weapon, M.enchanted, M.tooFar = {}, 3, nil, false, {}
  M.unit("player", { name = "Garzak", surname = "Barbecuivre", class = opts.class or "MAGE" })
  _G.GetTime = function() return M.now end
  _G.UIParent = newFrame("Frame")
  _G.GFS_ChatBar, _G.ChatFrame1Tab, _G.QuickJoinToastButton = nil, nil, nil
  _G.C_Texture = { GetAtlasInfo = function() return M.atlas end }
  M.atlas = { width = 64, height = 32 }
  _G.C_Secrets = { ShouldAurasBeSecret = function() return M.flags.secret == true end }
  _G.C_Timer = { After = function(_, fn) fn() end }
  _G.ChatFrame1 = newFrame("Frame")
  _G.ChatFrame1._left, _G.ChatFrame1._top, _G.ChatFrame1.buttonFrame = 35, 200, newFrame("Frame")
  _G.RAID_CLASS_COLORS = { MAGE = { colorStr = "ff3fc7eb" }, PRIEST = { colorStr = "ffffffff" } }
  _G.GameTooltip = newFrame("GameTooltip")
  for _, name in ipairs({ "SetOwner", "AddLine", "SetSpellByID" }) do rawset(_G.GameTooltip, name, M.noop) end
  rawset(_G.GameTooltip, "IsOwned", function() return false end)
  _G.UNKNOWNOBJECT = "Unknown"
  _G.Enum = { SpellBookSpellBank = { Player = 0 }, SpellBookItemType = { Spell = 1, Flyout = 4 },
    WeaponSlot = { MainHand = 0, OffHand = 1 } }
  _G.issecretvalue = function(v) return rawequal(v, M.SECRET) end
  _G.C_Spell = {
    GetSpellName = function(id) return M.SPELLS[id] and M.SPELLS[id][1] end,
    GetSpellTexture = function(id) return id end,
    GetSpellLevelLearned = function(id) return M.SPELLS[id][2] end,
    GetSpellSubtext = function(id) return M.SPELLS[id][3] or "" end,
    IsSpellUsable = function(id) return not M.unusable[id] end,
    IsSpellInRange = function(_, unit)
      if M.noRange then return nil end
      return not M.tooFar[unit]
    end,
  }
  _G.C_SpellBook = {
    GetNumSpellBookSkillLines = function() return 1 end,
    GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = #M.book } end,
    GetSpellBookItemInfo = function(slot)
      return { itemType = 1, spellID = M.book[slot], name = M.SPELLS[M.book[slot]][1] }
    end,
  }
  _G.C_UnitAuras = { GetUnitAuras = function(token) return M.units[token] and M.units[token].auras or {} end }
  _G.C_Item = {
    GetWeaponEnchantInfo = function(hand)
      if hand == 1 then return {} end
      local list = { { hasEnchant = true, enchantType = 1, enchantID = 1900 } } -- an enchanter's
      if M.enchanted then list[2] = { hasEnchant = true, enchantType = 2, enchantID = M.enchanted } end
      return list
    end,
    GetItemSpell = function(id)
      local spell = M.items[id] and M.items[id].spell
      if spell then return M.SPELLS[spell][1], spell end
    end,
    GetItemInfoInstant = function(id)
      local item = M.items[id] or {}
      return id, nil, nil, nil, nil, item.class, item.subclass
    end,
    GetItemInfo = function(id) return M.items[id].name, nil, 1, M.items[id].level end,
    GetItemNameByID = function(id) return M.items[id].name end,
    GetItemIconByID = function(id) return id end,
  }
  M.items = {}
  _G.C_Container = {
    GetContainerNumSlots = function(bag) return bag == 0 and #M.bags or 0 end,
    GetContainerItemID = function(_, slot) return M.bags[slot] end,
  }
  _G.C_PetInfo = {
    CanPetEatItem = function(id) return M.items[id].eaten == true end,
    GetPetHappiness = function() return M.happiness, 100, 0 end,
  }
  _G.C_Minimap = {
    GetNumTrackingTypes = function() return #M.tracking end,
    GetTrackingInfo = function(i) return M.tracking[i] end,
  }
  _G.GetInventoryItemID = function(_, slot) return slot == 16 and M.weapon or nil end
  _G.IsInRaid = function() return M.flags.raid == true end
  local function members(prefix)
    local n = 0
    while M.units[prefix .. (n + 1)] do n = n + 1 end
    return n
  end
  _G.GetNumGroupMembers = function() return members("raid") end
  _G.GetNumSubgroupMembers = function() return members("party") end
  for _, name in ipairs({ "IsMounted", "IsResting", "IsStealthed", "IsShiftKeyDown" }) do
    _G[name] = function() return M.flags[name] == true end
  end
  _G.UnitExists = function(token) return M.units[token] ~= nil end
  _G.UnitName = function(token) local u = M.units[token] if u then return u.name, u.surname end end
  _G.UnitClass = function(token) local u = M.units[token] if u then return u.class, u.class end end
  _G.UnitLevel = fieldOf("level")
  _G.UnitGUID = fieldOf("guid")
  _G.UnitIsPlayer = fieldOf("player", false)
  _G.UnitIsDead = fieldOf("dead", false)
  _G.UnitIsDeadOrGhost = fieldOf("dead", false)
  _G.UnitIsGhost = fieldOf("ghost", false)
  _G.UnitHasIncomingResurrection = fieldOf("rising", false)
  _G.GetUnitSpeed = fieldOf("speed", 0)
  _G.UnitIsConnected = fieldOf("connected", true)
  _G.UnitIsVisible = fieldOf("visible", true)
  _G.UnitIsPVP = fieldOf("pvp", false)
  _G.UnitAffectingCombat = fieldOf("fighting", false)
  _G.UnitIsFeignDeath = fieldOf("feign", false)
  _G.UnitOnTaxi = fieldOf("taxi", false)
  _G.UnitInVehicle = fieldOf("vehicle", false)
  _G.UnitCastingInfo = fieldOf("casting")
  _G.UnitChannelInfo = fieldOf("channel")
  _G.UnitCanAssist = function(_, token) return M.units[token] ~= nil and not M.units[token].hostile end
  M.distance, M.behind = {}, {} -- by unit: yards, and behind the camera
  _G.CheckInteractDistance = function(token, index) return (M.distance[token] or 5) <= (index == 4 and 28 or 10) end
  _G.C_NamePlateManager = { IsNamePlateUnitBehindCamera = function(token) return M.behind[token] == true end }
  _G.UnitInParty = function(token) return token:find("^party") ~= nil end
  _G.UnitInRaid = function(token) return token:find("^raid") and 1 or nil end
  _G.UnitIsUnit = function(a, b) return M.units[a] ~= nil and M.units[a] == M.units[b] end
end

-- Logs in, then waits until the button has looked.
function M.login()
  M.fire("PLAYER_LOGIN")
  M.fire("PLAYER_ENTERING_WORLD")
  M.wait(10)
end

function M.wait(seconds)
  M.now = M.now + seconds
  for _, f in ipairs(M.frames) do
    if f._scripts.OnUpdate then f._scripts.OnUpdate(f, seconds) end
  end
end

-- Auras changed: the game says so.
function M.auras(token, list, update)
  M.units[token].auras = list
  M.fire("UNIT_AURA", token, update or { isFullUpdate = false })
end

function M.button() return _G.GFS_BuffsButton end

-- What a click casts, nil while the button is hidden.
function M.click(suffix)
  local b = M.button()
  if not b._shown then return nil end
  suffix = suffix or "1"
  local a = b._attributes
  return a["*spell" .. suffix] or a["*macrotext" .. suffix], a["*unit" .. suffix]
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
  _G[ADDON .. "DB"], _G[ADDON .. "CharDB"] = opts.account, opts.char
  M.frames = {}
  world(opts)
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
  for file in toc:gmatch("\n([%w_\\]+%.lua)") do
    file = file:gsub("\\", "/")
    local chunk = assert(loadfile(ADDON .. "/" .. file))
    chunk(ADDON, ns)
  end
  M.fire("ADDON_LOADED", ADDON)
  return ns
end

function M.fire(event, ...)
  for _, f in ipairs(M.events[event] or {}) do f._scripts.OnEvent(f, event, ...) end
end

function M.slash(msg) _G.SlashCmdList.GFSBUFFS(msg or "") end

-- The y offset of an element anchored to its page's top left (the page grows downwards).
function M.y(region)
  local p = region._points[1]
  return p and p[5]
end

return M
