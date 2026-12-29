-- Loot chat messages, the source used when the client has no loot history API: read with the client's
-- own localized strings, so it works in every language.
local _, ns = ...
local RC = ns.RC

-- Turn a format string such as "%s a choisi Besoin pour : %s" or
-- "%2$s ... %1$s" into a Lua pattern plus argument order.
local function Compile(fmt)
  local order, n = {}, 0
  local p = fmt:gsub("%%(%d*)%$?([sd])", function(idx, kind)
    n = n + 1
    order[n] = tonumber(idx) or n
    return kind == "d" and "\001D" or "\001S"
  end)
  p = p:gsub("([%(%)%.%+%-%*%?%[%]%^%$%%])", "%%%1")
  p = p:gsub("\001D", "(%%d+)"):gsub("\001S", "(.+)")
  return { pat = "^" .. p .. "$", order = order }
end
ns.Compile = Compile

local function Match(c, msg)
  local caps = { msg:match(c.pat) }
  if #caps == 0 then return end
  local out = {}
  for i, argIndex in ipairs(c.order) do out[argIndex] = caps[i] end
  return out
end
ns.Match = Match

-- Order matters: specific forms ("You ...", "automatically passed") first.
-- p = player arg, i = item arg, r = roll arg
local CHAT_DEFS = {
  { g = "LOOT_ROLL_YOU_WON", win = true, i = 1, me = true },
  { g = "LOOT_ROLL_NEED_SELF", state = "need", i = 1, me = true },
  { g = "LOOT_ROLL_GREED_SELF", state = "greed", i = 1, me = true },
  { g = "LOOT_ROLL_TRANSMOG_SELF", state = "transmog", i = 1, me = true },
  { g = "LOOT_ROLL_PASSED_SELF_AUTO", state = "pass", i = 1, me = true },
  { g = "LOOT_ROLL_PASSED_SELF", state = "pass", i = 1, me = true },
  { g = "LOOT_ROLL_PASSED_AUTO", state = "pass", p = 1, i = 2 },
  { g = "LOOT_ROLL_PASSED_AUTO_FEMALE", state = "pass", p = 1, i = 2 },
  { g = "LOOT_ROLL_ROLLED_NEED", state = "need", r = 1, i = 2, p = 3 },
  { g = "LOOT_ROLL_ROLLED_GREED", state = "greed", r = 1, i = 2, p = 3 },
  { g = "LOOT_ROLL_ROLLED_TRANSMOG", state = "transmog", r = 1, i = 2, p = 3 },
  { g = "LOOT_ROLL_ALL_PASSED", allPassed = true, i = 1 },
  { g = "LOOT_ROLL_NEED", state = "need", p = 1, i = 2 },
  { g = "LOOT_ROLL_GREED", state = "greed", p = 1, i = 2 },
  { g = "LOOT_ROLL_TRANSMOG", state = "transmog", p = 1, i = 2 },
  { g = "LOOT_ROLL_PASSED", state = "pass", p = 1, i = 2 },
  { g = "LOOT_ROLL_WON", win = true, p = 1, i = 2 },
}
ns.CHAT_DEFS = CHAT_DEFS

local chatPatterns = {}
function RC:BuildChatPatterns()
  wipe(chatPatterns)
  for _, def in ipairs(CHAT_DEFS) do
    local fmt = _G[def.g]
    if type(fmt) == "string" then
      def.c = Compile(fmt)
      chatPatterns[#chatPatterns + 1] = def
    end
  end
end

-- Pick the drop a chat line belongs to: the oldest unresolved active roll
-- for that item, else a recent unlinked drop, else a new drop.
function RC:DropForChat(itemID, link)
  local best
  for rollID, a in pairs(self.active) do
    if a.itemID == itemID then
      local d = a.dropKey and self.index[a.dropKey]
      if not (d and (d.winner or d.allPassed)) and (not best or a.start < self.active[best].start) then
        best = rollID
      end
    end
  end
  if best then
    local d = self:DropForRoll(best)
    return d or self:NewDrop("chat:" .. best .. ":" .. time(), link)
  end
  return self:FindUnlinkedDrop(itemID)
    or self:NewDrop("chat:" .. itemID .. ":" .. time() .. ":" .. math.random(100000), link)
end

function RC:OnChatLoot(msg)
  for _, def in ipairs(chatPatterns) do
    local a = Match(def.c, msg)
    if a then
      local link = a[def.i]
      local itemID = ns.ItemID(link)
      if not itemID then return end
      local player = def.me and UnitName("player") or (def.p and a[def.p])
      local d = self:DropForChat(itemID, link)
      if def.allPassed then
        d.allPassed = true
      else
        self:SetRoll(d, player, nil, def.state, def.r and tonumber(a[def.r]), def.win)
        if def.win then d.winner = player end
      end
      ns.Debug("chat", def.g, player or "", link)
      self:Changed(d)
      return
    end
  end
end

function RC:ChatPatternCount() return #chatPatterns end
