local Store = {}
Store.__index = Store

local function esc(s)
  return (s:gsub("[\\\t\n\r]", { ["\\"] = "\\\\", ["\t"] = "\\t", ["\n"] = "\\n", ["\r"] = "\\r" }))
end

local function unesc(s)
  return (s:gsub("\\(.)", { t = "\t", n = "\n", r = "\r", ["\\"] = "\\" }))
end

function Store.new()
  return setmetatable({ d = {} }, Store)
end

function Store:set(charId, slot, lookId)
  self.d[charId] = self.d[charId] or {}
  self.d[charId][slot] = lookId
end

function Store:get(charId, slot)
  return self.d[charId] and self.d[charId][slot]
end

function Store:clear(charId, slot)
  if self.d[charId] then
    self.d[charId][slot] = nil
    if next(self.d[charId]) == nil then self.d[charId] = nil end
  end
end

function Store:encode()
  local lines = {}
  for c, slots in pairs(self.d) do
    for slot, look in pairs(slots) do
      lines[#lines + 1] = esc(c) .. "\t" .. esc(slot) .. "\t" .. esc(look)
    end
  end
  table.sort(lines)
  return table.concat(lines, "\n") .. (#lines > 0 and "\n" or "")
end

function Store.decode(text)
  local st = Store.new()
  if type(text) ~= "string" then return st, "empty store text" end
  local bad = 0
  for line in text:gmatch("[^\n]+") do
    line = line:gsub("\r$", "")
    local c, slot, look = line:match("^([^\t]+)\t([^\t]+)\t([^\t]+)$")
    if c then st:set(unesc(c), unesc(slot), unesc(look)) else bad = bad + 1 end
  end
  return st, bad > 0 and (bad .. " malformed line(s) ignored") or nil
end

function Store.load(path)
  local f = io.open(path, "rb") or io.open(path .. ".tmp", "rb")
  if not f then return Store.new(), nil end
  local text = f:read("*a")
  f:close()
  return Store.decode(text)
end

function Store:save(path)
  local tmp = path .. ".tmp"
  local f = io.open(tmp, "wb")
  if not f then return false end
  local ok = f:write(self:encode())
  local cok = f:close()
  if not (ok and cok) then os.remove(tmp) return false end
  os.remove(path)
  return os.rename(tmp, path) == true
end

return Store
