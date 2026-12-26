-- The logged-in character's own auctions, read while the auction house is open. The game only knows
-- them once asked, and accepts few requests: one is sent when the auction house opens and one after
-- a series of posted or cancelled auctions, never while the game is busy with another.
local _, ns = ...
local Try, Plain = ns.Try, ns.Plain

local Auctions = {}
ns.Auctions = Auctions

local LONGEST = 48 * 3600 -- the longest auction, when the game gives no time left
local isOpen = false
local changes = 0       -- counts the changes: a delayed request only goes if it is about the last one
local waiting = false   -- a request is due as soon as the game accepts one

local function ask()
  waiting = false
  if not isOpen or not C_AuctionHouse then return end
  if Plain(Try(C_AuctionHouse.IsThrottledMessageSystemReady)) == false then
    waiting = true
    return
  end
  Try(C_AuctionHouse.QueryOwnedAuctions, {})
end

-- The game accepts requests again.
function Auctions.Ready()
  if waiting then ask() end
end

-- Half a second after the last change: a series of posts makes one request.
function Auctions.Changed()
  changes = changes + 1
  local change = changes
  C_Timer.After(0.5, function()
    if change == changes then ask() end
  end)
end

function Auctions.Opened(open)
  isOpen, waiting = open, false
  if open then Auctions.Changed() end
end

-- Sold auctions stay in the list until the money is collected: they are not the character's any more.
function Auctions.Read()
  local char = ns.Scan.Current()
  local list = isOpen and C_AuctionHouse and Try(C_AuctionHouse.GetOwnedAuctions)
  if not char or not list then return end
  local sold = Enum and Enum.AuctionStatus and Enum.AuctionStatus.Sold or 1
  local parcels = {}
  for _, auction in ipairs(list) do
    local id = Plain(auction.itemKey and auction.itemKey.itemID)
    if id and Plain(auction.status) ~= sold then
      parcels[#parcels + 1] = {
        expires = ns.Time() + (Plain(auction.timeLeftSeconds) or LONGEST),
        items = { [id] = Plain(auction.quantity) or 1 },
      }
    end
  end
  char.auctions = parcels
end
