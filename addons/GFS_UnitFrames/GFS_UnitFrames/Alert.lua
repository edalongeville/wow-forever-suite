-- The bell that rings when someone in the group gets a debuff the player can dispel.
--
-- In combat an addon may not know which debuffs a unit has. The game can ring by itself instead
-- (C_UnitAuras.AddAuraSound), but only for a given unit and a given spell, handed over beforehand.
-- So the addon remembers the debuffs it sees while the game lets it read them, and hands those over.
local _, ns = ...
local Try, Plain = ns.Try, ns.Plain

local Alert = {}
ns.Alert = Alert

-- The sounds to choose from, the first by default: files of the game, by their ID (the game can only ring by itself
-- with a file). Their names are in Locales.lua. IDs from the community's list of the game's files.
Alert.SOUNDS = {
  { "BELL", 568154 }, -- Sound/Spells/ShaysBell
  { "BELL_ELF", 566558 }, -- Sound/Doodad/BellTollNightElf
  { "BELL_ALLIANCE", 566564 }, -- Sound/Doodad/BellTollAlliance
  { "ALARM", 567458 }, -- Sound/Interface/AlarmClockWarning3
  { "ALARM_LONG", 567436 }, -- Sound/Interface/AlarmClockWarning1
  { "READY", 567478 }, -- Sound/Interface/LevelUp2, the ready check's
  { "RAID", 567397 }, -- Sound/Interface/RaidWarning
  { "FLAG", 569200 }, -- Sound/Spells/PVPFlagTaken
  { "WHISTLE", 569205 }, -- Sound/Spells/JennysWhistle
  { "WHISPER", 567421 }, -- Sound/Interface/iTellMessage
}
local CHANNEL = "Master" -- heard with the sound effects off too
local THROTTLE = 2 -- seconds: a debuff that comes back at once does not ring again

local UNITS = { "player", "party1", "party2", "party3", "party4" }
local WATCHED = {}
for _, unit in ipairs(UNITS) do WATCHED[unit] = true end

local handed = {} -- unit -> { [spellID] = the game's ID of the sound }
Alert.handed = handed

local handedSound -- the file of the sounds in there

-- The file chosen.
function Alert.Sound()
  for _, sound in ipairs(Alert.SOUNDS) do
    if sound[2] == ns.account.soundFile then return sound[2] end
  end
  return Alert.SOUNDS[1][2]
end

function Alert.Play() Try(PlaySoundFile, Alert.Sound(), CHANNEL) end

-- The debuff types the character can dispel now: what its spells are known to remove, and what the
-- game was seen to call removable (Forever has types of its own).
function Alert.Types()
  local types, known = {}, ns.Dispel.Known()
  if not known then return types end
  for _, id in pairs(known) do
    for _, name in ipairs(ns.CURES[id] or {}) do types[name] = true end
  end
  if not ns.Dispel.IsPet() then
    for name in pairs(ns.db.cures) do types[name] = true end
  end
  return types
end

-- The game takes no sound under its addon restrictions: combat, boss, some maps...
local function canHandOver()
  if InCombatLockdown() then return false end
  local isActive = C_RestrictedActions and C_RestrictedActions.IsAddOnRestrictionActive
  for _, name in ipairs({ "Combat", "Encounter", "ChallengeMode", "PvPMatch", "Map" }) do
    local kind = Enum.AddOnRestrictionType and Enum.AddOnRestrictionType[name]
    if kind and Try(isActive, kind) then return false end
  end
  return true
end

-- Makes the sounds the game holds match the settings, the character's dispels and the debuffs known.
function Alert.Sync()
  local types = ns.account.sound and Alert.Types() or {}
  local allowed = canHandOver()
  -- another sound was chosen: all are handed over again, once the game takes them
  local replaced = allowed and handedSound ~= Alert.Sound()
  if replaced then handedSound = Alert.Sound() end
  for _, unit in ipairs(UNITS) do
    local sounds = handed[unit] or {}
    handed[unit] = sounds
    for spellID, soundID in pairs(sounds) do
      if replaced or not types[ns.account.debuffs[spellID]] then
        Try(C_UnitAuras.RemoveAuraSound, soundID)
        sounds[spellID] = nil
      end
    end
    if allowed and Try(UnitExists, unit) then
      for spellID, name in pairs(ns.account.debuffs) do
        if types[name] and not sounds[spellID] then
          sounds[spellID] = Try(C_UnitAuras.AddAuraSound, Enum.UnitAuraSoundTrigger.Added, {
            unitToken = unit, spellID = spellID, soundFileID = handedSound, outputChannel = CHANNEL,
            throttleSeconds = THROTTLE,
          })
        end
      end
    end
  end
end

local function readable()
  return not (C_Secrets and C_Secrets.ShouldAurasBeSecret and Try(C_Secrets.ShouldAurasBeSecret) ~= false)
end

-- Calls fn(spellID, type) for the unit's debuffs that have a type and pass the filter.
local function eachDebuff(unit, filter, fn)
  for _, aura in ipairs(Plain(Try(C_UnitAuras.GetUnitAuras, unit, filter)) or {}) do
    local spellID, name = Plain(aura.spellId), Plain(aura.dispelName)
    if spellID and name and name ~= "" then fn(spellID, name) end
  end
end

-- Remembers the unit's debuffs. Returns those seen for the first time, nil without any.
local function learn(unit)
  local new
  eachDebuff(unit, "HARMFUL|RAID", function(_, name) ns.db.cures[name] = true end)
  eachDebuff(unit, "HARMFUL", function(spellID, name)
    if ns.account.debuffs[spellID] then return end
    ns.account.debuffs[spellID] = name
    new = new or {}
    new[#new + 1] = name
  end)
  return new
end

local function scan(units)
  if not readable() then return end
  local new = {}
  for _, unit in ipairs(units) do
    if Try(UnitExists, unit) then
      for _, name in ipairs(learn(unit) or {}) do new[#new + 1] = name end
    end
  end
  if #new == 0 then return end
  -- the game could not ring for these: it did not have them yet
  local types = ns.account.sound and Alert.Types() or {}
  for _, name in ipairs(new) do
    if types[name] then
      Alert.Play()
      break
    end
  end
  Alert.Sync()
end

-- After a change of group, of spells, of settings or of the game's restrictions.
function Alert.Update()
  Alert.Sync()
  scan(UNITS)
end

-- UNIT_AURA. Its arguments are secret while auras are. It comes for everyone in sight: the others are
-- left before anything is asked of the game.
function Alert.AurasChanged(unit, info)
  unit = Plain(unit)
  if not unit or not WATCHED[unit] or not readable() then return end
  info = Plain(info)
  if info and not info.isFullUpdate and not info.addedAuras then return end
  scan({ unit })
end

function Alert.SetEnabled(on)
  ns.account.sound = on
  if on then Alert.Play() end -- so that the player knows it
  Alert.Update()
end

-- file: one of Alert.SOUNDS'. Played at once, to choose by ear.
function Alert.SetSound(file)
  ns.account.soundFile = file
  Alert.Play()
  Alert.Update()
end
