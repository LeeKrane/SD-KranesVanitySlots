local Codec = {}

local PREFIX = "VS1|"

local function esc(s)
  return (s:gsub("[\\|]", { ["\\"] = "\\\\", ["|"] = "\\p" }))
end

local function unesc(s)
  local bad
  local r = s:gsub("\\(.?)", function(c)
    if c == "\\" then return "\\" end
    if c == "p" then return "|" end
    bad = true
  end)
  if bad then return nil end
  return r
end

function Codec.encode(playerKey, slot, lookId)
  return PREFIX .. esc(playerKey) .. "|" .. esc(slot) .. "|" .. (lookId and esc(lookId) or "")
end

function Codec.decode(s)
  if type(s) ~= "string" or s:sub(1, #PREFIX) ~= PREFIX then return nil, "not a VS1 message" end
  local f = {}
  for part in (s:sub(#PREFIX + 1) .. "|"):gmatch("([^|]*)|") do f[#f + 1] = part end
  if #f ~= 3 then return nil, "expected 3 fields, got " .. #f end
  local key, slot, look = unesc(f[1]), unesc(f[2]), unesc(f[3])
  if not (key and slot and look) then return nil, "bad escape" end
  if key == "" or slot == "" then return nil, "empty key or slot" end
  return key, slot, look ~= "" and look or nil
end

return Codec
