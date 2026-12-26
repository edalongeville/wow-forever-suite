-- Addons' minimap buttons, in one column between the map and the right edge of the frame.
-- Only the buttons of LibDBIcon, the library nearly every addon uses: they have a known name, so map
-- pins and the game's own widgets are never taken for one.
local _, ns = ...
local G, Try = ns.Geometry, ns.Try

local Buttons = {}
ns.Buttons = Buttons

local LEVEL = 8         -- the one LibDBIcon gives its buttons

local known = {}      -- [button] = true, once hooked
local column          -- the last geometry given by Layout
local moving = false
local listening = false

local function shown()
  local list = {}
  for button in pairs(known) do
    if button:IsShown() and button:GetParent() == Minimap then list[#list + 1] = button end
  end
  table.sort(list, function(a, b) return a:GetName() < b:GetName() end)
  return list
end

function Buttons.Arrange(geometry)
  column = geometry or column
  if not column or moving then return end
  moving = true
  local list = shown()
  local y, step, shrink = G.Column(column, #list)
  for i, button in ipairs(list) do
    button:SetScale(shrink)
    button:SetFrameLevel(LEVEL + #list - i) -- each one over the next when they overlap
    button:ClearAllPoints()
    -- a child of the map: offsets are in the map's scale, and its own
    local scale = column.scale * shrink
    button:SetPoint("CENTER", MinimapCluster, "TOP", column.columnX / scale, (y - (i - 1) * step) / scale)
  end
  moving = false
end

local function arrange() Buttons.Arrange() end

-- Finds the new buttons and follows them: their library puts them back on the ring when their addon
-- refreshes them or the player drags them.
function Buttons.Find()
  for _, child in ipairs({ Minimap:GetChildren() }) do
    local name = ns.Read(child.GetName, child)
    if not known[child] and type(name) == "string" and name:find("^LibDBIcon10_") then
      known[child] = true
      hooksecurefunc(child, "SetPoint", arrange)
      child:HookScript("OnShow", arrange)
      child:HookScript("OnHide", arrange)
    end
  end
  arrange()
  if listening then return end
  local stub = _G.LibStub
  local lib = stub and Try(stub.GetLibrary, stub, "LibDBIcon-1.0", true)
  if lib and lib.RegisterCallback then
    listening = true
    Try(lib.RegisterCallback, Buttons, "LibDBIcon_IconCreated", Buttons.Find)
  end
end
