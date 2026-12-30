-- The window to copy from: the text of a chat window, or one web address. The player copies with
-- Ctrl+C: the game does not let an addon do it.
local _, ns = ...
local L, Plain, Try, Text = ns.L, ns.Plain, ns.Try, ns.Text

local Copy = {}
ns.Copy = Copy

local WIDTH, HEIGHT = 560, 400
local window

local function Build()
  window = ns.Window("GFS_ChatCopy", L.COPY_TITLE, "Interface\\Icons\\INV_Misc_Note_01", WIDTH, HEIGHT)
  local hint = window:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  hint:SetPoint("TOPLEFT", window, "TOPLEFT", 70, -36)
  hint:SetText(L.COPY_HINT)
  local scroll = CreateFrame("ScrollFrame", nil, window, "InputScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", window, "TOPLEFT", 16, -70)
  scroll:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -28, 16)
  scroll.CharCount:Hide()
  window.box, window.scroll = scroll.EditBox, scroll
  window.box:SetWidth(WIDTH - 62)
  window.box:SetFontObject("ChatFontNormal")
  window.box:SetScript("OnEscapePressed", function() window:Hide() end)
end

function Copy.Show(text)
  if not window then Build() end
  window:Show()
  window.box:SetText(text)
  window.box:SetFocus()
  window.box:HighlightText()
end

-- The text of a chat window, oldest first, without what the game hides from addons.
function Copy.TextOf(frame)
  local lines = {}
  for i = 1, frame:GetNumMessages() do
    local text = Plain((frame:GetMessageInfo(i)))
    if type(text) == "string" then lines[#lines + 1] = Text.Plain(text) end
  end
  return table.concat(lines, "\n")
end

-- The button and /gfschat copy: opens the window on the current tab, or closes it.
function Copy.Toggle()
  if window and window:IsShown() then
    window:Hide()
    return
  end
  local frame = Try(FCFDock_GetSelectedWindow, _G.GENERAL_CHAT_DOCK) or DEFAULT_CHAT_FRAME
  Copy.Show(Copy.TextOf(frame))
end
