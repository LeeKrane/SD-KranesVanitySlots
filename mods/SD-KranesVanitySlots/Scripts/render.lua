local Catalog = require("catalog")
local cok, config = pcall(require, "config")
if not cok then config = { debug = false } end

local Render = {}
Render.config = config

local F_MALE = "MaleMesh_55_C39419A54F846168C8ACC7B8047249B8"
local F_FEMALE = "FemaleMesh_56_759E5B484609B6B259ECB5ACB9BFA58A"
local F_PARTS = "BodyPartSettings_60_19AFB636484813B2DE1483A03355E921"
local F_DA = "DA_7_6FDDEF454801C671BE34D7B2377175C5"
local F_PRIM = "Primitive_10_73CBE8904497C494E7AB7D8EEE5E5411"
local F_SLOT = "Slot_4_8843E80049E14A7C56C7E89EF659AAEC"
local F_ACTOR = "Actor_5_6FDDEF454801C671BE34D7B2377175C5"
local PLAYER = "/Game/Blueprints/BP_PlayerCharacter.BP_PlayerCharacter_C:"

Render.CHAR_ID = "default"

local ORDER = { "Torso", "Legs", "Feet", "Gloves", "BodyArmor", "Headwear", "Facewear", "Eyewear", "Accessory", "Backpack" }
Render.ORDER = ORDER
local SLOTS = {
  Torso = { comp = "Clothing_Torso", flag = "ClothingTorsoEquipped?", part = "Torso", gendered = true,
    onrep = "OnRep_ClothingTorsoEquipped?", dir = "/Equipment/Clothing/Torso/" },
  Legs = { comp = "Clothing_Legs", flag = "ClothingLegsEquipped?", part = "Legs", gendered = true,
    onrep = "OnRep_ClothingLegsEquipped?", dir = "/Equipment/Clothing/Legs/" },
  Feet = { comp = "Clothing_Feet", flag = "ClothingFeetEquipped?", part = "Feet", gendered = true,
    onrep = "OnRep_ClothingFeetEquipped?", dir = "/Equipment/Clothing/Feet/" },
  Gloves = { comp = "Clothing_Gloves", flag = "ClothingGlovesEquipped?", part = "Gloves", gendered = false,
    onrep = "OnRep_ClothingGlovesEquipped?", dir = "/Equipment/Clothing/Gloves/" },
  BodyArmor = { comp = "Clothing_Armor", flag = "BodyArmorEquipped?", part = "None", gendered = false,
    onrep = "OnRep_BodyArmorEquipped?", dir = "/Equipment/BodyArmor/" },
  Headwear = { socket = "Headwear", tile = "CHeadWear", flag = "HeadwearEquipped?", onrep = "OnRep_HeadwearEquipped?", dir = "/Equipment/Headwear/" },
  Facewear = { socket = "Mask", tile = "CFaceWear", flag = "FacewearEquipped?", onrep = "OnRep_FacewearEquipped?", dir = "/Equipment/Facewear/" },
  Eyewear = { socket = "Eyewear", tile = "CEyewear", flag = "EyewearEquipped?", onrep = "OnRep_EyewearEquipped?", dir = "/Equipment/Eyewear/" },
  Accessory = { socket = "Headwear", tile = "CAccessories", flag = "AccessoryEquipped?", onrep = "OnRep_AccessoryEquipped?", dir = "/Equipment/Accessories/" },
  Backpack = { socket = "backpack", tile = "CBackpack", flag = "BackpackEquipped?", onrep = "OnRep_BackpackEquipped?", dir = "/Equipment/Backpacks/" },
}
local BY_ONREP = {}
for slot, d in pairs(SLOTS) do BY_ONREP[d.onrep] = slot d.slot = slot end
local SKIN = { Torso = { "Torso", "Arms", "Biceps" }, Legs = { "Legs", "LowerThighs", "LowerLegs" }, Feet = { "Feet" }, Gloves = { "Hands" }, BodyArmor = {} }
local BY_PART = { Torso = "Torso", Legs = "Legs", Feet = "Feet", Gloves = "Gloves", None = "BodyArmor" }

