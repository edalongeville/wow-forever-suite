-- Asking the client: every WoW function is injected (api) and called under pcall, and a missing
-- function, an error or a secret value reads as "unknown".

local _, ns = ...

local function finite(v)
  return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

local function isUnit(v)
  return type(v) == "number" and v == v and v >= 0 and v <= 1
end

-- isSecret is true when api.issecretvalue flags v (or fails on it).
local function isSecret(api, v)
  local check = api.issecretvalue
  if type(check) ~= "function" then
    return false
  end
  local ok, secret = pcall(check, v)
  return not ok or secret and true or false
end

-- call runs api[name](...) under pcall. It returns the first result, or nil when the
-- function is missing, raises an error or returns a secret value.
local function call(api, name, ...)
  local fn = api[name]
  if type(fn) ~= "function" then
    return nil
  end
  local ok, v = pcall(fn, ...)
  if not ok or isSecret(api, v) then
    return nil
  end
  return v
end

-- known calls api[name](...) under pcall. It returns true and the truthiness of the first
-- result, or false when the function is missing, raises an error or returns a secret value
-- (the answer is unknown).
local function known(api, name, ...)
  local fn = api[name]
  if type(fn) ~= "function" then
    return false
  end
  local ok, v = pcall(fn, ...)
  if not ok or isSecret(api, v) then
    return false
  end
  return true, v and true or false
end

-- read returns t[key] under pcall, or nil when indexing fails or the value is secret.
local function read(api, t, key)
  if type(t) ~= "table" then
    return nil
  end
  local ok, v = pcall(function() return t[key] end)
  if not ok or isSecret(api, v) then
    return nil
  end
  return v
end

ns.Ask = { call = call, finite = finite, isSecret = isSecret, isUnit = isUnit, known = known, read = read }
