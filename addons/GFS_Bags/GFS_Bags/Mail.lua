-- The mailbox of the logged-in character, read while it is open, and the items it sends to another
-- of the player's characters. Saved as parcels: { { expires, items = { [itemID] = count } }, ... }.
local _, ns = ...
local Try, Plain = ns.Try, ns.Plain

local Mail = {}
ns.Mail = Mail

local DAY = 86400
local SENT_DAYS = 30 -- how long the game keeps a letter
local isOpen = false
local sending -- the letter being sent to one of the player's characters: { guid, items }

function Mail.Opened(open)
  isOpen = open
end

local function add(items, id, count)
  id = Plain(id)
  if id then items[id] = (items[id] or 0) + (Plain(count) or 1) end
end

-- Every letter with items. One with cash on delivery is not the character's until it is paid.
function Mail.Read()
  local char = ns.Scan.Current()
  local letters = Plain(Try(GetInboxNumItems))
  if not char or not isOpen or not letters then return end
  local parcels = {}
  for i = 1, letters do
    local _, _, _, _, _, cod, daysLeft, attached = Try(GetInboxHeaderInfo, i)
    cod, daysLeft, attached = Plain(cod), Plain(daysLeft), Plain(attached)
    if (attached or 0) > 0 and (cod or 0) == 0 then
      local items = {}
      for slot = 1, ATTACHMENTS_MAX_RECEIVE or 16 do
        local _, id, _, count, _, _, isCurrency = Try(GetInboxItem, i, slot)
        if not Plain(isCurrency) then add(items, id, count) end
      end
      if next(items) then
        parcels[#parcels + 1] = { expires = ns.Time() + (daysLeft or SENT_DAYS) * DAY, items = items }
      end
    end
  end
  char.mail = parcels
end

-- The items leave the bags once the game confirms the letter: only then are they in the mail.
local function onSend(recipient)
  sending = nil
  if (Plain(Try(GetSendMailCOD)) or 0) > 0 then return end
  local guid = ns.Characters.Find(ns.db.characters, Plain(recipient), ns.guid)
  if not guid then return end
  local items = {}
  for slot = 1, ATTACHMENTS_MAX_SEND or 12 do
    local _, id, _, count = Try(GetSendMailItem, slot)
    add(items, id, count)
  end
  if next(items) then sending = { guid = guid, items = items } end
end

function Mail.Sent()
  local char = sending and ns.db.characters[sending.guid]
  if char then
    char.mail = char.mail or {}
    char.mail[#char.mail + 1] = { expires = ns.Time() + SENT_DAYS * DAY, items = sending.items }
  end
  sending = nil
end

function Mail.Failed()
  sending = nil
end

function Mail.Hook()
  if type(SendMail) == "function" then hooksecurefunc("SendMail", onSend) end
end
