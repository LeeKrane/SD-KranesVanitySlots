local Catalog = {}

function Catalog.build(items)
  local c = {}
  for _, it in ipairs(items) do
    if it.hasModel then
      c[it.slot] = c[it.slot] or {}
      c[it.slot][it.id] = true
    end
  end
  return c
end

function Catalog.looksFor(c, slot)
  local out = {}
  for id in pairs(c[slot] or {}) do out[#out + 1] = id end
  table.sort(out)
  return out
end

function Catalog.has(c, slot, lookId)
  return c[slot] ~= nil and c[slot][lookId] == true
end

function Catalog.resolve(c, store, charId, slot, equipped)
  if not equipped then return nil end
  local look = store:get(charId, slot)
  if look and Catalog.has(c, slot, look) then return look end
  return nil
end

return Catalog
