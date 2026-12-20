-- Tests for GFS __NAME__ (run from addons/__ADDON__: busted --lua=lua5.1 spec).
local H = dofile("spec/helpers.lua")

describe("locales", function()
  it("has the same keys in every language as in English", function()
    local ns = H.load()
    local en = ns.Locales.enUS
    for lang, t in pairs(ns.Locales) do
      for k in pairs(en) do assert.is_not_nil(t[k], lang .. " misses " .. k) end
      for k in pairs(t) do assert.is_not_nil(en[k], lang .. " has " .. k .. ", English does not") end
    end
  end)

  it("speaks French on a French client and English elsewhere", function()
    assert.are.equal(H.load({ locale = "frFR" }).Locales.frFR.HELP, H.load({ locale = "frFR" }).L.HELP)
    assert.are.equal(H.load({ locale = "deDE" }).Locales.enUS.HELP, H.load({ locale = "deDE" }).L.HELP)
  end)
end)

describe("loading", function()
  it("creates its saved variables", function()
    H.load()
    assert.are.same({}, _G.__ADDON__DB)
  end)

  it("answers /gfs__LOWER__", function()
    local ns = H.load()
    H.slash()
    assert.truthy(H.printed[1]:find(ns.L.HELP, 1, true))
  end)
end)
