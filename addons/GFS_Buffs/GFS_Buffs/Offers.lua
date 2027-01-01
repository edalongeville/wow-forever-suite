-- What the button suggests, in order. An offer:
--   key: names it, for "not now"; unit: who; spell: the exact rank, as a spell ID;
--   rank: its place in the order, which also says why, REASON_<rank> in Locales.lua;
--   reason: other words than the rank's; soon: the buff is there, but ends soon;
--   macro: what a click runs, when a plain cast is not enough;
--   item: the food for the pet, or what the player uses for an effect (Items.lua);
--   pet: what is done for the pet; stranger: not in the group, known by name and class, for unit may be gone.
local _, ns = ...

local Offers = {}
ns.Offers = Offers

local NOT_NOW = 300 -- seconds during which an offer stays away after a right click

-- The dead first: everyone waits for them. Whoever gave a present may walk away; then what the player
-- fights with; then the others; then what is used up. Passers-by come last.
local ORDER = { raise = 1, gift = 2, pet = 3, own = 4, group = 5, feed = 6, item = 7, renew = 8, passer = 9 }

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
  if account.raise then ns.Raise.Collect(add) end
  ns.Strangers.Collect(add, account.gifts, account.passers and not resting)
  if not resting then
    if account.pet then ns.Pet.Collect(add) end
    if account.own then ns.Own.Collect(add) end
    ns.Others.Collect(add, account.own, account.group, account.together)
    if account.items then ns.Items.Collect(add) end
  end
  table.sort(list, function(a, b)
    if ORDER[a.rank] ~= ORDER[b.rank] then return ORDER[a.rank] < ORDER[b.rank] end
    return a.n < b.n
  end)
  return list
end
