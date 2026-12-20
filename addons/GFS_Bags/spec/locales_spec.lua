-- Every language has the same keys as English (CHARTER.md §6).
describe("locales", function()
  it("has the same keys in every language as in English", function()
    local ns = {}
    assert(loadfile("GFS_Bags/Locales.lua"))("GFS_Bags", ns)
    local en = ns.Locales.enUS
    for lang, t in pairs(ns.Locales) do
      for k in pairs(en) do assert.is_not_nil(t[k], lang .. " misses " .. k) end
      for k in pairs(t) do assert.is_not_nil(en[k], lang .. " has " .. k .. ", English does not") end
    end
  end)
end)
