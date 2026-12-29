-- Loads the addon's files in the order of its .toc, so that the specs never keep a list of their own.
local helpers = {}

local FOLDER = "GFS_Nameplates/"

-- Files returns the paths of the .toc's Lua files, in order; with prefix, only those starting with it.
function helpers.Files(prefix)
  local files = {}
  for line in io.lines(FOLDER .. "GFS_Nameplates.toc") do
    local file = line:match("^([^#%s].-%.lua)%s*$")
    if file then
      file = file:gsub("\\", "/")
      if not prefix or file:sub(1, #prefix) == prefix then
        files[#files + 1] = FOLDER .. file
      end
    end
  end
  return files
end

-- LoadCore returns a fresh ns.Core: the pure logic, loaded without any WoW API.
function helpers.LoadCore()
  local ns = {}
  assert(loadfile(FOLDER .. "Locales.lua"))("GFS_Nameplates", ns)
  for _, file in ipairs(helpers.Files("Core/")) do
    assert(loadfile(file))("GFS_Nameplates", ns)
  end
  return ns.Core
end

return helpers
