local Store = require("store")
local Catalog = require("catalog")
local Render = require("render")

Render.log("loaded")
local path = Render.dataPath(os.getenv)
local store, save
if path then
  local warn
  store, warn = Store.load(path)
  if warn then Render.log("store:", warn) end
  save = function()
    local ok = store:save(path)
    if not ok then Render.log("store save failed", path) end
    return ok
  end
else
  Render.log("persistence disabled: LOCALAPPDATA unset")
  store, save = Store.new(), function() return false end
end
local function step(name, fn)
  local ok, err = pcall(fn)
  if not ok then Render.log(name, "init failed", err) end
end
step("render", function() Render.init(store, Catalog.build({}), save) end)
step("wardrobe", function() require("wardrobe").init(store) end)
step("sync", function() require("sync").init(store, Render.CHAR_ID) end)