local state = { store = nil, save = function() return false end, catalog = {}, das = {}, worn = {}, orig = {}, sockets = {}, rel = {}, logged = {}, classes = {}, byClass = {}, heads = {}, parts = {}, hid = {}, skins = {}, stable = 0, loaded = false }
local REAPPLY_DELAY_MS = 100
local SAFETY_INTERVAL_MS = 2000
local applying, pending, hooked, looping, flushing = false, {}, {}, false, false
function Render.log(...)
  local t = table.pack(...)
  for i = 1, t.n do t[i] = tostring(t[i]) end
  print("[SD-KranesVanitySlots] " .. table.concat(t, " ", 1, t.n) .. "\n")
end
function Render.debug(...)
  if config.debug then Render.log("debug:", ...) end
end
local say = Render.log
local dbg = Render.debug

function Render.dataPath(getenv)
  local base = getenv("LOCALAPPDATA")
  if not base or base == "" then return nil end
  return base:gsub("\\", "/") .. "/SurrounDead/Saved/SaveGames/KranesVanitySlots.txt"
end

function Render.slotOfPath(path)
  for _, slot in ipairs(ORDER) do
    if path:find(SLOTS[slot].dir, 1, true) then return slot end
  end
end

function Render.hookSlot(fn, part)
  if fn == "MC_AttachClothing" then return BY_PART[part] end
  return BY_ONREP[fn]
end

function Render.commit(store, save, charId, slot, lookId)
  if lookId then store:set(charId, slot, lookId) else store:clear(charId, slot) end
  save()
end

local function prop(o, n)
  local ok, v = pcall(function() return o[n] end)
  if ok then return v end
end
local function call(o, f, ...)
  local a = table.pack(...)
  local ok, v = pcall(function() return o[f](o, table.unpack(a, 1, a.n)) end)
  if ok then return v end
end
local function valid(o) return call(o, "IsValid") == true end
local function path(o) return (tostring((call(o, "GetFullName"))):gsub("^%S+%s+", "")) end
local function id(o) return call(o, "GetAddress") or path(o) end

local function pickMesh(cs, female)
  local x, y = prop(cs, F_MALE), prop(cs, F_FEMALE)
  if female then x, y = y, x end
  if valid(x) then return x end
  if valid(y) then return y end
end

local function localPawn()
  local c = state.pawn
  if valid(c) and call(c, "IsLocallyControlled") == true then return c end
  state.pawn = nil
  for _, p in ipairs(FindAllOf("BP_PlayerCharacter_C") or {}) do
    if valid(p) and call(p, "IsLocallyControlled") == true then state.pawn = p return p end
  end
end
Render.localPawn = localPawn
Render.util = { prop = prop, call = call, valid = valid }

local function realDA(pawn, slot)
  local found
  pcall(function()
    prop(prop(pawn, "BP_JigHelperComp"), "RepPrimitiveActorsData"):ForEach(function(_, e)
      local entry = e:get()
      local da = entry[F_DA]
      if not valid(da) then da = prop(entry[F_PRIM], "DA") end
      if not found and valid(da) and Render.slotOfPath(path(da)) == slot then found = da end
    end)
  end)
  return found
end

local function meshOf(c)
  for _, n in ipairs({ "SkeletalMeshAsset", "SkeletalMesh" }) do
    local a = prop(c, n)
    if valid(a) then return a end
  end
end

local function getDA(id)
  local da = state.das[id]
  if valid(da) then return da end
  local ok, found = pcall(StaticFindObject, id)
  if ok and valid(found) then state.das[id] = found return found end
end

local function getCatalog()
  if next(state.catalog) == nil then Render.buildCatalog() end
  return state.catalog
end

local function str(v)
  if type(v) == "string" then return v end
  return call(v, "ToString") or tostring(v)
end

