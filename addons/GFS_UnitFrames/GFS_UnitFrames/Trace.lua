-- What became of the last clicks made in combat on the bars and the dispel buttons, to find out why one
-- did nothing: whether the button got it, what was over it if not, and what the game answered.
-- Kept in memory only, printed by /gfsunitframes clicks.
local _, ns = ...
local Read, Try = ns.Read, ns.Try

local Trace = {}
ns.Trace = Trace

local MOST = 12
local ANSWER = 0.5 -- seconds during which an error of the game is taken for its answer

local buttons = {}
local clicks = {} -- the latest last: { after =, unit =, what =, got =, over =, answer =, at = }
local began

function Trace.Watch(button, what)
  buttons[#buttons + 1] = { button = button, what = what }
  -- after the click, and never before: the cast stays the game's own
  button:HookScript("PostClick", function()
    local last = clicks[#clicks]
    if last and last.button == button and GetTime() - last.at < ANSWER then last.got = true end
  end)
end

function Trace.CombatStarted() began = GetTime() end

-- Comes before the click itself.
function Trace.MouseUp()
  if not InCombatLockdown() then return end
  for _, watched in ipairs(buttons) do
    local button = watched.button
    if button:IsVisible() and Read(button.IsMouseOver, button) == true then
      local foci = Try(GetMouseFoci)
      local over = foci and foci[1]
      clicks[#clicks + 1] = {
        button = button, at = GetTime(), after = GetTime() - (began or GetTime()), what = watched.what,
        unit = button:GetParent():GetAttribute("unit"), got = false,
        over = over ~= button and over and Read(over.GetDebugName, over) or nil,
      }
      if #clicks > MOST then table.remove(clicks, 1) end
      return
    end
  end
end

function Trace.Error(_, text)
  local last = clicks[#clicks]
  if last and not last.answer and GetTime() - last.at < ANSWER then last.answer = ns.Plain(text) end
end

function Trace.Report()
  if #clicks == 0 then return ns.Print(ns.L.CLICKS_NONE) end
  for _, c in ipairs(clicks) do
    ns.Print(ns.L.CLICKS_LINE:format(c.after, tostring(c.unit), c.what, tostring(c.got),
      c.over or "-", c.answer or "-"))
  end
end
