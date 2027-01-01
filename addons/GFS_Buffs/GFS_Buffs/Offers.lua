-- What the button suggests, in order. An offer:
--   key: names it, for "not now"; unit: who; spell: the exact rank, as a spell ID;
--   rank: its place in the order, which also says why, REASON_<rank> in Locales.lua;
--   reason: other words than the rank's; soon: the buff is there, but ends soon;
--   macro: what a click runs, when a plain cast is not enough; item: the food for the pet;
--   pet: what is done for the pet; stranger: not in the group, known by name and class, for unit may be gone.
local _, ns = ...

local Offers = {}
ns.Offers = Offers

local NOT_NOW = 300 -- seconds during which an offer stays away after a right click

-- Whoever gave a present may walk away; then what the player fights with; then the others.
-- Passers-by come last.
local ORDER = { gift = 1, pet = 2, own = 3, group = 4, feed = 5, renew = 6, passer = 7 }

local putOff = {} -- [key] = until when

function Offers.PutOff(offer, seconds) putOff[offer.key] = GetTime() + (seconds or NOT_NOW) end

-- The offers, the first one to make first.
function Offers.List()
  local list = {}
  if ns.Quiet.Now() then return list end
  local now, account = GetTime(), ns.account
  local function add(offer)
    if (putOff[offer.key] or 0) > now then return end
    if offer.soon then offer.rank = "renew" end
    offer.reason = offer.reason or offer.rank:upper()
    offer.n = #list + 1
    list[offer.n] = offer
  end
  local resting = ns.Quiet.Resting()
  ns.Strangers.Collect(add, account.gifts, account.passers and not resting)
  if not resting then
    if account.pet then ns.Pet.Collect(add) end
    if account.own then
      ns.Own.Collect(add)
      ns.Others.CollectOwn(add)
    end
    if account.group then ns.Others.CollectGroup(add) end
  end
  table.sort(list, function(a, b)
    if ORDER[a.rank] ~= ORDER[b.rank] then return ORDER[a.rank] < ORDER[b.rank] end
    return a.n < b.n
  end)
  return list
end