local function attached(pawn)
  local out, me = {}, path(pawn)
  local function walk(comp, depth)
    if depth > 6 then return end
    for i = 0, (call(comp, "GetNumChildrenComponents") or 0) - 1 do
      local child = call(comp, "GetChildComponent", i)
      if valid(child) then
        local owner = call(child, "GetOwner")
        if valid(owner) and path(owner) ~= me then
          local cls = call(owner, "GetClass")
          out[#out + 1] = { actor = owner, class = path(cls), raw = tostring(call(cls, "GetFullName")), socket = str(call(child, "GetAttachSocketName")) }
        else
          walk(child, depth + 1)
        end
      end
    end
  end
  local root = call(pawn, "K2_GetRootComponent")
  if valid(root) then walk(root, 0) end
  return out
end

local function repActors(pawn)
  local out = {}
  pcall(function()
    prop(prop(pawn, "BP_JigHelperComp"), "RepActorsData"):ForEach(function(_, e)
      local entry = e:get()
      local actor = entry[F_ACTOR]
      if valid(actor) then
        local ok, tag = pcall(function() return entry[F_SLOT].TagName end)
        out[#out + 1] = { actor = actor, class = path(call(actor, "GetClass")), slot = ok and tag ~= nil and str(tag) or nil }
      end
    end)
  end)
  return out
end

function Render.pick(list, tag, socket, classes)
  if not classes then return end
  for _, e in ipairs(list) do
    if e.slot == tag and classes[e.class] then return e end
  end
  for _, e in ipairs(list) do
    if classes[e.class] then return e end
  end
end

local function unwrap(x)
  if x ~= nil and not valid(x) then
    local ok, g = pcall(function() return x:get() end)
    if ok then return g end
  end
  return x
end

local function staticComp(actor)
  for _, cn in ipairs({ "StaticMeshComponent", "MeshComponent" }) do
    local arr = call(actor, "K2_GetComponentsByClass", StaticFindObject("/Script/Engine." .. cn))
    local c
    local function add(x)
      x = unwrap(x)
      if not c and valid(x) then c = x end
    end
    if type(arr) == "table" then
      for _, x in ipairs(arr) do add(x) end
    elseif arr ~= nil then
      pcall(function() arr:ForEach(function(_, e) add(e:get()) end) end)
    end
    if c then return c end
  end
end

local function sameObj(a, b) return valid(a) and valid(b) and id(a) == id(b) end

local function failOnce(key, ...)
  if state.logged[key] then return end
  state.logged[key] = true
  say(...)
end

local function noteOnce(key, ...)
  if state.logged[key] then return end
  state.logged[key] = true
  dbg(...)
end

local function firstWhere(list, test)
  for _, o in ipairs(list or {}) do
    if valid(o) and test(o) then return o end
  end
end

function Render.localPc()
  local all = FindAllOf("PlayerController") or {}
  local pc = firstWhere(all, function(p) return call(p, "IsLocalController") == true end)
  if not pc then
    local pawn = localPawn()
    local c = pawn and prop(pawn, "Controller")
    pc = valid(c) and c or nil
  end
  local name = pc and path(pc) or "none"
  noteOnce("pc" .. #all .. name, "wardrobe local pc", #all, "found, chosen", name)
  return pc
end

function Render.openInventory()
  local all = FindAllOf("BP_Inventory_C") or {}
  local inv = firstWhere(all, function(i) return call(i, "IsInViewport") == true end)
  local name = inv and path(inv) or "none"
  noteOnce("inv" .. #all .. name, "wardrobe inventory", #all, "found, in viewport", name)
  return inv
end

local function readXf(comp)
  local ok, t = pcall(function()
    local l, r, s = prop(comp, "RelativeLocation"), prop(comp, "RelativeRotation"), prop(comp, "RelativeScale3D")
    return { loc = { X = l.X, Y = l.Y, Z = l.Z }, rot = { Pitch = r.Pitch, Yaw = r.Yaw, Roll = r.Roll }, scale = { X = s.X, Y = s.Y, Z = s.Z } }
  end)
  if ok and type(t.loc.X) == "number" and type(t.rot.Yaw) == "number" and type(t.scale.X) == "number" then return t end
end

local function xfEqual(a, b)
  for _, g in ipairs({ "loc", "rot", "scale" }) do
    for k, v in pairs(a[g]) do
      if math.abs(v - b[g][k]) > 0.01 then return false end
    end
  end
  return true
end

local function setXf(comp, want, key)
  local cur = readXf(comp)
  if not (want and cur) or xfEqual(cur, want) then return end
  noteOnce("xf" .. key, "head fit", key, "from", cur.loc.X, cur.loc.Y, cur.loc.Z, cur.scale.X, "to", want.loc.X, want.loc.Y, want.loc.Z, want.scale.X)
  local ok, err = pcall(function()
    comp:K2_SetRelativeLocationAndRotation(want.loc, want.rot, false, {}, true)
    comp:SetRelativeScale3D(want.scale)
  end)
  if not ok then failOnce("xferr" .. key, "head fit failed", key, err) end
end

local function eqSig(id, tf)
  local r, l, s = tf.Rotation, tf.Translation, tf.Scale3D
  return table.concat({ id, r.X, r.Y, r.Z, r.W, l.X, l.Y, l.Z, s.X, s.Y, s.Z }, "|")
end

local function drifted(comp, tf)
  local c = readXf(comp)
  if not c then return false end
  local l, s = tf.Translation, tf.Scale3D
  return math.abs(c.loc.X - l.X) > 0.01 or math.abs(c.loc.Y - l.Y) > 0.01 or math.abs(c.loc.Z - l.Z) > 0.01
    or math.abs(c.scale.X - s.X) > 0.01 or math.abs(c.scale.Y - s.Y) > 0.01 or math.abs(c.scale.Z - s.Z) > 0.01
end

local function applyEquipped(comp, tf, key)
  local ok, err = pcall(function() comp:K2_SetRelativeTransform(tf, false, {}, true) end)
  local log = ok and noteOnce or failOnce
  log("eq" .. key, "head fit", key, ok and "ok" or ("failed " .. tostring(err)),
    "loc", tf.Translation.X, tf.Translation.Y, tf.Translation.Z, "quat", tf.Rotation.X, tf.Rotation.Y, tf.Rotation.Z, tf.Rotation.W, "scale", tf.Scale3D.X)
end

function Render.setMesh(comp, mesh, mat, eq, key)
  key = key or path(comp)
  local o = state.orig[key]
  if not o then
    for k, v in pairs(state.orig) do
      if not valid(v.comp) then state.orig[k] = nil end
    end
    o = { comp = comp, mesh = prop(comp, "StaticMesh"), mat = call(comp, "GetMaterial", 0), xf = readXf(comp) }
    state.orig[key] = o
    if o.xf then noteOnce("orig" .. key, "head orig", key, "loc", o.xf.loc.X, o.xf.loc.Y, o.xf.loc.Z, "scale", o.xf.scale.X) end
  end
  if not o.applied and o.xf and o.xf.loc.X == 0 and o.xf.loc.Y == 0 and o.xf.loc.Z == 0 then
    local cur = readXf(comp)
    if cur and not xfEqual(cur, o.xf) then
      o.xf = cur
      noteOnce("reorig" .. key, "head orig late", key, "loc", cur.loc.X, cur.loc.Y, cur.loc.Z, "scale", cur.scale.X)
    end
  end
  local want = mesh or o.mesh
  if not valid(want) then return false end
  local ok = sameObj(prop(comp, "StaticMesh"), want)
  if not ok then
    local sok, err = pcall(function() comp:SetStaticMesh(want) end)
    if not sok then failOnce("set" .. key, "apply failed", key, err) end
    ok = sok
  end
  if mesh and eq then
    local sig = eqSig(id(want), eq)
    local same = o.applied == sig
    if not same or drifted(comp, eq) then
      if same then noteOnce("drift" .. key .. sig, "head drift", key, sig) end
      o.applied = sig
      applyEquipped(comp, eq, key .. sig)
    end
  elseif o.applied then
    o.applied = nil
    setXf(comp, o.xf, key)
  end
  local wantMat
  if valid(mat) then
    wantMat = mat
  elseif o.matSet then
    wantMat = mesh and call(want, "GetMaterial", 0) or o.mat
  end
  if valid(wantMat) and not sameObj(call(comp, "GetMaterial", 0), wantMat) then
    local mok, err = pcall(function() comp:SetMaterial(0, wantMat) end)
    if not mok then failOnce("mat" .. key, "material failed", key, err) end
  end
  if wantMat ~= nil then o.matSet = mesh ~= nil end
  return ok
end

local function wornMesh(da)
  local ok, mesh, known = pcall(function()
    local pc = prop(da, "PickupClass")
    local cdo = valid(pc) and call(pc, "GetCDO")
    if not valid(cdo) then return nil, false end
    local comp = staticComp(cdo)
    local m = comp and prop(comp, "StaticMesh")
    return valid(m) and m or nil, true
  end)
  if ok then return mesh, known end
  return nil, false
end

local function num3(v, k1, k2, k3, k4)
  local t = { [k1] = v[k1], [k2] = v[k2], [k3] = v[k3] }
  if k4 then t[k4] = v[k4] end
  for _, x in pairs(t) do if type(x) ~= "number" then return end end
  return t
end

local function equipped(da)
  local ok, tf = pcall(function()
    local t = prop(da, "EquippedTransform")
    local r, l, s = num3(t.Rotation, "X", "Y", "Z", "W"), num3(t.Translation, "X", "Y", "Z"), num3(t.Scale3D, "X", "Y", "Z")
    if r and l and s and s.X ~= 0 and s.Y ~= 0 and s.Z ~= 0 then return { Rotation = r, Translation = l, Scale3D = s } end
  end)
  return ok and tf or nil
end

Render.equipped = equipped

local function lookParts(da)
  if not da then return end
  local k = id(da)
  local p = state.parts[k]
  if not p then
    local worn, known = wornMesh(da)
    p = { worn or prop(da, "StaticMeshToInspect"), prop(da, "AlternateMaterialToInspect"), equipped(da), path(da) }
    if known then state.parts[k] = p end
  end
  return p[1], p[2], p[3], p[4]
end

function Render.socketFor(name)
  local n = name:lower()
  return (n:find("scarf", 1, true) or n:find("shemagh", 1, true)) and "Scarf" or "Headwear"
end

local function seat(actor, da, key)
  local root = call(actor, "K2_GetRootComponent")
  if not valid(root) then return end
  key = key or path(actor)
  local cur = str(call(root, "GetAttachSocketName"))
  state.sockets[key] = state.sockets[key] or cur
  state.rel[key] = state.rel[key] or readXf(root)
  local o = state.rel[key]
  if o then noteOnce("seatxf" .. key, "seat orig", key, "loc", o.loc.X, o.loc.Y, o.loc.Z, "rot", o.rot.Pitch, o.rot.Yaw, o.rot.Roll, "scale", o.scale.X) end
  local want = da and Render.socketFor(select(4, lookParts(da))) or state.sockets[key]
  if cur == want then return end
  dbg("reattach", key, "from", cur, "to", want)
  local ok, err = pcall(function() root:K2_AttachToComponent(call(root, "GetAttachParent"), FName(want), 2, 2, 2, false) end)
  if not ok then failOnce("seat" .. key, "reattach failed", key, err) end
  if ok and not da then setXf(root, state.rel[key], key) end
end
Render.seat = seat

function Render.skinPath(part, male)
  if part == "Hands" then return "/Game/PlayerModel/BodyParts/SK_Chr_Hands.SK_Chr_Hands" end
  local g = male and "Male" or "Female"
  local n = "SK_Chr_" .. g .. "_" .. part
  return "/Game/PlayerModel/BodyParts/" .. g .. "/" .. n .. "." .. n
end

local function skin(part, male)
  local p = Render.skinPath(part, male)
  local s = state.skins[p]
  if valid(s) then return s end
  local ok, found = pcall(StaticFindObject, p)
  s = ok and valid(found) and found or nil
  state.skins[p] = s
  if not s then failOnce("skin" .. p, "skin mesh not found", p) end
  return s
end

local function hideClothing(pawn, def)
  local comp = prop(pawn, def.comp)
  if not valid(comp) then return false end
  local ok = true
  if meshOf(comp) then
    local err
    ok, err = pcall(function() comp:SetSkeletalMeshAsset(nil) end)
    if not ok then failOnce("hide" .. def.slot, "hide failed", def.slot, err) end
  end
  local male, color = prop(pawn, "IsPlayerMale?") ~= false, prop(pawn, "SkinColor")
  for _, part in ipairs(SKIN[def.slot]) do
    local bc, s = prop(pawn, part), skin(part, male)
    local cur = valid(bc) and s and meshOf(bc)
    if valid(bc) and s and not (cur and id(cur) == id(s)) then
      local sok, err = pcall(function() bc:SetSkeletalMeshAsset(s) end)
      if sok and valid(color) then pcall(function() bc:SetMaterial(0, color) end) end
      if not sok then failOnce("skinset" .. part, "skin failed", part, err) end
    end
  end
  return ok
end

local function headVisible(pawn, def, comp, on)
  local k = id(pawn) .. def.slot
  local h = state.hid[k]
  if on or (h and not sameObj(h, comp)) then
    state.hid[k] = nil
    if valid(h) and call(h, "IsVisible") == false then pcall(function() h:SetVisibility(true, false) end) end
    if on then return true end
  end
  state.hid[k] = comp
  if call(comp, "IsVisible") == false then return true end
  local ok, err = pcall(function() comp:SetVisibility(false, false) end)
  if not ok then failOnce("hide" .. k, "hide failed", def.slot, err) end
  return ok
end

local function missing(def, why)
  if not state.logged[def.tile] then state.logged[def.tile] = true say("head slot", def.tile, why) end
  return false
end

local function headComp(pawn, def)
  local k, classes = id(pawn) .. def.slot, state.classes[def.slot]
  local c = state.heads[k]
  if c and classes and classes[c.class] and valid(c.comp) and valid(c.actor) and sameObj(call(c.actor, "GetAttachParentActor"), pawn) then return c.comp, c.actor, nil, c end
  local list = Render.scan(pawn)
  local hit = Render.pick(list, "Jig.PlayerSlot." .. def.slot, def.socket, classes)
  local comp = hit and staticComp(hit.actor)
  c = comp and { comp = comp, actor = hit.actor, class = hit.class, key = path(comp), akey = path(hit.actor) } or nil
  state.heads[k] = c
  return comp, hit and hit.actor, list, c
end

local function paintActor(pawn, def, da)
  getCatalog()
  local comp, actor, list, h = headComp(pawn, def)
  if not comp then
    local seen = {}
    for _, e in ipairs(list) do seen[#seen + 1] = "[" .. (e.raw or e.class) .. "]@" .. tostring(e.socket) end
    return missing(def, "actor not found: socket " .. def.socket .. ", attached " .. table.concat(seen, ", "))
  end
  state.logged[def.tile] = nil
  headVisible(pawn, def, comp, true)
  if def.slot == "Accessory" then seat(actor, da, h.akey) end
  local mesh, mat, eq = lookParts(da)
  return Render.setMesh(comp, mesh, mat, eq, h.key)
end

function Render.isHead(slot) return SLOTS[slot] ~= nil and SLOTS[slot].tile ~= nil end

function Render.scan(pawn)
  local k = state.scans and path(pawn)
  if k and state.scans[k] then return state.scans[k] end
  local list = repActors(pawn)
  for _, e in ipairs(attached(pawn)) do list[#list + 1] = e end
  if k then state.scans[k] = list end
  return list
end

function Render.batch(f)
  state.scans = {}
  local ok, err = pcall(f)
  state.scans = nil
  if not ok then error(err, 0) end
end

local function paintRemote(pawn, def, lookId)
  getCatalog()
  local k = id(pawn) .. def.tile
  local comp, actor, _, h = headComp(pawn, def)
  if not comp then
    if not state.logged[k] then state.logged[k] = true say("remote head slot", def.slot, "actor not found") end
    return false
  end
  state.logged[k] = nil
  if lookId == Catalog.HIDE then return headVisible(pawn, def, comp, false) end
  headVisible(pawn, def, comp, true)
  local da = lookId and getDA(lookId)
  if lookId and not da then return false end
  if def.slot == "Accessory" then seat(actor, da, h.akey) end
  local mesh, mat, eq = lookParts(da)
  return Render.setMesh(comp, mesh, mat, eq, h.key)
end

local function paint(pawn, def, da, lazy)
  if def.tile then return paintActor(pawn, def, da) end
  local comp, cs = prop(pawn, def.comp), prop(da, "ClothingSettings")
  local male = prop(pawn, "IsPlayerMale?") ~= false
  local mesh = pickMesh(cs, def.gendered and not male)
  if not (valid(comp) and mesh) then return false end
  local cur = meshOf(comp)
  if lazy and cur and id(cur) == id(mesh) then return true end
  if lazy and cur then
    state.repaints = state.repaints or {}
    local k = path(pawn) .. def.part
    local n = (state.repaints[k] or 0) + 1
    state.repaints[k] = n
    if n <= 10 then dbg("lazy repaint", def.part, n, "from", path(cur), "to", path(mesh)) end
  end
  applying = true
  local ok, err = pcall(function()
    pawn:MC_AttachClothing(comp, mesh, prop(cs, F_PARTS), not def.gendered or male, FName(def.part), false)
  end)
  applying = false
  if not ok then say("apply failed", def.part, err) end
  return ok
end

function Render.hasModel(isActor, actorMesh, clothingMesh, name)
  if not isActor then return clothingMesh == true end
  local n = name:lower()
  return actorMesh == true and not n:find("nvg", 1, true)
end

function Render.apply(pawn, slot, lookId, opts)
  local def = SLOTS[slot]
  if not def or not lookId or not valid(pawn) then return false end
  if not Catalog.has(getCatalog(), slot, lookId) then return false end
  if lookId == Catalog.HIDE then return Render.hide(pawn, slot) end
  local da = getDA(lookId)
  return da ~= nil and ((opts and opts.paint) or paint)(pawn, def, da, opts and opts.lazy)
end

function Render.hide(pawn, slot)
  local def = SLOTS[slot]
  if not def or not valid(pawn) then return false end
  if not def.tile then return hideClothing(pawn, def) end
  getCatalog()
  local comp = headComp(pawn, def)
  return comp ~= nil and headVisible(pawn, def, comp, false)
end

function Render.wornId(slot)
  local def, pawn = SLOTS[slot], localPawn()
  if not (def and pawn) or prop(pawn, def.flag) ~= true then return nil end
  if not def.tile then
    local da = realDA(pawn, slot)
    return da and path(da)
  end
  getCatalog()
  for _, e in ipairs(repActors(pawn)) do
    if e.slot == "Jig.PlayerSlot." .. slot then return state.byClass[e.class] end
  end
end

function Render.buildCatalog()
  local items, das, found, classes, byClass = {}, {}, {}, {}, {}
  for _, da in ipairs(FindAllOf("JigsawItem_DataAsset_C") or {}) do
    local p = valid(da) and path(da)
    local slot = p and Render.slotOfPath(p)
    if slot then
      das[p] = da
      found[slot] = (found[slot] or 0) + 1
      local pcls
      local ok, has = pcall(function()
        if SLOTS[slot].tile then
          local pc = prop(da, "PickupClass")
          pcls = valid(pc) and path(pc) or nil
          return Render.hasModel(true, valid(prop(da, "StaticMeshToInspect")), false, p .. " " .. (pcls or ""))
        end
        return Render.hasModel(false, false, pickMesh(prop(da, "ClothingSettings")) ~= nil, p)
      end)
      if pcls then
        classes[slot] = classes[slot] or {}
        classes[slot][pcls] = true
        byClass[pcls] = byClass[pcls] or p
      end
      items[#items + 1] = { id = p, slot = slot, hasModel = ok and has == true }
    end
  end
  state.das, state.classes, state.byClass = das, classes, byClass
  state.catalog = Catalog.build(items)
  for _, slot in ipairs(ORDER) do
    dbg("catalog", slot, "found", found[slot] or 0, "usable", #Catalog.looksFor(state.catalog, slot))
  end
  return state.catalog
end

Render.catalog = getCatalog

function Render.displayName(id)
  state.names = state.names or {}
  if state.names[id] ~= nil then return state.names[id] or nil end
  local da = getDA(id)
  if not valid(da) then return nil end
  local ok, txt = pcall(function() return prop(da, "Name"):ToString() end)
  local name = ok and type(txt) == "string" and txt:match("%S") and txt or false
  state.names[id] = name
  return name or nil
end

function Render.looks(slot) return Catalog.looksFor(getCatalog(), slot) end

function Render.applyRemote(pawn, slot, lookId)
  local def = SLOTS[slot]
  if not def or not valid(pawn) or call(pawn, "IsLocallyControlled") == true then return false end
  if prop(pawn, def.flag) ~= true then
    if def.tile then headVisible(pawn, def, nil, true) end
    return false
  end
  if def.tile then return paintRemote(pawn, def, lookId) end
  if lookId then return Render.apply(pawn, slot, lookId, { lazy = true }) end
  local da = realDA(pawn, slot)
  return da ~= nil and paint(pawn, def, da, true)
end

function Render.refresh(pawn, slot, lazy)
  local def = SLOTS[slot]
  if not def or not valid(pawn) or not state.loaded then return end
  local flag = prop(pawn, def.flag)
  if def.tile then noteOnce("flag" .. slot .. tostring(flag), "flag", def.flag, tostring(flag)) end
  if flag ~= true then
    state.worn[slot] = nil
    if def.tile then
      state.logged[def.tile] = nil
      headVisible(pawn, def, nil, true)
    end
    return
  end
  local look = Catalog.resolve(getCatalog(), state.store, Render.CHAR_ID, slot, true)
  if look and (Render.apply(pawn, slot, look, { lazy = lazy }) or def.tile) then
    state.worn[slot] = true
  elseif state.worn[slot] then
    local ok
    if def.tile then
      ok = paintActor(pawn, def, nil)
    else
      local da = realDA(pawn, slot)
      ok = da and paint(pawn, def, da)
    end
    if ok then state.worn[slot] = nil end
  end
end

local function pawnReady(pawn)
  return valid(pawn) and call(pawn, "IsActorBeingDestroyed") ~= true and valid(call(pawn, "K2_GetRootComponent")) and valid(prop(pawn, "Mesh"))
end

local installHooks

local function tick()
  if not state.settle then return end
  if state.settle > 0 then state.settle = state.settle - 1 return end
  installHooks()
  local pawn = localPawn()
  if not pawnReady(pawn) then state.stable = 0 return end
  if not state.loaded then
    state.stable = state.stable + 1
    if state.stable < 2 then return end
    state.loaded = true
    for _, slot in ipairs(ORDER) do Render.refresh(pawn, slot) end
    return
  end
  for slot in pairs(state.worn) do Render.refresh(pawn, slot, true) end
end

function Render.restarted()
  state.settle, state.stable, state.loaded, state.worn, state.catalog, state.repaints, state.heads, state.parts, state.pawn = 3, 0, false, {}, {}, {}, {}, {}, nil
  pending, flushing = {}, false
end

function Render.setLocal(slot, lookId)
  local pawn = localPawn()
  if not pawn then say("setLocal: no local character") return false end
  Render.commit(state.store, state.save, Render.CHAR_ID, slot, lookId)
  Render.refresh(pawn, slot)
  return true
end

local function hookTarget(fn, ctx, ...)
  local part = call(select(5, ...), "get")
  return call(ctx, "get"), Render.hookSlot(fn, type(part) == "string" and part or call(part, "ToString"))
end

local function reapply(pawn, slot, lazy)
  if not valid(pawn) then return end
  if call(pawn, "IsLocallyControlled") == true then
    Render.refresh(pawn, slot, lazy)
  elseif Render.onRemote then
    Render.onRemote(pawn, slot)
  end
end

local function flushPending()
  flushing = false
  local due = {}
  for k, e in pairs(pending) do
    if e.ready then due[k] = e else e.ready = true end
  end
  for k, e in pairs(due) do
    pending[k] = nil
    pcall(reapply, e.pawn, e.slot)
  end
  if next(pending) and not flushing then
    flushing = true
    ExecuteInGameThreadWithDelay(REAPPLY_DELAY_MS, flushPending)
  end
end

local function onHook(fn)
  return function(ctx, ...)
    if applying or not state.loaded then return end
    local args = table.pack(...)
    pcall(function()
      local pawn, slot = hookTarget(fn, ctx, table.unpack(args, 1, args.n))
      if not slot then return end
      state.heads[id(pawn) .. slot] = nil
      if not SLOTS[slot].tile then pcall(reapply, pawn, slot, true) end
      local k = path(pawn) .. slot
      if pending[k] then return end
      pending[k] = { pawn = pawn, slot = slot, ready = not flushing }
      if not flushing then
        flushing = true
        ExecuteInGameThreadWithDelay(REAPPLY_DELAY_MS, flushPending)
      end
    end)
  end
end

function installHooks()
  local fns = { "MC_AttachClothing" }
  for _, slot in ipairs(ORDER) do fns[#fns + 1] = SLOTS[slot].onrep end
  for _, fn in ipairs(fns) do
    if not hooked[fn] then hooked[fn] = pcall(RegisterHook, PLAYER .. fn, onHook(fn)) end
  end
end

local function safetyTick() pcall(Render.batch, tick) end

function Render.init(store, catalog, save)
  Render.restarted()
  state.store, state.catalog, state.save = store, catalog, save
  installHooks()
  pcall(RegisterHook, "/Script/Engine.PlayerController:ClientRestart", Render.restarted)
  if not looping then
    looping = pcall(LoopInGameThreadWithDelay, SAFETY_INTERVAL_MS, safetyTick)
  end
end

return Render