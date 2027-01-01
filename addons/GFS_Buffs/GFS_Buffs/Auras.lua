-- The buffs a unit has, by name. Out of combat only: in combat the game hides them from addons.
local _, ns = ...
local Try, Plain, Read, Book = ns.Try, ns.Plain, ns.Read, ns.Book

local Auras = {}
ns.Auras = Auras

local cache = {} -- [unit] = what Of() answered, until the game says that they changed

-- A buff runs out soon in its last tenth, two minutes at most.
local SOON, SOON_MOST = 0.1, 120

-- Whether the game hides every buff for now, as in some dungeons' fights. Unknown is yes.
local function allHidden()
  return Read(C_Secrets and C_Secrets.ShouldAurasBeSecret) ~= false
end

-- Whether the player cast an aura. Their own always names them: one without a source is from someone
-- out of sight. In doubt, when the source is hidden, it is theirs.
local function isMine(aura)
  if issecretvalue and issecretvalue(aura.sourceUnit) then return true end
  return aura.sourceUnit ~= nil and Read(UnitIsUnit, aura.sourceUnit, "player") ~= false
end

local function read(unit)
  local list = Try(C_UnitAuras.GetUnitAuras, unit, "HELPFUL")
  if type(list) ~= "table" or Plain(list) == nil then return nil end
  local found = {}
  for _, aura in ipairs(list) do
    local name = Plain(aura.name)
    if not name and allHidden() then return nil end -- nothing is known about that unit
    local source = Plain(aura.sourceUnit)
    -- of two auras with that name, the player's own counts
    if name and (not found[name] or source == "player") then
      found[name] = {
        source = source,
        mine = isMine(aura),
        expires = Plain(aura.expirationTime) or 0,
        duration = Plain(aura.duration) or 0,
      }
    end
  end
  return found
end

-- { [name] = { source, mine, expires, duration } }, or nil when the game does not tell.
function Auras.Of(unit)
  -- a nameplate is given to someone else without an aura event
  if unit:find("^nameplate") or unit == "target" or unit == "mouseover" then return read(unit) end
  if cache[unit] == nil then cache[unit] = read(unit) or false end
  return cache[unit] or nil
end

-- The aura of a spell, at any rank, among what Of() answered.
function Auras.Find(auras, id) return auras[Book.Name(id) or ""] end

function Auras.Changed(unit)
  if unit then cache[unit] = nil else cache = {} end
end

function Auras.EndsSoon(aura)
  if aura.expires <= 0 or aura.duration <= 0 then return false end
  return aura.expires - GetTime() <= math.min(aura.duration * SOON, SOON_MOST)
end
