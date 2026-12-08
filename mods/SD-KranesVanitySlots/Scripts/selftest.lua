package.path = "./?.lua;" .. package.path
do
  local c = require("config")
  assert(c.WardrobeKey == "F2" and c.WardrobeModifier == "CONTROL" and c.CycleSlotKey == nil and c.MenuEntry == nil)
end
local Store = require("store")
local s = Store.new()
s:set("c1", "Jacket", "look1")
assert(s:get("c1", "Jacket") == "look1")
assert(s:get("c1", "Vest") == nil)
assert(s:get("c2", "Jacket") == nil)
s:set("c2", "Jacket", "look2")
assert(s:get("c1", "Jacket") == "look1" and s:get("c2", "Jacket") == "look2")
s:clear("c1", "Jacket")
assert(s:get("c1", "Jacket") == nil and s:get("c2", "Jacket") == "look2")
local r, w = Store.decode(s:encode())
assert(w == nil and r:get("c2", "Jacket") == "look2")
local ee, ew = Store.decode("")
assert(ew == nil and next(ee.d) == nil)
for _, bad in ipairs({ "garbage{" }) do
  local e, warn = Store.decode(bad)
  assert(warn ~= nil and e:get("garbage{", "Jacket") == nil)
end
local m, mw = Store.load("/nonexistent/x")
assert(mw == nil and m:get("c1", "Jacket") == nil)
local t = Store.new()
t:set("a\tb\nc\\d", "Jacket", "l\tk\n")
local t2, tw = Store.decode(t:encode())
assert(tw == nil and t2:get("a\tb\nc\\d", "Jacket") == "l\tk\n")
local mix, xw = Store.decode("c1\tJacket\tlook1\nbroken\nc2\tJacket\tlook2\n")
assert(xw ~= nil and mix:get("c1", "Jacket") == "look1" and mix:get("c2", "Jacket") == "look2")
assert(s:save("/nonexistent/dir/x") == false)
local p = os.tmpname()
assert(s:save(p) == true)
assert(io.open(p .. ".tmp") == nil)
local lp, lw = Store.load(p)
os.remove(p)
assert(lw == nil and lp:get("c2", "Jacket") == "look2")
local Catalog = require("catalog")
local cat = Catalog.build({
  { id = "b", slot = "Jacket", hasModel = true },
  { id = "a", slot = "Jacket", hasModel = true },
  { id = "a", slot = "Jacket", hasModel = true },
  { id = "nm", slot = "Jacket", hasModel = false },
  { id = "v1", slot = "Vest", hasModel = true },
})
local jl = Catalog.looksFor(cat, "Jacket")
assert(#jl == 2 and jl[1] == "a" and jl[2] == "b")
assert(#Catalog.looksFor(cat, "Vest") == 1 and Catalog.looksFor(cat, "Vest")[1] == "v1")
assert(#Catalog.looksFor(cat, "Nope") == 0)
assert(Catalog.has(cat, "Jacket", "a") == true)
assert(Catalog.has(cat, "Jacket", "v1") == false)
assert(Catalog.has(cat, "Jacket", "zzz") == false)
assert(Catalog.has(cat, "Jacket", "nm") == false)
local cs = Store.new()
cs:set("c1", "Jacket", "a")
cs:set("c1", "Vest", "gone")
assert(Catalog.resolve(cat, cs, "c1", "Jacket", true) == "a")
assert(Catalog.resolve(cat, cs, "c1", "Jacket", false) == nil)
assert(Catalog.resolve(cat, cs, "c1", "Vest", true) == nil)
assert(Catalog.resolve(cat, cs, "c1", "Pants", true) == nil)
assert(Catalog.resolve(cat, cs, "c2", "Jacket", true) == nil)
local Render = require("render")
assert(Render.dataPath(function() return nil end) == nil)
assert(Render.dataPath(function() return "" end) == nil)
assert(Render.dataPath(function() return "C:\\u\\AppData\\Local" end) == "C:/u/AppData/Local/SurrounDead/Saved/SaveGames/KranesVanitySlots.txt")
assert(Render.slotOfPath("/Game/Inventory/Items/DataAssets/Equipment/Clothing/Torso/DA_X.DA_X") == "Torso")
assert(Render.slotOfPath("/Game/Inventory/Items/DataAssets/Equipment/Clothing/Gloves/DA_X.DA_X") == "Gloves")
assert(Render.slotOfPath("/Game/Inventory/Items/DataAssets/Equipment/BodyArmor/DA_X.DA_X") == "BodyArmor")
assert(Render.slotOfPath("/Game/Inventory/Items/DataAssets/Equipment/Headwear/DA_X.DA_X") == "Headwear")
assert(Render.slotOfPath("/Game/Inventory/Items/DataAssets/Equipment/Facewear/Respirator/DA_X.DA_X") == "Facewear")
assert(Render.slotOfPath("/Game/Inventory/Items/DataAssets/Equipment/Eyewear/DA_X.DA_X") == "Eyewear")
assert(Render.slotOfPath("/Game/Inventory/Items/DataAssets/Equipment/Accessories/DA_X.DA_X") == "Accessory")
assert(Render.slotOfPath("/Game/Inventory/Items/DataAssets/Equipment/Backpacks/DA_X.DA_X") == "Backpack")
assert(#Render.ORDER == 10 and Render.ORDER[6] == "Headwear" and Render.ORDER[8] == "Eyewear" and Render.ORDER[9] == "Accessory" and Render.ORDER[10] == "Backpack")
assert(Render.hookSlot("OnRep_HeadwearEquipped?") == "Headwear" and Render.hookSlot("OnRep_EyewearEquipped?") == "Eyewear")
assert(Render.hookSlot("OnRep_AccessoryEquipped?") == "Accessory" and Render.hookSlot("OnRep_BackpackEquipped?") == "Backpack")
assert(Render.isHead("Accessory") and Render.isHead("Backpack"))
do
  local hc = Catalog.build({
    { id = "h1", slot = "Headwear", hasModel = true },
    { id = "f1", slot = "Facewear", hasModel = true },
    { id = "e1", slot = "Eyewear", hasModel = true },
  })
  for _, s in ipairs({ "Headwear", "Facewear", "Eyewear" }) do assert(#Catalog.looksFor(hc, s) == 1) end
  assert(Catalog.has(hc, "Headwear", "h1") and not Catalog.has(hc, "Facewear", "h1"))
  local hs = Store.new()
  hs:set("c1", "Headwear", "h1")
  local hr = Store.decode(hs:encode())
  assert(hr:get("c1", "Headwear") == "h1")
end
assert(Render.hookSlot("OnRep_ClothingLegsEquipped?") == "Legs")
assert(Render.hookSlot("OnRep_BodyArmorEquipped?") == "BodyArmor")
assert(Render.hookSlot("MC_AttachClothing", "Feet") == "Feet")
assert(Render.hookSlot("MC_AttachClothing", "None") == "BodyArmor")
assert(Render.hookSlot("MC_AttachClothing", "Head") == nil)
do
  local saves, rs = 0, Store.new()
  local function save() saves = saves + 1 return true end
  Render.commit(rs, save, "c1", "Torso", "a")
  assert(saves == 1 and rs:get("c1", "Torso") == "a")
  Render.commit(rs, save, "c1", "Torso", "b")
  assert(saves == 2 and rs:get("c1", "Torso") == "b")
  Render.commit(rs, save, "c1", "Torso", nil)
  assert(saves == 3 and rs:get("c1", "Torso") == nil)
  Render.apply(nil, "Torso", "a")
  assert(saves == 3 and rs:get("c1", "Torso") == nil)
  local obj = { IsValid = function() return true end }
  StaticFindObject = function() return obj end
  Render.init(Store.new(), Catalog.build({ { id = "L1", slot = "Legs", hasModel = true } }), save)
  local painted = 0
  local opts = { paint = function() painted = painted + 1 return true end }
  assert(Render.apply(obj, "Torso", "L1", opts) == false and painted == 0)
  assert(Render.apply(obj, "Legs", "L1", opts) == true and painted == 1)
  StaticFindObject = nil
  local ns = Store.new()
  Render.commit(ns, save, Render.CHAR_ID, "Legs", "L1")
  local cat = Catalog.build({ { id = "L1", slot = "Legs", hasModel = true } })
  for _, saveName in ipairs({ "6", "brand new save" }) do
    assert(Catalog.resolve(cat, ns, Render.CHAR_ID, "Legs", true) == "L1")
    assert(Catalog.resolve(cat, ns, saveName, "Legs", true) == nil)
  end
end
do
  local Codec = require("codec")
  local function rt(k, s, l)
    local msg = Codec.encode(k, s, l)
    assert(msg:sub(1, 4) == "VS1|")
    local k2, s2, l2 = Codec.decode(msg)
    assert(k2 == k and s2 == s and l2 == l, msg)
  end
  rt("12", "Torso", "/Game/X/DA_A.DA_A")
  rt("12", "Torso", nil)
  rt("a|b", "Sl|ot", "id|with|bars")
  rt("a\\b", "s\\", "\\p\\\\|")
  for _, bad in ipairs({ "", "VS2|a|b|c", "VS1|a", "junk", "VS1|a|b|c|d", "VS1||b|c", "VS1|a||c", "VS1|a|b|c\\x" }) do
    local k, err = Codec.decode(bad)
    assert(k == nil and type(err) == "string", bad)
  end
  assert(Codec.decode(nil) == nil)
  local Sync = require("sync")
  local tbl = {}
  assert(Sync.accept(tbl, "2", "Torso", "a") == true)
  assert(Sync.accept(tbl, "2", "Torso", "a") == false)
  assert(Sync.accept(tbl, "2", "Torso", "b") == true)
  assert(Sync.accept(tbl, "2", "Torso", nil) == true)
  assert(Sync.accept(tbl, "2", "Torso", nil) == false)
  assert(next(tbl) == nil)
  local pawns = { { id = "1" }, { id = "2" } }
  local function keyOf(p) return p.id end
  assert(Sync.pawnFor(pawns, "2", keyOf) == pawns[2])
  assert(Sync.pawnFor(pawns, "3", keyOf) == nil)
  for i = 1, 16 do assert(Sync.accept(tbl, "k" .. i, "Torso", "a")) end
  local capLines, capReal = {}, print
  print = function(s) capLines[#capLines + 1] = s end
  assert(Sync.accept(tbl, "k17", "Torso", "a") == false)
  assert(Sync.accept(tbl, "k18", "Torso", "a") == false)
  print = capReal
  assert(#capLines == 1 and capLines[1]:find("cap reached", 1, true))
  assert(Sync.accept(tbl, "k1", "Legs", "b") == true)
  local t3 = Sync.targets({ a = 1, b = 2, c = 3 }, "b")
  assert(#t3 == 2 and t3[1] == "a" and t3[2] == "c")
  local lines, real = {}, print
  print = function(s) lines[#lines + 1] = s end
  FindAllOf = function() return {} end
  Sync.broadcast("Torso", "x")
  Sync.resendAll(Store.new(), "default")
  FindAllOf = nil
  assert(#lines == 2 and lines[1]:find("no own player key", 1, true) and lines[2]:find("no own player key", 1, true))
  lines = {}
  for k in pairs(Sync.remote) do Sync.remote[k] = nil end
  local emits, snaps, seen = {}, 0, {}
  Sync.env = {
    ownKey = function() return "1" end,
    senderKey = function(pc) return pc.key end,
    hasLook = function(_, l) return l == "ok" end,
    peerName = function(pc) return pc.name end,
    emit = function(k, s, l, except) emits[#emits + 1] = { k, s, l, except } end,
    snapshot = function() snaps = snaps + 1 end,
  }
  Sync.onReceive(function(k, s, l) seen[#seen + 1] = k .. s .. tostring(l) end)
  local pcB = { name = "B", key = "2" }
  local function msg(k, s, l) return Codec.encode(k, s, l) end
  Sync.receive(msg("1", "Torso", "ok"))
  Sync.receive(msg("2", "Torso", "ok"), nil)
  assert(#seen == 1 and seen[1] == "2Torsook" and #emits == 0)
  Sync.receive(msg("2", "Torso", "ok"))
  assert(#seen == 1)
  Sync.receive(msg("2", "hello", nil), pcB)
  assert(snaps == 1 and Sync.peers.B == pcB and #seen == 1 and #emits == 0)
  Sync.receive(msg("2", "hello", nil), pcB)
  assert(snaps == 2)
  Sync.receive(msg("2", "Torso", "ok"), pcB)
  assert(snaps == 2)
  snaps = 1
  Sync.receive(msg("2", "Legs", "ok"), pcB)
  assert(#seen == 2 and #emits == 1 and emits[1][1] == "2" and emits[1][4] == "B")
  Sync.receive(msg("2", "Legs", "ok"), pcB)
  assert(#seen == 2 and #emits == 1)
  Sync.receive(msg("2", "Torso", "bad"), pcB)
  Sync.receive(msg("3", "Feet", "ok"), pcB)
  Sync.receive(msg("2", "Head", "ok"), pcB)
  Sync.receive(msg("2", "Feet", "ok" .. string.rep("x", 600)), pcB)
  Sync.receive("VS1|garbage", pcB)
  assert(#seen == 2 and #emits == 1)
  assert(#lines >= 5)
  for _, l in ipairs(lines) do assert(#l < 200, l) end
  Sync.receive(msg("2", "Legs", nil), pcB)
  assert(#seen == 3 and #emits == 2 and emits[2][3] == nil)
  Sync.receive(msg("2", "Hat", "ok"), pcB)
  assert(#seen == 3)
  Sync.receive(msg("2", "Facewear", "ok"), pcB)
  assert(#seen == 4 and #emits == 3)
  Sync.receive(msg("2", "Backpack", "ok"), pcB)
  Sync.receive(msg("2", "Accessory", "ok"), pcB)
  assert(#seen == 6 and #emits == 5 and seen[5] == "2Backpackok")
  print = real
  for k in pairs(Sync.remote) do Sync.remote[k] = nil end
end
do
  local Sync, Codec = require("sync"), require("codec")
  local sent = {}
  local function o(t) t.IsValid = function() return true end return t end
  local pc = o({ IsLocalController = function() return true end, ServerExecRPC = function(_, m) sent[#sent + 1] = m end })
  local pawn = o({ IsLocallyControlled = function() return true end, PlayerState = o({ GetPlayerId = function() return 7 end }) })
  local pawnList = {}
  local rf, rs, rp = FindAllOf, StaticFindObject, print
  print = function() end
  FindAllOf = function(c)
    if c == "PlayerController" then return { pc } end
    if c == "BP_PlayerCharacter_C" then return pawnList end
    return {}
  end
  StaticFindObject = function() return o({ IsStandalone = function() return false end, IsServer = function() return false end }) end
  Sync.reset()
  assert(Sync.role() == "client")
  pawnList[1] = pawn
  require("render").restarted()
  local st = Store.new()
  st:set("default", "Torso", "x")
  assert(Sync.resendAll(st, "default") == true)
  local clears = 0
  for _, m in ipairs(sent) do
    local _, _, look = Codec.decode(m)
    if look == nil then clears = clears + 1 end
  end
  print = rp
  FindAllOf, StaticFindObject = rf, rs
  assert(#sent == 11 and clears == 10, #sent .. " " .. clears)
end
do
  local cr = Store.decode("c1\tJacket\tlook1\r\nc2\tJacket\tlook2\r\n")
  assert(cr:get("c1", "Jacket") == "look1" and cr:get("c2", "Jacket") == "look2")
end
do
  local Render, Sync = require("render"), require("sync")
  local lp = { IsValid = function() return true end, IsLocallyControlled = function() return true end, ["ClothingTorsoEquipped?"] = true }
  assert(Render.applyRemote(lp, "Torso", "x") == false)
  local obj = { IsValid = function() return true end }
  local pawn = { IsValid = function() return true end, IsLocallyControlled = function() return true end, Controller = obj }
  FindAllOf = function() return { pawn } end
  Render.restarted()
  StaticFindObject = function() return { IsValid = function() return true end, IsStandalone = function() return true end } end
  Sync.remote.a = { Torso = "x" }
  Sync.peers.p = obj
  assert(Sync.role() == "standalone")
  assert(next(Sync.remote) == nil and next(Sync.peers) == nil)
  FindAllOf, StaticFindObject = nil, nil
end
do
  local W, keys, lines, real = require("wardrobe"), {}, {}, print
  print = function(s) lines[#lines + 1] = s end
  Key, ModifierKey = { F2 = "F2", F5 = "F5" }, { CONTROL = "CTRL", ALT = "ALT" }
  RegisterKeyBind = function(k, m, f) keys[#keys + 1] = { k, m[1], f } end
  W.bindKey({ WardrobeKey = "F5", WardrobeModifier = "ALT" })
  assert(#keys == 1 and keys[1][1] == "F5" and keys[1][2] == "ALT" and keys[1][3] == W.requestToggle and #lines == 0)
  W.bindKey({ WardrobeKey = "NOPE", WardrobeModifier = "XX" })
  assert(#keys == 2 and keys[2][1] == "F2" and keys[2][2] == "CTRL" and #lines == 2)
  assert(lines[1]:find("WardrobeKey", 1, true) and lines[2]:find("WardrobeModifier", 1, true))
  RegisterKeyBind = function() error("boom") end
  W.bindKey({ WardrobeKey = "F2", WardrobeModifier = "CONTROL" })
  print = real
  assert(#lines == 3 and lines[3]:find("keybind", 1, true))
  ModifierKey, Key, RegisterKeyBind = nil, nil, nil
end
do
  local Render, Catalog = require("render"), require("catalog")
  assert(Render.hasModel(true, true, false, "/Equipment/Headwear/DA_Helmet") == true)
  assert(Render.hasModel(true, false, true, "/Equipment/Headwear/DA_Helmet") == false)
  assert(Render.hasModel(true, true, false, "/Equipment/Accessories/DA_TacticalHeadset") == true)
  assert(Render.hasModel(true, true, false, "/Equipment/Headwear/DA_NVG_Goggles") == false)
  assert(Render.hasModel(true, true, false, "/Equipment/Headwear/DA_Cap BP_MilitaryTacticalHeadsetPickup_C") == true)
  assert(Render.hasModel(false, false, true, "/Equipment/Clothing/Torso/DA_X") == true)
  assert(Render.hasModel(false, true, false, "/Equipment/Clothing/Torso/DA_X") == false)
  local pc = Catalog.build({ { id = "h1", slot = "Headwear", hasModel = true }, { id = "e1", slot = "Eyewear", hasModel = true } })
  local obj = { IsValid = function() return true end }
  local delays, lines, real = 0, {}, print
  StaticFindObject, FindAllOf = function() return obj end, function() return {} end
  ExecuteWithDelay = function() delays = delays + 1 end
  print = function(s) lines[#lines + 1] = s end
  Render.init(Store.new(), pc, function() return true end)
  assert(Render.apply(obj, "Headwear", "h1") == false)
  assert(Render.apply(obj, "Headwear", "h1") == false)
  print = real
  StaticFindObject, FindAllOf, ExecuteWithDelay = nil, nil, nil
  assert(delays == 0 and #lines == 1, delays .. " " .. #lines)
end
do
  local Wardrobe, Render, Sync = require("wardrobe"), require("render"), require("sync")
  local cat = Catalog.build({
    { id = "/E/b/DA_B.DA_B", slot = "Torso", hasModel = true },
    { id = "/E/a/DA_A.DA_A", slot = "Torso", hasModel = true },
  })
  local rows = Wardrobe.rows(cat, "Torso", "/E/b/DA_B.DA_B")
  assert(#rows == 4 and rows[1].id == nil and rows[1].kind == "worn" and rows[1].name == "Show worn item" and rows[1].selected == false)
  assert(rows[2].id == Catalog.HIDE and rows[2].kind == "hide" and rows[2].name == "Hide item" and rows[2].selected == false)
  assert(rows[3].id == "/E/a/DA_A.DA_A" and rows[3].name == "A" and rows[3].tag == nil and rows[3].selected == false)
  assert(rows[4].name == "B" and rows[4].selected == true)
  assert(Wardrobe.rows(cat, "Torso", nil)[1].selected == true)
  assert(Wardrobe.rows(cat, "Torso", Catalog.HIDE)[2].selected == true and Wardrobe.rows(cat, "Torso", Catalog.HIDE)[1].selected == false)
  assert(Wardrobe.pretty("/G/DA_MilitaryJacket.DA_MilitaryJacket") == "Military Jacket" and Wardrobe.pretty("x/DA_PoloShirt1.DA_PoloShirt1") == "Polo Shirt 1" and Wardrobe.pretty("DA_Robe") == "Robe" and Wardrobe.pretty("DA_NVGoggles") == "NV Goggles")
  assert(Wardrobe.rows(cat, "Torso", nil, function(id) return "N" .. id end)[3].name == "N/E/a/DA_A.DA_A")
  local empty = Wardrobe.rows(cat, "Legs", nil)
  assert(#empty == 2 and empty[1].id == nil and empty[2].id == Catalog.HIDE)
  assert(Wardrobe.startValue("Backpack") == 1 and Wardrobe.startValue("Torso") == 0.5)
  local ids = { "HeavyCoat1", "HeavyCoat2", "GhillieSuitTopFall", "GhillieSuitTopGreen", "Beanie", "Beanie2", "ShirtWithLogo1", "ShirtWithLogo2",
    "SportShoes1", "SportShoes2", "PolicePlateCarrier", "PolicePlateCarrier2", "SheriffPlateCarrier", "BlackEnhancedMilitaryRespirator",
    "EnhancedMilitaryRespirator", "Robe" }
  local items = {}
  for _, t in ipairs(ids) do items[#items + 1] = { id = "/T/DA_" .. t .. ".DA_" .. t, slot = "Torso", hasModel = true } end
  local dup = Catalog.build(items)
  local NAMES = { HeavyCoat = "Heavy Coat", GhillieSuitTop = "Ghillie Suit Top", Beanie = "Beanie", ShirtWithLogo = "Shirt",
    SportShoes = "Sports Shoes", PolicePlateCarrier = "Police Plate Carrier", SheriffPlateCarrier = "Police Plate Carrier",
    BlackEnhancedMilitaryRespirator = "Enhanced Military Respirator", EnhancedMilitaryRespirator = "Enhanced Military Respirator", Robe = "Robe" }
  local function dn(id)
    local t = id:match("DA_(%w+)%.")
    for k, v in pairs(NAMES) do if t:match("^" .. k .. "%d*$") or t == k .. "Fall" or t == k .. "Green" then return v end end
    return "?" .. id
  end
  local tagOf = {}
  for _, r in ipairs(Wardrobe.rows(dup, "Torso", nil, dn)) do if r.kind == nil then tagOf[r.id:match("DA_(%w+)%.")] = r.tag or false end end
  local want = { HeavyCoat1 = "1", HeavyCoat2 = "2", GhillieSuitTopFall = "Fall", GhillieSuitTopGreen = "Green", Beanie = "1", Beanie2 = "2",
    ShirtWithLogo1 = "1", ShirtWithLogo2 = "2", SportShoes1 = "1", SportShoes2 = "2", PolicePlateCarrier = "1", PolicePlateCarrier2 = "2",
    SheriffPlateCarrier = "Sheriff", BlackEnhancedMilitaryRespirator = "Black", EnhancedMilitaryRespirator = "1", Robe = false }
  for k, v in pairs(want) do assert(tagOf[k] == v, k .. " tag " .. tostring(tagOf[k]) .. " want " .. tostring(v)) end
  assert(Wardrobe.plain("Heavy Coat", "2") == "Heavy Coat · 2" and Wardrobe.plain("Robe", nil) == "Robe")
  local function flat(p) local t = {} for _, s in ipairs(p) do t[#t + 1] = s.em and ("<" .. s.text .. ">") or s.text end return table.concat(t) end
  local H = Catalog.HIDE
  local function led(...) local l = Wardrobe.ledger(...) return l.kind .. "|" .. flat({ l.look }) .. "|" .. flat({ l.worn }) end
  assert(led("/x", "Black Ops Jacket", "Military Jacket") == "set|<Black Ops Jacket>|Military Jacket")
  assert(led("/x", "Aviators", nil) == "wait|<Aviators>|Nothing")
  assert(led(H, nil, "Black Military Gloves") == "hid|<Hidden>|Black Military Gloves")
  assert(led(H, nil, nil) == "hid|<Hidden>|Nothing")
  assert(led(nil, nil, "Shemagh · 1") == "none|None|Shemagh · 1")
  assert(led(nil, nil, nil) == "none|None|Nothing")
  local order = table.concat(Wardrobe.ORDER, ",")
  assert(order == "Facewear,Headwear,Eyewear,Accessory,Torso,Gloves,Legs,Feet,BodyArmor,Backpack", order)
  local inOrder = {}
  for _, s in ipairs(Wardrobe.ORDER) do inOrder[s] = true end
  for _, s in ipairs(Render.ORDER) do assert(inOrder[s], s) end
  assert(table.concat(Wardrobe.LEGEND, ",") == "set,wait,hid,none")
  assert(Wardrobe.BADGE.set == "Look on" and Wardrobe.BADGE.wait == "Not worn" and Wardrobe.BADGE.hid == "Hidden" and Wardrobe.BADGE.none == "No look")
  assert(Wardrobe.resetText(7) == "7 slots go back to showing what you wear. Hidden items show again.")
  assert(Wardrobe.resetText(1) == "1 slot goes back to showing what you wear. Hidden items show again.")
  for _, n in ipairs({ "Heavy Military Body Armor · 2", "Large Black Military Backpack" }) do
    assert(Wardrobe.cut(n, Wardrobe.LOOK_EMS) == n, n)
  end
  assert(Wardrobe.ems("Enhanced Military Respira… · Black") > Wardrobe.LOOK_EMS)
  assert(Wardrobe.cut("Heavy Military Body Armor · 2", Wardrobe.VALUE_EMS) == "Heavy Military Body Armor · 2")
  local wl = Wardrobe.wornLine(nil, "Military Jacket")
  assert(not wl.warn and flat(wl.parts) == "You wear <Military Jacket>. Pick a look to show instead, or hide it.")
  wl = Wardrobe.wornLine(H, "Military Jacket")
  assert(not wl.warn and flat(wl.parts) == "You wear <Military Jacket>. It is hidden: the slot looks empty.")
  wl = Wardrobe.wornLine("/x", nil)
  assert(wl.warn and flat(wl.parts) == "Nothing worn in this slot. A look shows once you wear an item here.")
  assert(Wardrobe.angle(0.5) == "0°" and Wardrobe.angle(1) == "180°" and Wardrobe.angle(0) == "-180°" and Wardrobe.angle(0.75) == "90°" and Wardrobe.angle(0.501) == "0°")
  assert(Wardrobe.count(0) == "0 looks" and Wardrobe.count(1) == "1 look" and Wardrobe.count(41) == "41 looks")
  local ems = Wardrobe.ems
  assert(ems("MW") > ems("ab") and ems("ab") > ems("il") and ems("") == 0)
  assert(Wardrobe.cut("Riot Helmet", 8.6) == "Riot Helmet")
  local s = Wardrobe.cut("Military Tactical Helmet", 6)
  assert(s:sub(-3) == "…" and ems(s) <= 6 and ("Military Tactical Helmet"):find(s:sub(1, -4), 1, true) == 1 and not s:find(" …", 1, true), s)
  local n, t = Wardrobe.lookText("Military Tactical Helmet", "2", 8.6)
  assert(n:sub(-3) == "…" and t == "2" and ems(n .. " · " .. t) <= 8.6, n)
  n, t = Wardrobe.lookText("Large Pocketed Pants", "Camouflage Green", 8.6)
  assert(t ~= "" and ems(n .. " · " .. t) <= 8.6 and ems(n) >= 3, n .. "|" .. t)
  n, t = Wardrobe.lookText("Riot Helmet", nil, 8.6)
  assert(n == "Riot Helmet" and t == nil)
  local Ui = require("ui")
  local c = Ui.srgb("DB751A", 0.5)
  assert(math.abs(c.R - 0.7084) < 0.001 and math.abs(c.G - 0.1779) < 0.001 and math.abs(c.B - 0.0103) < 0.001 and c.A == 0.5)
  assert(Ui.C.night.A == 0.94 and Ui.C.amber.R == c.R and Ui.C.sel_fill and Ui.C.ok and Ui.C.warn and Ui.C.line and Ui.C.btn_hover)
  local sets, sent, okSet = {}, {}, true
  local rs, sb = Render.setLocal, Sync.broadcast
  Render.setLocal = function(s, l) sets[#sets + 1] = s .. tostring(l) return okSet end
  Sync.broadcast = function(s, l) sent[#sent + 1] = s .. tostring(l) end
  assert(Wardrobe.choose("Torso", "x") == true and #sets == 1 and #sent == 1 and sent[1] == "Torsox")
  assert(Wardrobe.choose("Torso", nil) == true and sent[2] == "Torsonil" and #sent == 2)
  okSet = false
  assert(Wardrobe.choose("Torso", "y") == false and #sent == 2)
  okSet = true
  Sync.broadcast = function() error("boom") end
  assert(Wardrobe.choose("Torso", "z") == true)
  Render.setLocal, Sync.broadcast = rs, sb
  local made, freed, shots = 0, 0, 0
  local sfo, pr, ewd, egt = StaticFindObject, print, ExecuteWithDelay, ExecuteInGameThread
  local rtValid = true
  local rt = { IsValid = function() return rtValid end, SizeX = 256, SizeY = 256 }
  local krl = { IsValid = function() return true end,
    CreateRenderTarget2D = function() made = made + 1 return rt end,
    ReleaseRenderTarget2D = function() freed = freed + 1 end }
  local orig, seen, boom = { IsValid = function() return true end }, {}, false
  local fovSeen
  local cap = { IsValid = function() return true end, TextureTarget = orig, FOVAngle = 90,
    CaptureScene = function(self) shots = shots + 1 seen[#seen + 1] = self.TextureTarget fovSeen = self.FOVAngle if boom then error("cap") end end }
  local imgs = 0
  local function mk() return { pc = {}, pawn = { IsValid = function() return true end, ThumbnailCapture = cap }, img = { SetBrush = function() imgs = imgs + 1 end } } end
  local ok, err = pcall(function()
    print = function() end
    StaticFindObject = function() return krl end
    ExecuteWithDelay = function(_, f) f() end
    ExecuteInGameThread = function(f) f() end
    local c = mk()
    assert(Wardrobe.shot(c) == true and Wardrobe.shot(c) == true)
    assert(made == 1 and imgs == 1 and seen[1] == rt and seen[2] == rt and cap.TextureTarget == rt)
    assert(fovSeen == 35 and cap.FOVAngle == 35)
    boom = true
    assert(Wardrobe.shot(c) == false and cap.TextureTarget == orig and cap.FOVAngle == 90)
    boom = false
    shots = 0
    Wardrobe.ticks = 10
    Wardrobe.captureDue(c)
    assert(shots == 0)
    Wardrobe.shotLater(c)
    Wardrobe.captureDue(c)
    assert(shots == 0)
    Wardrobe.ticks = 15
    Wardrobe.captureDue(c)
    Wardrobe.captureDue(c)
    assert(shots == 1)
    local host = { IsValid = function() return true end, RemoveFromParent = function() end }
    Wardrobe.adopt({ host = host, cap = c })
    Wardrobe.close()
    Wardrobe.close()
    assert(freed == 1 and c.rt == nil)
    Wardrobe.shot(c)
    assert(made == 2)
    Wardrobe.release(c)
    local c2, m, i = mk(), made, imgs
    rtValid = false
    assert(Wardrobe.shot(c2) == false and c2.rt == nil and made == m + 1 and imgs == i and cap.TextureTarget == orig)
  end)
  StaticFindObject, print, ExecuteWithDelay, ExecuteInGameThread = sfo, pr, ewd, egt
  assert(ok, err)
end
do
  local Wardrobe = require("wardrobe")
  local t0 = Wardrobe.ticks
  local pr = print
  print = function() end
  local calls = {}
  local function mkp(fp) return { ["PlayerInFirstPerson?"] = fp, ChangePlayerPerspective = function(_, a, b) calls[#calls + 1] = tostring(a) .. tostring(b) end } end
  local c = { pawn = mkp(true) }
  Wardrobe.thirdPerson(c)
  Wardrobe.release(c)
  Wardrobe.release(c)
  assert(table.concat(calls, ",") == "falsetrue,truetrue")
  calls = {}
  c = { pawn = mkp(false) }
  Wardrobe.thirdPerson(c)
  Wardrobe.release(c)
  assert(#calls == 0)
  c = { pawn = { ["PlayerInFirstPerson?"] = true, ChangePlayerPerspective = function() error("x") end } }
  Wardrobe.thirdPerson(c)
  Wardrobe.release(c)
  assert(c.openedFirst == nil)
  calls = {}
  local p = mkp(true)
  c = { pawn = p }
  Wardrobe.thirdPerson(c)
  p["PlayerInFirstPerson?"] = false
  Wardrobe.reforce(c)
  assert(table.concat(calls, ",") == "falsetrue")
  p["PlayerInFirstPerson?"] = true
  Wardrobe.reforce(c)
  assert(#calls == 1)
  Wardrobe.ticks = Wardrobe.ticks + 1000
  Wardrobe.reforce(c)
  Wardrobe.reforce(c)
  assert(#calls == 2)
  Wardrobe.ticks = Wardrobe.ticks + 3
  Wardrobe.reforce(c)
  assert(#calls == 2)
  Wardrobe.ticks = Wardrobe.ticks + 1
  Wardrobe.reforce(c)
  assert(#calls == 3)
  calls[3] = nil
  Wardrobe.ticks = Wardrobe.ticks + 1000
  Wardrobe.reforce(c)
  assert(#calls == 3)
  Wardrobe.release(c)
  assert(calls[#calls] == "truetrue")
  calls = {}
  local fail = true
  p = { ["PlayerInFirstPerson?"] = true, ChangePlayerPerspective = function(_, a, b) if fail then error("x") end calls[#calls + 1] = tostring(a) .. tostring(b) end }
  c = { pawn = p }
  Wardrobe.thirdPerson(c)
  fail = false
  Wardrobe.ticks = Wardrobe.ticks + 1000
  Wardrobe.reforce(c)
  Wardrobe.release(c)
  assert(table.concat(calls, ",") == "falsetrue,truetrue")
  calls = {}
  c = { pawn = mkp(false) }
  Wardrobe.thirdPerson(c)
  p = c.pawn
  p["PlayerInFirstPerson?"] = true
  Wardrobe.ticks = Wardrobe.ticks + 1000
  Wardrobe.reforce(c)
  Wardrobe.release(c)
  assert(table.concat(calls, ",") == "falsetrue" and c.openedFirst == nil)
  calls = {}
  c = { pawn = mkp(true) }
  Wardrobe.thirdPerson(c)
  Wardrobe.adopt({ cap = c })
  Wardrobe.open()
  Wardrobe.toggle()
  assert(#calls == 2 and calls[2] == "truetrue" and c.openedFirst == nil)
  Wardrobe.ticks = t0
  print = pr
end
do
  local Wardrobe = require("wardrobe")
  local cl, cr = Wardrobe.camera({ X = 100, Y = 0, Z = 50 }, { X = 1, Y = 0, Z = 0 }, 220, 20)
  assert(cl.X == 320 and cl.Y == 0 and cl.Z == 70 and math.abs(math.abs(cr.Yaw) - 180) < 1e-6)
  local f = Wardrobe.frame("Headwear", { Z = 90 }, { Z = 90 }, 35, 0.7)
  assert(math.abs(f.dist - 81.55) < 0.05 and math.abs(f.z - 165.6) < 1e-6)
  f = Wardrobe.frame("Legs", { Z = 90 }, { Z = 90 }, 35, 0.7, true)
  assert(math.abs(f.dist - 0.5 * 1.05 * 180 / 0.7 / math.tan(math.rad(17.5))) < 1e-6 and f.z == 90)
  local pr, sfo, fao = print, StaticFindObject, FindAllOf
  local log, placed = {}, {}
  local V = function() return true end
  local seenSrc, seenFov
  local rt = { IsValid = V, SizeX = 1, SizeY = 1 }
  local krl = { IsValid = V, CreateRenderTarget2D = function() return rt end }
  local orig = { IsValid = V }
  local lightAt, lightGone
  local cap = { IsValid = V, TextureTarget = orig, FOVAngle = 90, CaptureSource = 5, PrimitiveRenderMode = 0,
    ShowOnlyComponents = { GetArrayNum = function() return 0 end },
    RelativeLocation = { X = 9, Y = 9, Z = 9 }, RelativeRotation = { Pitch = 1, Yaw = 2, Roll = 3 },
    K2_SetWorldLocationAndRotation = function(_, l) placed[#placed + 1] = l.X end,
    K2_SetRelativeLocationAndRotation = function(_, l) placed[#placed + 1] = l.X end,
    ShowOnlyActorComponents = function() log[#log + 1] = "show" end,
    ClearShowOnlyComponents = function() log[#log + 1] = "clear" end,
    GetWorld = function() return { SpawnActor = function(_, _, loc)
      lightAt = loc.Z
      return { IsValid = V, PointLightComponent = { SetMobility = function() end, SetIntensity = function() end, SetAttenuationRadius = function() end },
        K2_SetActorLocation = function(_, l) lightAt = l.Z end, K2_DestroyActor = function() lightGone = true end }
    end } end,
    CaptureScene = function(self) seenSrc, seenFov = self.CaptureSource, self.FOVAngle error("cap") end }
  local pawn = { IsValid = V, ThumbnailCapture = cap, K2_GetActorLocation = function() return { X = 0, Y = 0, Z = 0 } end,
    GetActorForwardVector = function() return { X = 1, Y = 0, Z = 0 } end }
  local ok, err = pcall(function()
    print = function() end
    StaticFindObject = function() return krl end
    FindAllOf = function() return {} end
    local c = { pc = {}, pawn = pawn, img = { SetBrush = function() end } }
    assert(Wardrobe.CHARACTER_ONLY == true)
    assert(Wardrobe.shot(c) == false)
    assert(cap.CaptureSource == 5 and cap.PrimitiveRenderMode == 0 and cap.TextureTarget == orig and cap.FOVAngle == 90)
    assert(seenSrc == 5)
    assert(log[1] == "show" and log[#log] == "clear" and math.abs(placed[1] - Wardrobe.frame(nil, { Z = 0 }, { Z = 90 }, 35, 0.9, true).dist) < 1e-6 and placed[#placed] == 9)
    assert(seenFov == 35 and cap.FOVAngle == 90 and lightAt == 90 and lightGone == nil and c.light ~= nil)
    Wardrobe.release(c)
    assert(lightGone == true and c.light == nil)
    pawn.GetActorBounds = function(_, _, o, e) o.X, o.Y, o.Z, e.X, e.Y, e.Z = 0, 0, 90, 30, 30, 90 end
    c.slot = "Headwear"
    placed = {}
    Wardrobe.shot(c)
    assert(math.abs(placed[1] - 114.17) < 0.05 and cap.FOVAngle == 90)
    c.whole, placed = true, {}
    Wardrobe.shot(c)
    assert(math.abs(placed[1] - 1.05 * 180 * 0.5 / 0.90 / math.tan(math.rad(17.5))) < 0.05)
    c.whole = nil
    Wardrobe.CHARACTER_ONLY = false
    log, placed = {}, {}
    Wardrobe.shot(c)
    assert(#log == 0 and #placed == 0)
  end)
  Wardrobe.CHARACTER_ONLY = true
  print, StaticFindObject, FindAllOf = pr, sfo, fao
  assert(ok, err)
end
do
  local Wardrobe = require("wardrobe")
  local pr, sfo, fao = print, StaticFindObject, FindAllOf
  local V = function() return true end
  local placed, caps, cleared, lightGone = 0, 0, 0, 0
  local rel
  local capOk = true
  local orig = { IsValid = V }
  local cap = { IsValid = function() return capOk end, TextureTarget = orig, FOVAngle = 90, CaptureSource = 5, PrimitiveRenderMode = 0,
    ShowOnlyComponents = { GetArrayNum = function() return 0 end },
    K2_GetComponentLocation = function() return { X = 100, Y = 100, Z = 100 } end,
    K2_GetComponentRotation = function() return { Pitch = 7, Yaw = 7, Roll = 7 } end,
    RelativeLocation = { X = 9, Y = 9, Z = 9 }, RelativeRotation = { Pitch = 1, Yaw = 2, Roll = 3 },
    K2_SetWorldLocationAndRotation = function() placed = placed + 1 end,
    K2_SetRelativeLocationAndRotation = function(_, l, r) rel = { l = l, r = r } end,
    ShowOnlyActorComponents = function() end,
    ClearShowOnlyComponents = function() cleared = cleared + 1 end,
    GetWorld = function() return { SpawnActor = function()
      return { IsValid = V, PointLightComponent = { SetMobility = function() end, SetIntensity = function() end, SetAttenuationRadius = function() end },
        K2_SetActorLocation = function() end, K2_DestroyActor = function() lightGone = lightGone + 1 end }
    end } end,
    CaptureScene = function() caps = caps + 1 end }
  local pawn = { IsValid = V, ThumbnailCapture = cap, K2_GetActorLocation = function() return { X = 0, Y = 0, Z = 0 } end,
    GetActorForwardVector = function() return { X = 1, Y = 0, Z = 0 } end }
  local rt = { IsValid = V, SizeX = 1, SizeY = 1, GetFullName = function() return "rt" end }
  local krl = { IsValid = V, CreateRenderTarget2D = function() return rt end, ReleaseRenderTarget2D = function() end }
  local ok, err = pcall(function()
    print = function() end
    StaticFindObject = function() return krl end
    FindAllOf = function() return {} end
    local c = { pc = {}, pawn = pawn, img = { SetBrush = function() end } }
    for _ = 1, 5 do assert(Wardrobe.shot(c) == true) end
    assert(placed == 1 and caps == 5 and cleared == 0 and cap.TextureTarget == rt)
    Wardrobe.shotLater(c)
    assert(Wardrobe.shot(c) == true)
    assert(placed == 2 and caps == 6 and cleared == 1)
    capOk = false
    assert(Wardrobe.shot(c) == false and caps == 6 and c.staged == nil)
    capOk = true
    cap.TextureTarget, cap.FOVAngle, cap.PrimitiveRenderMode, c.rt = orig, 90, 0, nil
    Wardrobe.shot(c)
    local host = { IsValid = V, RemoveFromParent = function() end }
    Wardrobe.adopt({ host = host, cap = c })
    Wardrobe.close()
    Wardrobe.close()
    assert(cleared == 2 and cap.TextureTarget == orig and cap.FOVAngle == 90 and lightGone == 1 and c.staged == nil)
    assert(rel.l.X == 9 and rel.r.Yaw == 2)
    c.angle = "x"
    assert(Wardrobe.shot(c) == false and c.staged == nil)
    c.angle = nil
    assert(Wardrobe.shot(c) == true and c.staged ~= nil)
    local p = placed
    cap.TextureTarget = orig
    assert(Wardrobe.shot(c) == true and placed == p + 1 and cap.TextureTarget == c.rt)
  end)
  print, StaticFindObject, FindAllOf = pr, sfo, fao
  assert(ok, err)
end
do
  local Render = require("render")
  local set = { Helmet = true }
  local list = {
    { class = "Headset", socket = "Headwear" },
    { class = "Helmet", socket = "Headwear" },
    { class = "Tagged", slot = "Jig.PlayerSlot.Headwear" },
  }
  assert(Render.pick({ list[1], list[2] }, "Jig.PlayerSlot.Headwear", "Headwear", set) == list[2])
  assert(Render.pick({ list[1] }, "Jig.PlayerSlot.Headwear", "Headwear", set) == nil)
  assert(Render.pick({ list[1], list[2] }, "Jig.PlayerSlot.Headwear", "Headwear", nil) == nil)
  assert(Render.pick({ list[3], list[2] }, "Jig.PlayerSlot.Headwear", "Headwear", { Tagged = true, Helmet = true }) == list[3])
  assert(Render.pick({ list[3], list[1] }, "Jig.PlayerSlot.Headwear", "Headwear", { Tagged = true }) == list[3])
  local other = { class = "Helmet", socket = "Mask" }
  assert(Render.pick({ other }, "x", "Headwear", set) == other)
  assert(Render.pick({ { class = "Headset", socket = "Headwear" } }, "x", "Headwear", { Headset = true, Helmet = true }).class == "Headset")
  local scarf = { class = "BP_ScarfPickup_C", socket = "Scarf" }
  assert(Render.pick({ list[1], scarf }, "x", "Headwear", { BP_ScarfPickup_C = true }) == scarf)
  assert(Render.socketFor("/Equipment/Accessories/DA_Scarf_Black") == "Scarf" and Render.socketFor("DA_ShemaghTan") == "Scarf")
  assert(Render.socketFor("/Equipment/Accessories/DA_MilitaryTacticalHeadset") == "Headwear")
  local function obj(n, extra)
    local o = { IsValid = function() return true end, GetFullName = function() return "T " .. n end }
    for k, v in pairs(extra or {}) do o[k] = v end
    return o
  end
  local function comp(n, mesh)
    local c = obj(n, { StaticMesh = mesh })
    c.SetStaticMesh = function(self, m) self.StaticMesh = m end
    return c
  end
  local att, sock = {}, "Headwear"
  local rootC
  rootC = obj("root", { GetAttachSocketName = function() return sock end, GetAttachParent = function() return "par" end,
    RelativeLocation = { X = 1, Y = 2, Z = -3 }, RelativeRotation = { Pitch = 4, Yaw = 5, Roll = 6 }, RelativeScale3D = { X = 1, Y = 1, Z = 1 },
    K2_AttachToComponent = function(self, p, s)
      att[#att + 1] = s sock = s
      self.RelativeLocation, self.RelativeRotation, self.RelativeScale3D = { X = 0, Y = 0, Z = 0 }, { Pitch = 0, Yaw = 0, Roll = 0 }, { X = 1, Y = 1, Z = 1 }
    end,
    K2_SetRelativeLocationAndRotation = function(self, l, r) self.RelativeLocation, self.RelativeRotation = l, r end,
    SetRelativeScale3D = function(self, s) self.RelativeScale3D = s end })
  local FN = FName
  FName = function(s) return s end
  local act = obj("act", { K2_GetRootComponent = function() return rootC end })
  Render.seat(act, obj("/Equipment/Accessories/DA_Scarf_Black"))
  assert(sock == "Scarf" and #att == 1)
  Render.seat(act, obj("/Equipment/Accessories/DA_ShemaghTan"))
  assert(#att == 1)
  Render.seat(act, nil)
  assert(sock == "Headwear" and #att == 2)
  assert(rootC.RelativeLocation.Z == -3 and rootC.RelativeRotation.Yaw == 5 and rootC.RelativeScale3D.X == 1)
  Render.seat(act, obj("DA_Headset"))
  assert(#att == 2)
  FName = FN
  local mA, mB, mX = obj("mA"), obj("mB"), obj("mX")
  local cA = comp("cA", mA)
  assert(Render.setMesh(cA, mX) == true and cA.StaticMesh == mX)
  assert(Render.setMesh(cA, mX) == true and cA.StaticMesh == mX)
  local cB = comp("cB", mB)
  assert(Render.setMesh(cB, mX) == true and cB.StaticMesh == mX)
  assert(Render.setMesh(cB, nil) == true and cB.StaticMesh == mB)
  assert(Render.setMesh(cA, nil) == true and cA.StaticMesh == mA)
  local cOld, cNew = comp("cOld", mA), comp("cNew", mB)
  cOld.GetAddress = function() return 77 end
  cNew.GetAddress = cOld.GetAddress
  Render.setMesh(cOld, mX)
  Render.setMesh(cNew, mX)
  Render.setMesh(cNew, nil)
  assert(cNew.StaticMesh == mB, "reused address restores another item's mesh")
  local function v3(x, y, z) return { X = x, Y = y, Z = z } end
  local function tf(x, sc) return { Rotation = { X = 0, Y = 0, Z = 0, W = 1 }, Translation = v3(x, 0, 0), Scale3D = v3(sc, sc, sc) } end
  local function da(t) return { EquippedTransform = t } end
  assert(Render.equipped(da(tf(1, 2))).Scale3D.X == 2)
  assert(Render.equipped(da(nil)) == nil)
  for _, k in ipairs({ "X", "Y", "Z" }) do
    local z = tf(1, 2)
    z.Scale3D[k] = 0
    assert(Render.equipped(da(z)) == nil)
  end
  local function xcomp(n, mesh)
    local c = comp(n, mesh)
    c.RelativeLocation, c.RelativeRotation, c.RelativeScale3D = v3(5, 5, 5), { Pitch = 0, Yaw = 0, Roll = 0 }, v3(1, 1, 1)
    c.K2_SetRelativeTransform = function(self, t) self.RelativeLocation, self.RelativeScale3D = t.Translation, t.Scale3D end
    c.K2_SetRelativeLocationAndRotation = function(self, l, r) self.RelativeLocation, self.RelativeRotation = l, r end
    c.SetRelativeScale3D = function(self, s) self.RelativeScale3D = s end
    return c
  end
  local cX = xcomp("cX", mA)
  Render.setMesh(cX, mX, nil, tf(7, 2))
  assert(cX.RelativeLocation.X == 7 and cX.RelativeScale3D.X == 2)
  Render.setMesh(cX, mX, nil, tf(9, 3))
  assert(cX.RelativeLocation.X == 9 and cX.RelativeScale3D.X == 3)
  Render.setMesh(cX, mX)
  assert(cX.RelativeLocation.X == 5 and cX.RelativeScale3D.X == 1)
  local cD, calls = xcomp("cD", mA), 0
  local setT = cD.K2_SetRelativeTransform
  cD.K2_SetRelativeTransform = function(self, t) calls = calls + 1 setT(self, t) end
  Render.setMesh(cD, mX, nil, tf(7, 2))
  Render.setMesh(cD, mX, nil, tf(7, 2))
  assert(calls == 1 and cD.RelativeLocation.X == 7)
  cD.RelativeLocation, cD.RelativeScale3D = v3(0, 0, 0), v3(1, 1, 1)
  Render.setMesh(cD, mX, nil, tf(7, 2))
  assert(calls == 2 and cD.RelativeLocation.X == 7 and cD.RelativeScale3D.X == 2)
  local cZ = xcomp("cZ", mA)
  cZ.RelativeLocation = v3(0, 0, 0)
  Render.setMesh(cZ, nil)
  cZ.RelativeLocation = v3(1, 0, 12)
  Render.setMesh(cZ, mX, nil, tf(7, 2))
  Render.setMesh(cZ, mX)
  assert(cZ.RelativeLocation.X == 1 and cZ.RelativeLocation.Z == 12)
  local lines, real = {}, print
  local pawn = obj("pawn", { IsLocallyControlled = function() return false end, ["HeadwearEquipped?"] = true })
  StaticFindObject = function() return obj("sf") end
  FindAllOf = function() return {} end
  print = function(s) lines[#lines + 1] = s end
  Render.init(require("store").new(), require("catalog").build({ { id = "h1", slot = "Headwear", hasModel = true } }), function() return true end)
  assert(Render.applyRemote(pawn, "Headwear", "h1") == false)
  assert(Render.applyRemote(pawn, "Headwear", "h1") == false)
  assert(Render.applyRemote(pawn, "Headwear", nil) == false)
  print = real
  StaticFindObject, FindAllOf = nil, nil
  assert(#lines == 1, #lines)
end
local TICK
do
  local Render, Catalog, Store = require("render"), require("catalog"), require("store")
  local function o(name, extra)
    local t = { IsValid = function() return true end, GetFullName = function() return "T " .. name end }
    for k, v in pairs(extra or {}) do t[k] = v end
    return t
  end
  local mesh0, meshL, mat0, matL = o("/m/orig"), o("/m/look"), o("/mat/orig"), o("/mat/look")
  local function mkComp(name)
    local c = o("/c/" .. name, { StaticMesh = mesh0, mat = mat0 })
    c.SetStaticMesh = function(self, m) self.StaticMesh = m end
    c.GetMaterial = function(self) return self.mat end
    c.SetMaterial = function(self, _, m) self.mat = m end
    return c
  end
  local classH = o("/Game/BP_HPickup_C")
  local classCopy = function() return o("/Game/BP_HPickup_C") end
  assert(classCopy() ~= classH)
  local dir = "/Game/Inventory/Items/DataAssets/Equipment/Headwear/"
  local lookDA = o(dir .. "DA_Look.DA_Look", { StaticMeshToInspect = meshL, AlternateMaterialToInspect = matL, PickupClass = classCopy() })
  local matB = o("/mat/B")
  local meshB = o("/m/B", { GetMaterial = function() return matB end })
  local lookB = o(dir .. "DA_LookB.DA_LookB", { StaticMeshToInspect = meshB, PickupClass = classH })
  local wornDA = o(dir .. "DA_Worn.DA_Worn", { StaticMeshToInspect = mesh0, PickupClass = classCopy() })
  local function mkActor(comp)
    return o("/a/" .. comp.GetFullName():sub(3), { GetClass = function() return classH end, K2_GetComponentsByClass = function() return { comp } end })
  end
  local kids = {}
  local root = o("/root", { GetNumChildrenComponents = function() return #kids end, GetChildComponent = function(_, i) return kids[i + 1] end })
  local function attach(actor)
    kids[#kids + 1] = o("/ch", { GetOwner = function() return actor end, GetAttachSocketName = function() return "Headwear" end })
  end
  local lpawn = o("/pawn/local", { IsLocallyControlled = function() return true end, ["HeadwearEquipped?"] = true, K2_GetRootComponent = function() return root end, Mesh = o("/mesh") })
  local tiles = {}
  local pawns = { lpawn }
  FindAllOf = function(c)
    if c == "JSI_Slot_C" then return tiles end
    if c == "JigsawItem_DataAsset_C" then return { lookDA, wornDA, lookB } end
    if c == "BP_PlayerCharacter_C" then return pawns end
  end
  StaticFindObject = function(n) return o(n) end
  local loops = {}
  LoopInGameThreadWithDelay = function(_, f) loops[#loops + 1] = f end
  ExecuteInGameThreadWithDelay = function() end
  local real = print
  print = function() end
  local lookId = dir .. "DA_Look.DA_Look"
  local store = Store.new()
  store:set(Render.CHAR_ID, "Headwear", lookId)
  Render.init(store, Catalog.build({}), function() return true end)
  assert(loops[1])
  TICK = loops[1]
  local finds, realFind = 0, FindAllOf
  FindAllOf = function(...) finds = finds + 1 return realFind(...) end
  loops[1]()
  Render.refresh(lpawn, "Headwear")
  Render.restarted()
  for _ = 1, 3 do loops[1]() end
  Render.refresh(lpawn, "Headwear")
  assert(finds == 0, finds)
  loops[1]()
  assert(finds > 0)
  local comp = mkComp("L")
  loops[1]()
  assert(comp.StaticMesh == mesh0)
  attach(mkActor(comp))
  loops[1]()
  assert(comp.StaticMesh == meshL and comp.mat == matL)
  store:clear(Render.CHAR_ID, "Headwear")
  Render.refresh(lpawn, "Headwear")
  assert(comp.StaticMesh == mesh0 and comp.mat == mat0)
  local rcomp = mkComp("R")
  local ract = mkActor(rcomp)
  local entry = { ["Actor_5_6FDDEF454801C671BE34D7B2377175C5"] = ract, ["Slot_4_8843E80049E14A7C56C7E89EF659AAEC"] = { TagName = "Jig.PlayerSlot.Headwear" } }
  local rpawn = o("/pawn/remote", {
    IsLocallyControlled = function() return false end,
    ["HeadwearEquipped?"] = true,
    BP_JigHelperComp = { RepActorsData = { ForEach = function(_, f) f(nil, { get = function() return entry end }) end } },
  })
  assert(Render.applyRemote(rpawn, "Headwear", lookId) == true)
  assert(rcomp.StaticMesh == meshL and rcomp.mat == matL)
  assert(Render.applyRemote(rpawn, "Headwear", nil) == true)
  assert(rcomp.StaticMesh == mesh0 and rcomp.mat == mat0)
  assert(Render.applyRemote(rpawn, "Headwear", lookId) == true and rcomp.mat == matL)
  assert(Render.applyRemote(rpawn, "Headwear", dir .. "DA_LookB.DA_LookB") == true)
  assert(rcomp.StaticMesh == meshB and rcomp.mat == matB)
  local meshW = o("/m/worn")
  classH.GetCDO = function() return o("/cdo", { K2_GetComponentsByClass = function() return { o("/c/cdo", { StaticMesh = meshW }) } end }) end
  assert(Render.applyRemote(rpawn, "Headwear", dir .. "DA_LookB.DA_LookB") == true)
  classH.GetCDO = nil
  assert(rcomp.StaticMesh == meshW, "worn mesh loaded late is not picked up")
  assert(Render.applyRemote(rpawn, "Headwear", nil) == true)
  assert(rcomp.StaticMesh == mesh0 and rcomp.mat == mat0)
  assert(Render.isHead("Headwear") and not Render.isHead("Torso"))
  kids = {}
  local c3 = mkComp("F")
  attach(mkActor(c3))
  local w2 = o(dir .. "DA_W2.DA_W2", { PickupClass = o("/none", { IsValid = function() return false end }) })
  local nvg = o("/Game/Inventory/Items/DataAssets/Attachments/Equipment/NVGs/DA_NVG.DA_NVG")
  local tp = "/Engine/Inv.BP_Inventory_C_1.WidgetTree_2.CHeadWear.WidgetTree_3.JSI_Slot_C_"
  tiles = { o(tp .. "8", { JigDataAsset = nvg }), o(tp .. "9", { JigDataAsset = w2 }) }
  store:set(Render.CHAR_ID, "Headwear", lookId)
  Render.refresh(lpawn, "Headwear")
  assert(c3.StaticMesh == meshL)
  kids = {}
  local seen = {}
  print = function(s) seen[#seen + 1] = s end
  Render.refresh(lpawn, "Headwear")
  Render.refresh(lpawn, "Headwear")
  assert(#seen == 1 and seen[1]:find("socket Headwear, attached", 1, true), seen[1])
  local c4 = mkComp("W")
  local a4 = mkActor(c4)
  a4.K2_GetComponentsByClass = function(_, cls)
    if cls.GetFullName():find("StaticMeshComponent", 1, true) then return {} end
    return { o("/wrap", { IsValid = function() return false end, get = function() return c4 end }) }
  end
  attach(a4)
  Render.refresh(lpawn, "Headwear")
  assert(c4.StaticMesh == meshL)
  print = real
  FindAllOf, StaticFindObject, LoopInGameThreadWithDelay, ExecuteInGameThreadWithDelay = nil, nil, nil, nil
end
do
  do
    local f = assert(io.open("wardrobe.lua", "rb"))
    local text = f:read("*a")
    f:close()
    for _, p in ipairs({ "FindAllOf", "FindFirstOf(\"Border", "FindFirstOf(\"BackgroundBlur", "JSI_Slot", "UpdateItemSnap" }) do
      assert(not text:find(p, 1, true), p .. " in wardrobe.lua")
    end
    for _, p in ipairs({ "%.WidgetStyle", "%.Brush%f[%W]", "%.Font%f[%W]", "%.OutlineSettings%f[%W]", "%.CornerRadii%f[%W]" }) do
      assert(not text:find(p), "struct read off a live widget in wardrobe.lua: " .. p)
    end
    local before = text:sub(1, text:find("function Wardrobe.init", 1, true))
    for _, p in ipairs({ "LoopAsync", "LoopInGameThread", "ExecuteWithDelay", "ExecuteInGameThread", "RegisterHook", "RegisterKeyBind" }) do
      assert(not before:find(p, 1, true), p .. " in wardrobe.lua outside Wardrobe.init")
    end
  end
  local names = { "catalog", "codec", "config", "main", "render", "store", "sync", "ui", "wardrobe" }
  local opener = { "ExecuteInGameThread%(", "ExecuteWithDelay%(", "LoopAsync%(", "NotifyOnNewObject%(" }
  local banned = { "RegisterHook", "NotifyOnNewObject", "installHooks%(", "RegisterKeyBind" }
  local function hit(s, list)
    for _, p in ipairs(list) do if s:find(p) then return true end end
  end
  for _, n in ipairs(names) do
    local f = assert(io.open(n .. ".lua", "rb"))
    local depth, indents = 0, {}
    local ln = 0
    for line in f:lines() do
      ln = ln + 1
      local ind = #line:match("^%s*")
      local isOpen = hit(line, opener) and line:find("function")
      local pos = isOpen and select(2, line:find("ExecuteInGameThread%(")) or 0
      if (#indents > 0 or isOpen) and not line:match("^%s*function ") and not line:find("local function ") then
        local rest = isOpen and line:gsub("^.-function%s*%b()", "", 1) or line
        assert(not hit(rest, banned), n .. ".lua:" .. ln .. " registers a hook inside a callback")
      end
      if isOpen and not line:find("end%)*%s*$") then indents[#indents + 1] = ind
      elseif #indents > 0 and ind == indents[#indents] and line:match("^%s*end%)") then indents[#indents] = nil end
    end
    f:close()
  end
end
do
  local rh, rg, rd, rp = RegisterHook, LoopInGameThreadWithDelay, ExecuteInGameThreadWithDelay, print
  local ok, err = pcall(function()
  local Render = require("render")
  local function o(name, extra)
    local t = { IsValid = function() return true end, GetFullName = function() return "T " .. name end }
    for k, v in pairs(extra or {}) do t[k] = v end
    return t
  end
  local real = print
  print = function() end
  local pcs = { o("/pc/remote", { IsLocalController = function() return false end }), o("/pc/local", { IsLocalController = function() return true end }) }
  local invs = { o("/inv/a", { IsInViewport = function() return false end }), o("/inv/b", { IsInViewport = function() return true end }) }
  FindAllOf = function(c)
    if c == "PlayerController" then return pcs end
    if c == "BP_Inventory_C" then return invs end
  end
  assert(Render.localPc() == pcs[2])
  assert(Render.openInventory() == invs[2])
  invs[2].IsInViewport = function() return false end
  assert(Render.openInventory() == nil)
  local mine = o("/pc/mine")
  pcs[2].IsLocalController = function() return false end
  FindAllOf = function(c)
    if c == "PlayerController" then return pcs end
    if c == "BP_PlayerCharacter_C" then return { o("/pawn", { IsLocallyControlled = function() return true end, Controller = mine }) } end
  end
  Render.restarted()
  assert(Render.localPc() == mine)
  local attaches = 0
  local mesh = o("/m/shirt")
  local comp = o("/c/torso", { SkeletalMeshAsset = o("/m/old") })
  local daId = "/Game/Inventory/Items/DataAssets/Equipment/Clothing/Torso/DA_Shirt.DA_Shirt"
  local da = o(daId, { ClothingSettings = { ["MaleMesh_55_C39419A54F846168C8ACC7B8047249B8"] = mesh } })
  local pawn = o("/pawn/remote", { IsLocallyControlled = function() return false end, ["ClothingTorsoEquipped?"] = true, Clothing_Torso = comp,
    MC_AttachClothing = function(_, c, m) attaches = attaches + 1 c.SkeletalMeshAsset = m end })
  FindAllOf = function(c) if c == "JigsawItem_DataAsset_C" then return { da } end return {} end
  StaticFindObject = function(n) return o(n) end
  FName = function(x) return x end
  Render.restarted()
  assert(Render.applyRemote(pawn, "Torso", daId) == true and attaches == 1)
  assert(Render.applyRemote(pawn, "Torso", daId) == true and attaches == 1)
  local Store, Catalog = require("store"), require("catalog")
  local lcomp = o("/c/ltorso", { SkeletalMeshAsset = o("/m/lold") })
  local lattaches = 0
  local lpawn = o("/pawn/local", { IsLocallyControlled = function() return true end, ["ClothingTorsoEquipped?"] = true, Clothing_Torso = lcomp,
    K2_GetRootComponent = function() return o("/root") end, Mesh = o("/mesh"), IsActorBeingDestroyed = function() return false end,
    MC_AttachClothing = function(_, c, m) lattaches = lattaches + 1 c.SkeletalMeshAsset = m end })
  FindAllOf = function(c)
    if c == "JigsawItem_DataAsset_C" then return { da } end
    if c == "BP_PlayerCharacter_C" then return { lpawn } end
    return {}
  end
  local regs, delayed = {}, {}
  RegisterHook = function(n, ...) regs[n] = { ... } end
  ExecuteInGameThreadWithDelay = function(_, f) delayed[#delayed + 1] = f end
  local store = Store.new()
  store:set(Render.CHAR_ID, "Torso", daId)
  Render.init(store, Catalog.build({}), function() return true end)
  for _ = 1, 5 do TICK() end
  assert(lattaches == 1 and lcomp.SkeletalMeshAsset == mesh)
  Render.restarted()
  lattaches = 0
  for _ = 1, 5 do TICK() end
  local reg = regs["/Game/Blueprints/BP_PlayerCharacter.BP_PlayerCharacter_C:MC_AttachClothing"]
  assert(reg and reg[1] and reg[2] == nil)
  local hook = reg[1]
  local remoteLooks = { Torso = daId }
  local onRemoteCalls = 0
  Render.onRemote = function(p, s)
    onRemoteCalls = onRemoteCalls + 1
    if remoteLooks[s] then Render.applyRemote(p, s, remoteLooks[s]) end
  end
  local function ctx(p) return { get = function() return p end } end
  local function part(n) return { get = function() return n end } end
  local real_ = o("/m/real")
  comp.SkeletalMeshAsset = real_
  attaches, onRemoteCalls = 0, 0
  hook(ctx(pawn), comp, real_, nil, true, part("Torso"), false)
  assert(comp.SkeletalMeshAsset == mesh and attaches == 1 and onRemoteCalls == 1)
  hook(ctx(pawn), comp, real_, nil, true, part("Torso"), false)
  assert(attaches == 1)
  local viaGame = pawn.MC_AttachClothing
  pawn.MC_AttachClothing = function(self, c, m, p, male)
    viaGame(self, c, m)
    hook(ctx(pawn), c, m, p, male, part("Torso"), false)
  end
  comp.SkeletalMeshAsset = real_
  attaches, onRemoteCalls = 0, 0
  hook(ctx(pawn), comp, real_, nil, true, part("Torso"), false)
  assert(attaches == 1 and onRemoteCalls == 1 and comp.SkeletalMeshAsset == mesh)
  attaches, onRemoteCalls = 0, 0
  hook(ctx(pawn), comp, real_, nil, true, part("Legs"), false)
  assert(attaches == 0 and onRemoteCalls == 1)
  lcomp.SkeletalMeshAsset = real_
  lattaches, onRemoteCalls = 0, 0
  hook(ctx(lpawn), lcomp, real_, nil, true, part("Torso"), false)
  assert(lcomp.SkeletalMeshAsset == mesh and lattaches == 1 and onRemoteCalls == 0)
  lattaches = 0
  hook(ctx(lpawn), lcomp, real_, nil, true, part("Legs"), false)
  assert(lattaches == 0)
  assert(#delayed == 1, "reapplies share one delayed flush")
  for _ = 1, 3 do if #delayed == 0 then break end table.remove(delayed, 1)() end
  assert(#delayed == 0, "delayed flush drains the reapply queue")
  print = real
  FindAllOf, StaticFindObject, FName = nil, nil, nil
  end)
  RegisterHook, LoopInGameThreadWithDelay, ExecuteInGameThreadWithDelay, print = rh, rg, rd, rp
  if not ok then error(err, 0) end
end

do
  local Render, Catalog, Store = require("render"), require("catalog"), require("store")
  local names, finds, comps, addr = 0, 0, 0, 0
  local function o(name, extra)
    addr = addr + 1
    local a = addr
    local t = { IsValid = function() return true end, GetFullName = function() names = names + 1 return "T " .. name end, GetAddress = function() return a end }
    for k, v in pairs(extra or {}) do t[k] = v end
    return t
  end
  local kids, walks = {}, 0
  local root = o("/root", { GetNumChildrenComponents = function() walks = walks + 1 return #kids end, GetChildComponent = function(_, i) return kids[i + 1] end })
  local pawn = o("/pawn/heads", { IsLocallyControlled = function() return true end, K2_GetRootComponent = function() return root end, Mesh = o("/mesh"),
    IsActorBeingDestroyed = function() return false end })
  local das, store = {}, Store.new()
  for _, s in ipairs({ { "Headwear", "Headwear" }, { "Facewear", "Facewear" }, { "Eyewear", "Eyewear" }, { "Accessory", "Accessories" }, { "Backpack", "Backpacks" } }) do
    local slot, dir = s[1], s[2]
    pawn[slot .. "Equipped?"] = true
    local cls = o("/Game/BP_" .. slot .. "_C", { GetCDO = function() return o("/cdo", { K2_GetComponentsByClass = function() comps = comps + 1 return {} end }) end })
    local comp = o("/c/" .. slot, { StaticMesh = o("/m/orig" .. slot), SetStaticMesh = function(self, m) self.StaticMesh = m end, GetMaterial = function() end })
    local actor = o("/a/" .. slot, { GetClass = function() return cls end, K2_GetComponentsByClass = function() comps = comps + 1 return { comp } end,
      GetAttachParentActor = function() return pawn end })
    kids[#kids + 1] = o("/ch/" .. slot, { GetOwner = function() return actor end, GetAttachSocketName = function() return slot end })
    local id = "/Game/Inventory/Items/DataAssets/Equipment/" .. dir .. "/DA_" .. slot .. ".DA_" .. slot
    das[#das + 1] = o(id, { StaticMeshToInspect = o("/m/look" .. slot), PickupClass = cls })
    store:set(Render.CHAR_ID, slot, id)
  end
  local rf, rs, rp = FindAllOf, StaticFindObject, print
  FindAllOf = function(c)
    finds = finds + 1
    if c == "JigsawItem_DataAsset_C" then return das end
    if c == "BP_PlayerCharacter_C" then return { pawn } end
    return {}
  end
  StaticFindObject = function(n) return o(n) end
  print = function() end
  ExecuteInGameThread, FName = function(f) f() end, function(x) return x end
  Render.init(store, Catalog.build({}), function() return true end)
  for _ = 1, 4 do TICK() end
  walks = 0
  TICK()
  local first = walks
  walks, names, finds, comps = 0, 0, 0, 0
  TICK()
  TICK()
  local steady = walks
  local cost = { names = names, finds = finds, comps = comps }
  print, FindAllOf, StaticFindObject, ExecuteInGameThread, FName = rp, rf, rs, nil, nil
  assert(first == 1, "first tick walks " .. first)
  assert(steady == 0, "steady ticks walk " .. steady)
  assert(cost.names == 0 and cost.finds == 0 and cost.comps == 0, "steady ticks: names " .. cost.names .. " finds " .. cost.finds .. " comps " .. cost.comps)
end
do
  local c = require("config")
  assert(c.debug == false and c.Log == nil, "debug off by default")
  local Render = require("render")
  local out, rp = {}, print
  print = function(s) out[#out + 1] = s end
  Render.debug("hidden")
  Render.log("info")
  Render.config.debug = true
  Render.debug("shown")
  Render.config.debug = false
  print = rp
  local all = table.concat(out)
  assert(not all:find("hidden", 1, true), "debug quiet when off")
  assert(all:find("[SD-KranesVanitySlots] debug: shown", 1, true), "debug printed when on")
  assert(all:find("[SD-KranesVanitySlots] info", 1, true), "info printed")
end
do
  local Catalog, Store, Codec = require("catalog"), require("store"), require("codec")
  local H = Catalog.HIDE
  assert(H == "!hide")
  local cat = Catalog.build({ { id = "/G/DA_A.DA_A", slot = "Torso", hasModel = true } })
  assert(Catalog.has(cat, "Torso", H) and Catalog.has(cat, "Legs", H) and not Catalog.has(cat, "Torso", "!other"))
  for _, l in ipairs(Catalog.looksFor(cat, "Torso")) do assert(l ~= H) end
  local s = Store.new()
  s:set("default", "Gloves", H)
  assert(Catalog.resolve(cat, s, "default", "Gloves", true) == H and Catalog.resolve(cat, s, "default", "Gloves", false) == nil)
  assert(Store.decode(s:encode()):get("default", "Gloves") == H)
  local k, sl, lk = Codec.decode(Codec.encode("7", "Gloves", H))
  assert(k == "7" and sl == "Gloves" and lk == H)
end
do
  local Render = require("render")
  assert(Render.skinPath("Hands", true) == "/Game/PlayerModel/BodyParts/SK_Chr_Hands.SK_Chr_Hands")
  assert(Render.skinPath("Arms", false) == "/Game/PlayerModel/BodyParts/Female/SK_Chr_Female_Arms.SK_Chr_Female_Arms")
  assert(Render.skinPath("Torso", true) == "/Game/PlayerModel/BodyParts/Male/SK_Chr_Male_Torso.SK_Chr_Male_Torso")
  local sets, objs = {}, {}
  local function obj(name) return { IsValid = function() return true end, GetAddress = function() return name end, GetFullName = function() return "X " .. name end } end
  local function comp(name, mesh)
    local c = obj(name)
    c.SkeletalMeshAsset = mesh
    c.SetSkeletalMeshAsset = function(self, m) sets[#sets + 1] = name .. "=" .. (m and m:GetAddress() or "nil") self.SkeletalMeshAsset = m end
    c.SetMaterial = function() sets[#sets + 1] = name .. ".mat" end
    return c
  end
  local sfo = StaticFindObject
  StaticFindObject = function(p) objs[p] = objs[p] or obj(p) return objs[p] end
  local pawn = obj("pawn")
  pawn["IsPlayerMale?"], pawn.SkinColor = true, obj("skin")
  pawn.Clothing_Gloves, pawn.Hands = comp("Clothing_Gloves", obj("glove")), comp("Hands", nil)
  local ok, err = pcall(function()
    assert(Render.hide(pawn, "Gloves") == true)
    assert(table.concat(sets, ",") == "Clothing_Gloves=nil,Hands=/Game/PlayerModel/BodyParts/SK_Chr_Hands.SK_Chr_Hands,Hands.mat", table.concat(sets, ","))
    local n = #sets
    assert(Render.hide(pawn, "Gloves") == true and #sets == n, "hide again changes nothing")
    pawn.Hands.SkeletalMeshAsset = nil
    assert(Render.hide(pawn, "Gloves") == true and #sets == n + 2, "a re-dress that nulled the skin is undone")
    pawn.Clothing_Armor = comp("Clothing_Armor", obj("vest"))
    sets = {}
    assert(Render.hide(pawn, "BodyArmor") == true and table.concat(sets, ",") == "Clothing_Armor=nil")
  end)
  StaticFindObject = sfo
  assert(ok, err)
end
for _, n in ipairs({ "catalog.lua", "codec.lua", "config.lua", "main.lua", "render.lua", "store.lua", "sync.lua", "ui.lua", "wardrobe.lua" }) do
  local f = assert(io.open(n, "rb"))
  local s = f:read("*a")
  f:close()
  for _, p in ipairs({ "LoopAsync", "ExecuteWithDelay", "ExecuteInGameThread%(%s*function" }) do
    assert(not s:find(p), n .. " runs Lua off the game thread or passes an inline callback: " .. p)
  end
end

print("selftest ok")