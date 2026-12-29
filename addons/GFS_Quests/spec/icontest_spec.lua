-- Temporary, with IconTest.lua: the candidates for the button's icon.
local H = dofile("spec/helpers.lua")

describe("/gfsquests icons", function()
  it("shows the candidates, and tries one on the button in both modes", function()
    local ns = H.load()
    _G.UIParent = H.newFrame("Frame")
    _G.C_Texture = { GetAtlasInfo = function(name)
      return name ~= "Map-Filter-Button" and { width = 40, height = 20 } or nil
    end }
    H.slash("icons")
    assert.is_true(ns.IconTest.window:IsShown())
    H.slash("icons")
    assert.is_false(ns.IconTest.window:IsShown())

    ns.Button.Create({ Header = H.newFrame("Frame") })
    local icon = ns.Button.frame.icon
    ns.Button.Try("ui-questtrackerbutton-filter")
    assert.are.same({ "ui-questtrackerbutton-filter", 20, 10, true }, { icon._atlas, icon._w, icon._h, icon._grey })
    ns.db.auto = true
    ns.Button.Refresh()
    assert.is_false(icon._grey)
  end)
end)
