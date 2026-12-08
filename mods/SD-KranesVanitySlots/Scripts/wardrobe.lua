local Catalog = require("catalog")
local Render = require("render")
local Sync = require("sync")
local Ui = require("ui")

local Wardrobe = {}
local prop, call, valid = Render.util.prop, Render.util.call, Render.util.valid
local muted = false
local function say(...)
  local t = table.pack(...)
  for i = 1, t.n do t[i] = tostring(t[i]) end
  local s = table.concat(t, " "):lower()
  if s:find("fail", 1, true) or s:find("error", 1, true) or s:find("unknown", 1, true) then Render.log(...)
  elseif not muted then Render.debug(...) end
end

local SELF_HIT_TEST_INVISIBLE, VISIBLE, HIDDEN = 4, 0, 2
local SCALE_TO_FIT, DOWN_ONLY, JUSTIFY_CENTER, JUSTIFY_RIGHT, CLIP = 2, 1, 1, 2, 1
local ALIGN_FILL, ALIGN_BOTTOM = 0, 3
local ROUNDED_BOX, FIXED_RADIUS = 4, 0
local VEIL = { R = 0, G = 0, B = 0, A = 0.55 }
local BRIGHT = { R = 1.6, G = 1.6, B = 1.6, A = 1 }
local F = { LIGHT_RIG = true, DISPLAY_NAMES = true, ROUND_PICTURE = true, AUTO_ZOOM = true }
local POLL_MS, LIVE_TICKS, FORCE_TICKS, WORN_TICKS = 16, 2, 4, 60
local RTF_RGBA8, LATE_TICKS, ORTHOGRAPHIC = 2, 5, 1
local CAPTURE_DIST, CAPTURE_DZ, PRM_SHOW_ONLY = 220, 20, 2
local FRAME_FOV, PART_FILL, WHOLE_FILL, PAWN_HALF = 35, 0.50, 0.90, 90
local MOBILITY_MOVABLE, LIGHT_INTENSITY, LIGHT_RADIUS, LIGHT_RISE = 2, 12000, 900, 90
local START_ANGLE = { Backpack = 180 }
local PARTS = { Headwear = { 0.92, 0.20 }, Facewear = { 0.92, 0.20 }, Eyewear = { 0.92, 0.20 }, Accessory = { 0.92, 0.20 }, Backpack = { 0.64, 0.38 }, Torso = { 0.68, 0.40 },
  BodyArmor = { 0.68, 0.40 }, Gloves = { 0.50, 0.35 }, Legs = { 0.28, 0.55 }, Feet = { 0.05, 0.16 } }
local PANEL_W, PANEL_H, LIST_W, RAIL_W, SIDE_W, GAP = 1560, 900, 952, 88, 520, 24
local RT_W, RT_H = 520, 618
local LOOK_EMS, VALUE_EMS, WORN_EMS, LOOK_H = 14.9, 23.5, 3.4, 54
local COLLAPSED, ALIGN_CENTER = 1, 2
local SLOT_LABEL = { Torso = "Torso", Legs = "Legs", Feet = "Feet", Gloves = "Gloves", BodyArmor = "Body armor", Headwear = "Headwear",
  Facewear = "Facewear", Eyewear = "Eyewear", Accessory = "Accessory", Backpack = "Backpack" }
local SLOT_TEXTURES = { Torso = "TorsoSlot", Legs = "LegsSlot", Feet = "FeetSlot", Gloves = "GlovesSlot", BodyArmor = "ArmorSlot",
  Headwear = "HeadwearSlot", Facewear = "FacewearSlot", Eyewear = "EyewearSlot", Accessory = "AccessorySlot", Backpack = "BackpackSlot" }

Wardrobe.ZOOM = 0.75
Wardrobe.FLAGS = F
Wardrobe.CHARACTER_ONLY = true

local function pictureBrush(rt)
  local r = 10
  return { ResourceObject = rt, ImageSize = { X = RT_W, Y = RT_H }, TintColor = { SpecifiedColor = Ui.C.white }, DrawAs = ROUNDED_BOX,
    OutlineSettings = { CornerRadii = { X = r, Y = r, Z = r, W = r }, RoundingType = FIXED_RADIUS } }
end

Wardrobe.ticks = 0
local store, ui = nil, nil
local want = {}

local function tail(id) return id:match("([^/.]+)$") end

function Wardrobe.pretty(id)
  return (tail(id):gsub("^DA_", ""):gsub("_", " "):gsub("(%u)(%u%l)", "%1 %2"):gsub("(%l)(%u)", "%1 %2"):gsub("(%a)(%d)", "%1 %2"))
end


local function words(s)
  local t = {}
  for w in s:gmatch("%S+") do t[#t + 1] = w end
  return t
end

local function rawTag(pretty, name)
  local a, b = pretty:find(name, 1, true)
  if a then return pretty:sub(1, a - 1) .. " " .. pretty:sub(b + 1) end
  local drop, keep = {}, {}
  for _, w in ipairs(words(name)) do drop[w] = true end
  for _, w in ipairs(words(pretty)) do if not drop[w] then keep[#keep + 1] = w end end
  return table.concat(keep, " ")
end

local function tagGroup(ids, name, out)
  local tags = {}
  for i, id in ipairs(ids) do tags[i] = words(rawTag(Wardrobe.pretty(id), name)) end
  local n = 0
  while true do
    local w = tags[1][n + 1]
    local same = w ~= nil
    for _, t in ipairs(tags) do if #t <= n + 1 or t[n + 1] ~= w then same = false end end
    if not same then break end
    n = n + 1
  end
  for i, id in ipairs(ids) do
    local t = table.concat(tags[i], " ", n + 1)
    out[id] = t ~= "" and t or "1"
  end
end

function Wardrobe.rows(cat, slot, current, namer)
  local rows = { { kind = "worn", name = "Show worn item", selected = current == nil },
    { kind = "hide", id = Catalog.HIDE, name = "Hide item", selected = current == Catalog.HIDE } }
  local names, groups, tags, looks = {}, {}, {}, {}
  for _, id in ipairs(Catalog.looksFor(cat, slot)) do
    local n = namer and namer(id) or Wardrobe.pretty(id)
    names[id] = n
    groups[n] = groups[n] or {}
    table.insert(groups[n], id)
    looks[#looks + 1] = id
  end
  for n, g in pairs(groups) do if #g > 1 then tagGroup(g, n, tags) end end
  table.sort(looks, function(a, b)
    if names[a] ~= names[b] then return names[a] < names[b] end
    return (tags[a] or "") < (tags[b] or "")
  end)
  for _, id in ipairs(looks) do rows[#rows + 1] = { id = id, name = names[id], tag = tags[id], selected = id == current } end
  return rows
end

function Wardrobe.plain(name, tag) return tag and (name .. " · " .. tag) or name end

local function em(s) return { text = s, em = true } end
local function txt(s) return { text = s } end

Wardrobe.ORDER = { "Facewear", "Headwear", "Eyewear", "Accessory", "Torso", "Gloves", "Legs", "Feet", "BodyArmor", "Backpack" }
Wardrobe.LEGEND = { "set", "wait", "hid", "none" }
Wardrobe.BADGE = { set = "Look on", wait = "Not worn", hid = "Hidden", none = "No look" }
Wardrobe.LOOK_EMS, Wardrobe.VALUE_EMS = LOOK_EMS, VALUE_EMS

function Wardrobe.ledger(look, lookName, wornName)
  local worn = txt(wornName or "Nothing")
  if look == Catalog.HIDE then return { kind = "hid", look = em("Hidden"), worn = worn } end
  if look then return { kind = wornName and "set" or "wait", look = em(lookName), worn = worn } end
  return { kind = "none", look = txt("None"), worn = worn }
end

function Wardrobe.resetText(n)
  return n .. (n == 1 and " slot goes" or " slots go") .. " back to showing what you wear. Hidden items show again."
end

function Wardrobe.wornLine(look, wornName)
  if not wornName then return { warn = true, parts = { txt("Nothing worn in this slot. A look shows once you wear an item here.") } } end
  return { warn = false, parts = { txt("You wear "), em(wornName),
    txt(look == Catalog.HIDE and ". It is hidden: the slot looks empty." or ". Pick a look to show instead, or hide it.") } }
end

function Wardrobe.angle(v) return string.format("%d°", math.floor((v - 0.5) * 360 + 0.5)) end

function Wardrobe.count(n) return n .. (n == 1 and " look" or " looks") end

local function glyph(c)
  if c:find("^[MW]") then return 0.88 end
  if c:find("^[mw]") then return 0.8 end
  if c:find("^[il'.,:;|!]") or c == "·" then return 0.26 end
  if c:find("^[frtI ]") then return 0.34 end
  if c:find("^%u") then return 0.66 end
  return 0.55
end

function Wardrobe.ems(s)
  local w = 0
  for _, c in utf8.codes(s) do w = w + glyph(utf8.char(c)) end
  return w
end

local DOTS = "…"

function Wardrobe.cut(s, em)
  if Wardrobe.ems(s) <= em then return s end
  local w, out = glyph(DOTS), {}
  for _, c in utf8.codes(s) do
    local ch = utf8.char(c)
    w = w + glyph(ch)
    if w > em then break end
    out[#out + 1] = ch
  end
  return (table.concat(out):gsub("%s+$", "")) .. DOTS
end

function Wardrobe.lookText(name, tag, em)
  if not tag then return Wardrobe.cut(name, em), nil end
  tag = Wardrobe.cut(tag, em * 0.4)
  return Wardrobe.cut(name, em - Wardrobe.ems(" · " .. tag)), tag
end

function Wardrobe.frame(slot, origin, extent, fov, fill, whole)
  local h = 2 * extent.Z
  local p = not whole and PARTS[slot] or { 0.5, 1.05 }
  return { dist = (p[2] * h * 0.5 / fill) / math.tan(math.rad(fov / 2)), z = origin.Z - extent.Z + p[1] * h }
end

local logged, crumbs = {}, {}
local function crumb(key)
  if crumbs[key] then return end
  crumbs[key] = true
  say("wardrobe step", key)
end
local function once(key, ok, err)
  if logged[key] then return end
  logged[key] = true
  say("wardrobe ui", key, ok and "ok" or ("FAIL " .. tostring(err):match("[^\n]*")))
end
local function try(key, f)
  crumb(key)
  local ok, err = pcall(f)
  once(key, ok, err)
  return ok
end

local function passthrough(w)
  try("passthrough", function() w:SetVisibility(SELF_HIT_TEST_INVISIBLE) end)
  return w
end

local function nameOf(id)
  if F.DISPLAY_NAMES then
    crumb("display name")
    local n = Render.displayName(id)
    if n then return n end
  end
  return Wardrobe.pretty(id)
end

function Wardrobe.camera(loc, fwd, dist, dz, angle)
  local len = math.sqrt(fwd.X * fwd.X + fwd.Y * fwd.Y)
  local fx, fy = 1, 0
  if len > 1e-6 then fx, fy = fwd.X / len, fwd.Y / len end
  local a = math.rad(angle or 0)
  fx, fy = fx * math.cos(a) - fy * math.sin(a), fx * math.sin(a) + fy * math.cos(a)
  return { X = loc.X + fx * dist, Y = loc.Y + fy * dist, Z = loc.Z + dz },
    { Pitch = 0, Yaw = math.deg(math.atan(-fy, -fx)), Roll = 0 }
end

local function same(a, b) return tostring((call(a, "GetFullName"))) == tostring((call(b, "GetFullName"))) end

local function xyz(v)
  local ok, t = pcall(function() return { X = v.X, Y = v.Y, Z = v.Z } end)
  if ok and type(t.X) == "number" and type(t.Y) == "number" and type(t.Z) == "number" then return t end
end

function Wardrobe.rig(c, cap, at)
  if c.lightFailed then return end
  local pos = { X = at.X, Y = at.Y, Z = at.Z + LIGHT_RISE }
  if valid(c.light) then
    try("light move", function() c.light:K2_SetActorLocation(pos, false, {}, true) end)
    return
  end
  crumb("light spawn")
  local ok, light = pcall(function()
    local cls = StaticFindObject("/Script/Engine.PointLight")
    if not valid(cls) then error("no PointLight class", 0) end
    return cap:GetWorld():SpawnActor(cls, pos, { Pitch = 0, Yaw = 0, Roll = 0 })
  end)
  if not (ok and valid(light)) then c.lightFailed = true once("light spawn", false, light) return end
  once("light spawn", true)
  c.light = light
  try("light setup", function()
    local lc = light.PointLightComponent
    lc:SetMobility(MOBILITY_MOVABLE)
    lc:SetIntensity(LIGHT_INTENSITY)
    lc:SetAttenuationRadius(LIGHT_RADIUS)
  end)
end

local function stage(c, cap, restores)
  local function setProp(name, v)
    local old = prop(cap, name)
    if type(old) ~= "number" then return false end
    local ok = try("set " .. name, function() cap[name] = v end)
    if ok then restores[#restores + 1] = function() cap[name] = old end end
    return ok
  end
  local pawn = c.pawn
  local ploc, fwd = xyz(call(pawn, "K2_GetActorLocation")), call(pawn, "GetActorForwardVector")
  local oloc, orot = xyz(prop(cap, "RelativeLocation")), prop(cap, "RelativeRotation")
  if ploc and oloc and orot and fwd then
    local rot = { Pitch = orot.Pitch, Yaw = orot.Yaw, Roll = orot.Roll }
    local dist, dz = CAPTURE_DIST, CAPTURE_DZ
    if c.fov and F.AUTO_ZOOM then
      local whole = c.whole or not c.slot
      local fr = Wardrobe.frame(c.slot, { Z = ploc.Z }, { Z = PAWN_HALF }, c.fov, whole and WHOLE_FILL or PART_FILL, whole)
      dist, dz = fr.dist, fr.z - ploc.Z
      say("wardrobe frame", c.slot, "dist", tostring(dist), "dz", tostring(dz))
    end
    local cl, cr = Wardrobe.camera(ploc, fwd, dist, dz, c.angle)
    if F.LIGHT_RIG then Wardrobe.rig(c, cap, cl) end
    if try("place capture", function() cap:K2_SetWorldLocationAndRotation(cl, cr, false, {}, true) end) then
      restores[#restores + 1] = function() cap:K2_SetRelativeLocationAndRotation(oloc, rot, false, {}, true) end
    end
  else
    once("place capture", false, "no pawn or capture transform")
  end
  once("capture source", true)
  say("wardrobe capture source", tostring(prop(cap, "CaptureSource")))
  local shown = prop(cap, "ShowOnlyComponents")
  local n = shown and select(2, pcall(function() return shown:GetArrayNum() end))
  if n == 0 and setProp("PrimitiveRenderMode", PRM_SHOW_ONLY) then
    restores[#restores + 1] = function() cap:ClearShowOnlyComponents() end
    try("show only pawn", function() cap:ShowOnlyActorComponents(pawn, true) end)
    for _, e in ipairs(Render.scan(pawn)) do
      if valid(e.actor) then try("show only item", function() cap:ShowOnlyActorComponents(e.actor, true) end) end
    end
  else
    once("show only list", false, "list not empty or unreadable " .. tostring(n))
  end
end


local function unstage(c)
  local st = c.staged
  c.staged = nil
  if not st or not valid(st.cap) then return true end
  local cap, ok = st.cap, true
  crumb("capture restore")
  local rok, rerr = pcall(function()
    cap.TextureTarget = st.orig
    if type(st.zorig) == "number" then cap[st.zf] = st.zorig end
  end)
  if not rok then say("wardrobe capture restore failed", rerr) ok = false end
  for i = #st.restores, 1, -1 do
    local pok, perr = pcall(st.restores[i])
    if not pok then say("wardrobe capture restore step failed", perr) ok = false end
  end
  local now = prop(cap, "TextureTarget")
  say("wardrobe capture restored", tostring(same(now, st.orig)), "valid", tostring(valid(now)), tostring((call(now, "GetFullName"))))
  return ok
end

function Wardrobe.shot(c)
  if not valid(c.pawn) then say("wardrobe capture failed: no pawn") return false end
  local krl = StaticFindObject("/Script/Engine.Default__KismetRenderingLibrary")
  local cap = prop(c.pawn, "ThumbnailCapture")
  if not valid(cap) then c.staged = nil end
  if not (valid(krl) and valid(cap)) then say("wardrobe capture failed: no KismetRenderingLibrary or ThumbnailCapture") return false end
  if not c.rt then
    local rt = call(krl, "CreateRenderTarget2D", c.pc, RT_W, RT_H, RTF_RGBA8, { R = 0, G = 0, B = 0, A = 0 }, false, false)
    if not valid(rt) then say("wardrobe capture failed: CreateRenderTarget2D invalid") return false end
    c.rt, c.krl = rt, krl
    local bok, berr = pcall(function()
      crumb("picture brush")
      if F.ROUND_PICTURE then c.img:SetBrush(pictureBrush(rt)) else c.img:SetBrushResourceObject(rt) end
    end)
    if not bok then say("wardrobe brush failed", berr) end
  end
  local st = c.staged
  local lightLost = F.LIGHT_RIG and Wardrobe.CHARACTER_ONLY and not c.lightFailed and not valid(c.light)
  if st and (c.dirty or lightLost or not same(st.cap, cap) or not same(prop(cap, "TextureTarget"), c.rt)) then
    unstage(c)
    st = nil
  end
  if not st then
    c.dirty = nil
    local proj = prop(cap, "ProjectionType")
    local zf = proj == ORTHOGRAPHIC and "OrthoWidth" or "FOVAngle"
    local zorig = prop(cap, zf)
    if not c.framed then
      c.framed = true
      say("wardrobe capture projection", tostring(proj), zf, tostring(zorig), "zoom", Wardrobe.ZOOM, "characterOnly", tostring(Wardrobe.CHARACTER_ONLY))
    end
    st = { cap = cap, orig = prop(cap, "TextureTarget"), zf = zf, zorig = zorig, restores = {} }
    c.staged = st
    local zoomTo = type(zorig) == "number" and zorig * Wardrobe.ZOOM
    c.fov = nil
    if F.AUTO_ZOOM and zf == "FOVAngle" then zoomTo, c.fov = FRAME_FOV, FRAME_FOV end
    if Wardrobe.CHARACTER_ONLY then
      crumb("capture stage")
      local sok, serr = pcall(stage, c, cap, st.restores)
      if not sok then say("wardrobe stage failed", serr) unstage(c) return false end
    end
    local tok, terr = pcall(function()
      cap.TextureTarget = c.rt
      if zoomTo then cap[zf] = zoomTo end
    end)
    if not tok then say("wardrobe capture stage failed", terr) unstage(c) return false end
  end
  crumb("capture scene")
  local ok, err = pcall(function() cap:CaptureScene() end)
  say("wardrobe capture", ok and "ok" or ("failed " .. tostring(err)), prop(c.rt, "SizeX"), prop(c.rt, "SizeY"))
  if not ok then unstage(c) end
  return ok
end

function Wardrobe.thirdPerson(c)
  if valid(c.pc) and pcall(function() c.pc:SetIgnoreLookInput(true) end) then c.lookIgnored = true end
  if prop(c.pawn, "PlayerInFirstPerson?") ~= true then return end
  c.openedFirst = true
  local ok, err = pcall(function() c.pawn:ChangePlayerPerspective(false, true) end)
  if ok then c.nextForce = Wardrobe.ticks + FORCE_TICKS say("wardrobe view first->third") else say("wardrobe view failed", err) end
end

function Wardrobe.reforce(c)
  if prop(c.pawn, "PlayerInFirstPerson?") ~= true then c.drifted = nil return end
  if Wardrobe.ticks < (c.nextForce or 0) then return end
  c.nextForce = Wardrobe.ticks + FORCE_TICKS
  local ok, err = pcall(function() c.pawn:ChangePlayerPerspective(false, true) end)
  if c.drifted then return end
  c.drifted = true
  say(ok and "wardrobe view reforced" or ("wardrobe view reforce failed " .. tostring(err)))
end

function Wardrobe.release(c)
  if c.lookIgnored then
    c.lookIgnored = nil
    pcall(function() c.pc:SetIgnoreLookInput(false) end)
  end
  if c.openedFirst then
    c.openedFirst = nil
    local ok, err = pcall(function() c.pawn:ChangePlayerPerspective(true, true) end)
    say(ok and "wardrobe view restore third->first" or ("wardrobe view restore failed " .. tostring(err)))
  end
  unstage(c)
  if valid(c.light) then pcall(function() c.light:K2_DestroyActor() end) end
  c.light = nil
  local rt = c.rt
  c.rt = nil
  if not rt then return end
  local ok, err = pcall(function() c.krl:ReleaseRenderTarget2D(rt) end)
  say("wardrobe capture released", ok and "ok" or tostring(err))
end

function Wardrobe.shotLater(c)
  c.dirty = true
  c.dueTick = Wardrobe.ticks + LATE_TICKS
end

function Wardrobe.captureDue(c)
  if not (c.dueTick and Wardrobe.ticks >= c.dueTick) then return end
  c.dueTick = nil
  c.shots = (c.shots or 0) + 1
  muted = c.shots > 2
  local ok, err = pcall(Wardrobe.shot, c)
  muted = false
  if not ok then say("wardrobe capture error", err) end
end

function Wardrobe.adopt(u) ui = u end

function Wardrobe.choose(slot, look)
  if not Render.setLocal(slot, look) then say("wardrobe: setLocal failed", slot) return false end
  local ok, err = pcall(Sync.broadcast, slot, look)
  if not ok then say("wardrobe: broadcast failed", err) end
  return true
end

local C = Ui.C
local new = Ui.new

local function centered(tb)
  pcall(function() tb:SetJustification(JUSTIFY_CENTER) end)
  local hb = new("HorizontalBox")
  Ui.hadd(hb, tb, true)
  return hb
end

local function paintBtn(rec, hov)
  rec.hov = hov
  Ui.paint(rec.bg, hov and rec.hover or rec.base, rec.radius, rec.outline)
end

local function restyle(rec, base, hover, outline)
  rec.base, rec.hover, rec.outline = base, hover or base, outline
  paintBtn(rec, rec.hov)
end

local function button(list, content, radius, fn, base, hover, outline)
  local bg, b = Ui.clickable(content, radius)
  local rec = { b = b, bg = bg, radius = radius, fn = fn, hov = false }
  restyle(rec, base or C.btn, hover or C.btn_hover, outline)
  list[#list + 1] = rec
  return rec
end

local function bigButton(label, fn, list, base, hover)
  local tb = Ui.text(label, 19, C.bone, true)
  local rec = button(list or ui.btns, centered(tb), 6, fn, base, hover)
  rec.label = tb
  return Ui.sized(rec.bg, nil, 56), rec
end

local function current(slot)
  local look = store:get(Render.CHAR_ID, slot)
  if look and Catalog.has(Render.catalog(), slot, look) then return look end
  return nil
end

local function labels(slot)
  local t = ui.labels[slot]
  if t then return t end
  t = {}
  for _, r in ipairs(Wardrobe.rows(Render.catalog(), slot, nil, nameOf)) do
    if r.id then t[r.id] = Wardrobe.plain(r.name, r.tag) end
  end
  ui.labels[slot] = t
  return t
end

local function label(slot, id) return id and (labels(slot)[id] or nameOf(id)) end

local function info(slot)
  local look = current(slot)
  local worn = Render.wornId(slot)
  return look, look ~= Catalog.HIDE and label(slot, look) or nil, worn and label(slot, worn) or nil
end

local function key(parts)
  local t = {}
  for i, p in ipairs(parts) do t[i] = (p.em and "*" or "") .. p.text end
  return table.concat(t, "|")
end

local function wordWrap(box, parts, color)
  box:ClearChildren()
  local gap = false
  for _, p in ipairs(parts) do
    for sp, w in p.text:gmatch("(%s*)(%S*)") do
      gap = gap or sp ~= ""
      if w ~= "" then
        local s = box:AddChildToWrapBox(Ui.text(w, 15, p.em and C.bone or color, p.em))
        if gap then pcall(function() s:SetPadding(Ui.margin(4, 0, 0, 0)) end) end
        gap = false
      end
    end
  end
end

local DOT = { set = C.ok, wait = C.warn, hid = C.dim }
local PILL = { set = { C.pill_ok, C.ok }, wait = { C.pill_warn, C.warn }, hid = { C.pill_hid, C.bone }, none = { C.clear, C.dim, C.ring2 } }

local function show(w, on, block)
  pcall(function() w:SetVisibility(on and (block and VISIBLE or SELF_HIT_TEST_INVISIBLE) or COLLAPSED) end)
end

local function paintDot(d, kind) Ui.paint(d, DOT[kind] or C.clear, nil, not DOT[kind] and C.ring or nil) end

local function railRow(slot)
  local row = ui.rail[slot]
  local look, lookName, wornName = info(slot)
  local l = Wardrobe.ledger(look, lookName, wornName)
  local k = l.kind .. "|" .. l.look.text .. "|" .. l.worn.text
  if row.key ~= k then
    row.key = k
    Ui.set_text(row.lookV, Wardrobe.cut(l.look.text, VALUE_EMS))
    Ui.set_color(row.lookV, l.look.em and C.bone or C.dim)
    Ui.set_text(row.wornV, Wardrobe.cut(l.worn.text, VALUE_EMS))
    local p = PILL[l.kind]
    Ui.paint(row.badge, p[1], nil, p[3])
    Ui.set_text(row.badgeText, Wardrobe.BADGE[l.kind])
    Ui.set_color(row.badgeText, p[2])
    paintDot(row.dot, l.kind)
    if row.icon then pcall(function() row.icon:SetOpacity(wornName and 1 or 0.35) end) end
  end
  if slot ~= ui.slot then return end
  local wl = Wardrobe.wornLine(look, wornName)
  local wk = key(wl.parts) .. tostring(wl.warn)
  if ui.wornKey == wk then return end
  ui.wornKey = wk
  wordWrap(ui.worn, wl.parts, wl.warn and C.warn or C.dim)
end

local function markRail()
  for _, s in ipairs(Wardrobe.ORDER) do
    local row = ui.rail[s]
    if s == ui.slot then restyle(row.rec, C.btn, C.btn, C.amber) else restyle(row.rec, C.row, C.btn_hover) end
    show(row.text, ui.slot == nil)
    show(row.dotBox, ui.slot ~= nil)
  end
  pcall(function() ui.list:SetWidthOverride(ui.slot and RAIL_W or LIST_W) end)
  show(ui.drawer, ui.slot ~= nil)
end

local function looksSet()
  local t = {}
  for _, s in ipairs(Wardrobe.ORDER) do if current(s) then t[#t + 1] = s end end
  return t
end

local function markReset()
  local on = #looksSet() > 0
  if ui.resetOn == on then return end
  ui.resetOn = on
  Ui.set_color(ui.reset.label, on and C.bone or C.off)
  restyle(ui.reset, C.btn, on and C.btn_hover or C.btn)
end

local function markLooks()
  for _, r in ipairs(ui.looks) do
    if r.row.selected then restyle(r, C.sel_fill, C.sel_fill, C.amber) else restyle(r, C.btn, C.btn_hover) end
    pcall(function() r.dot:SetVisibility(r.row.selected and VISIBLE or HIDDEN) end)
  end
end

local function pick(row)
  if not Wardrobe.choose(ui.slot, row.id) then return end
  for _, r in ipairs(ui.looks) do r.row.selected = r.row == row end
  markLooks()
  railRow(ui.slot)
  markReset()
  Wardrobe.shotLater(ui.cap)
  say("wardrobe", ui.slot, row.name)
end

local function fill()
  say("wardrobe step fill", ui.slot)
  ui.grid:ClearChildren()
  ui.looks = {}
  if not ui.slot then return end
  local rows = Wardrobe.rows(Render.catalog(), ui.slot, current(ui.slot), nameOf)
  Ui.set_text(ui.title, (SLOT_LABEL[ui.slot] or ui.slot) .. " looks")
  Ui.set_text(ui.count, Wardrobe.count(#rows - 2))
  local worn = Render.wornId(ui.slot)
  for i, row in ipairs(rows) do
    local hb = new("HorizontalBox")
    local names = new("HorizontalBox")
    pcall(function() names:SetClipping(CLIP) end)
    local isWorn = row.id ~= nil and row.id == worn
    local name, tag = Wardrobe.lookText(row.name, row.tag, LOOK_EMS - (isWorn and WORN_EMS or 0))
    Ui.hadd(names, Ui.text(name, 17, row.kind and C.dim or C.bone))
    if tag then Ui.hadd(names, Ui.text(" · " .. tag, 17, C.dim)) end
    Ui.hadd(hb, names, true)
    if isWorn then Ui.hadd(hb, Ui.box(Ui.text("Worn", 12, C.dim, true), C.clear, nil, 8, 1, 8, 1, C.ring2), false, 10) end
    local dot, dotBox = Ui.dot(C.amber, 12)
    Ui.hadd(hb, dotBox, false, 10)
    local rec = button(ui.looks, Ui.box(hb, C.clear, 0, 12, 0, 12, 0), 6, function(r) pick(r.row) end)
    pcall(function() rec.bg:SetVerticalAlignment(ALIGN_FILL) end)
    rec.row, rec.dot = row, dotBox
    local gs = ui.grid:AddChildToUniformGrid(Ui.sized(rec.bg, nil, LOOK_H), (i - 1) // 2, (i - 1) % 2)
    pcall(function() gs:SetHorizontalAlignment(ALIGN_FILL) end)
    pcall(function() gs:SetVerticalAlignment(ALIGN_FILL) end)
  end
  markLooks()
  ui.wornKey = nil
  railRow(ui.slot)
  pcall(function() ui.scroll:ScrollToStart() end)
end

function Wardrobe.startValue(slot) return (START_ANGLE[slot] or 0) / 360 + 0.5 end

local function setAngle(sv)
  ui.sv, ui.cap.angle = sv, (sv - 0.5) * 360
  Ui.set_text(ui.angle, Wardrobe.angle(sv))
end

local function setSlot(slot)
  ui.slot, ui.cap.slot = slot, slot
  setAngle(Wardrobe.startValue(slot))
  pcall(function() ui.slider:SetValue(ui.sv) end)
  markRail()
  fill()
  Wardrobe.shotLater(ui.cap)
end

local function markSeg()
  for whole, rec in pairs(ui.seg) do
    local on = whole == (ui.cap.whole == true)
    restyle(rec, on and C.btn_hover or C.clear, on and C.btn_hover or C.ghost_hover)
    Ui.set_color(rec.label, on and C.bone or C.dim)
  end
end

local function removeAll()
  for _, s in ipairs(Wardrobe.ORDER) do
    if store:get(Render.CHAR_ID, s) then Wardrobe.choose(s, nil) end
  end
  for _, s in ipairs(Wardrobe.ORDER) do railRow(s) end
  fill()
  markReset()
  Wardrobe.shotLater(ui.cap)
  say("wardrobe removed all looks")
end

local function ask(on)
  ui.asking = on
  if on then
    local set = looksSet()
    Ui.set_text(ui.dlgText, Wardrobe.resetText(#set))
    ui.dlgList:ClearChildren()
    for _, s in ipairs(set) do
      local hb = new("HorizontalBox")
      local d, dotBox = Ui.dot(C.clear, 12)
      local look, lookName, wornName = info(s)
      paintDot(d, Wardrobe.ledger(look, lookName, wornName).kind)
      Ui.hadd(hb, dotBox)
      Ui.hadd(hb, Ui.text(SLOT_LABEL[s] or s, 14, C.bone), false, 8)
      local ws = ui.dlgList:AddChildToWrapBox(hb)
      pcall(function() ws:SetPadding(Ui.margin(0, 0, 22, 8)) end)
    end
  end
  show(ui.modal, on, true)
  say("wardrobe reset dialog", on and "open" or "closed")
end

local function press(rec)
  local hov = call(rec.b, "IsHovered") == true
  if hov ~= rec.hov then paintBtn(rec, hov) end
  local down = call(rec.b, "IsPressed") == true
  local was = rec.down
  rec.down = down
  return down and not was
end

local function poll()
  if not valid(ui.inv) or call(ui.inv, "IsInViewport") ~= true then Wardrobe.close() return end
  Wardrobe.reforce(ui.cap)
  if ui.asking then
    for _, rec in ipairs(ui.dlg) do
      if press(rec) then rec.fn(rec) return end
    end
    return
  end
  local sv = call(ui.slider, "GetValue")
  if type(sv) == "number" and math.abs(sv - ui.sv) > 0.003 then
    setAngle(sv)
    ui.cap.dirty = true
    ui.cap.dueTick = Wardrobe.ticks
  end
  for _, list in ipairs({ ui.btns, ui.looks }) do
    for _, rec in ipairs(list) do
      if press(rec) then rec.fn(rec) return end
    end
  end
  if Wardrobe.ticks % (WORN_TICKS // #Wardrobe.ORDER) == 0 then
    ui.next = ui.next % #Wardrobe.ORDER + 1
    railRow(Wardrobe.ORDER[ui.next])
    if ui.next == 1 then markReset() end
  end
end

function Wardrobe.close()
  local u = ui
  if u then say("wardrobe close") end
  ui = nil
  if u and valid(u.host) then pcall(function() u.host:RemoveFromParent() end) end
  if u then Wardrobe.release(u.cap) end
end

local function stretch(slot)
  pcall(function() slot:SetAnchors({ Minimum = { X = 0, Y = 0 }, Maximum = { X = 1, Y = 1 } }) end)
  pcall(function() slot:SetOffsets({ Left = 0, Top = 0, Right = 0, Bottom = 0 }) end)
end

local function veil(canvas)
  stretch(canvas:AddChildToCanvas(Ui.box(nil, VEIL, 0)))
  local sink = new("Button")
  pcall(function() sink:SetBackgroundColor(C.clear) end)
  stretch(canvas:AddChildToCanvas(sink))
end

local function slotRow(s, i, vb)
  local row = {}
  local hb = new("HorizontalBox")
  local tex = SLOT_TEXTURES[s]
  tex = StaticFindObject("/Game/Inventory/Textures/" .. tex .. "." .. tex)
  if valid(tex) then
    row.icon = new("Image")
    pcall(function() row.icon:SetBrushResourceObject(tex) end)
    Ui.hadd(hb, Ui.sized(row.icon, 44, 44))
  else
    once("slot icon " .. s, false, "texture not found")
    Ui.hadd(hb, Ui.sized(nil, 44, 44))
  end
  row.text = new("HorizontalBox")
  Ui.hadd(row.text, Ui.sized(Ui.text(SLOT_LABEL[s] or s, 16, C.bone, true), 190), false, 14)
  local lines = new("VerticalBox")
  local function line(k)
    local l = new("HorizontalBox")
    pcall(function() l:SetClipping(CLIP) end)
    Ui.hadd(l, Ui.sized(Ui.text(k, 14, C.dim), 62))
    local v = Ui.text("", 14, C.dim)
    Ui.hadd(l, v, true)
    Ui.vadd(lines, l, 1, 1)
    return v
  end
  row.lookV, row.wornV = line("Look"), line("Worn")
  Ui.hadd(row.text, lines, true, 14)
  local pill = new("HorizontalBox")
  Ui.hadd(pill, Ui.sized(nil, 0, 0), true)
  row.badgeText = Ui.text("", 12, C.dim, true)
  row.badge = Ui.box(row.badgeText, C.clear, nil, 12, 5, 12, 5)
  Ui.hadd(pill, row.badge)
  Ui.hadd(pill, Ui.sized(nil, 16, 0))
  Ui.hadd(row.text, Ui.sized(pill, 128 + 16), false, 14)
  Ui.hadd(hb, row.text, true)
  row.dot, row.dotBox = Ui.dot(C.clear, 12)
  Ui.hadd(hb, row.dotBox, false, 8)
  row.rec = button(ui.btns, Ui.box(hb, C.clear, 0, 16, 0, 0, 0), 6, function() setSlot(s ~= ui.slot and s or nil) end, C.row, C.btn_hover)
  pcall(function() row.rec.bg:SetVerticalAlignment(ALIGN_FILL) end)
  ui.rail[s] = row
  Ui.vadd(vb, row.rec.bg, i > 1 and 6 or 0, 0, true)
end

local function drawer()
  local vb = passthrough(new("VerticalBox"))
  local head = new("HorizontalBox")
  local back = button(ui.btns, Ui.box(centered(Ui.text("‹ Back", 16, C.bone, true)), C.clear, 0, 18, 0, 18, 0), 6, function() setSlot(nil) end)
  Ui.hadd(head, Ui.sized(back.bg, nil, 44))
  ui.title = Ui.text("", 24, C.bone, true)
  Ui.hadd(head, ui.title, true, 16)
  ui.count = Ui.text("", 16, C.dim)
  Ui.hadd(head, ui.count)
  Ui.vadd(vb, head, 0, 10)
  ui.worn = new("WrapBox")
  Ui.vadd(vb, ui.worn, 0, 14)
  ui.grid = passthrough(new("UniformGridPanel"))
  pcall(function() ui.grid:SetSlotPadding(Ui.margin(3, 3, 3, 3)) end)
  pcall(function() ui.grid:SetMinDesiredSlotHeight(LOOK_H) end)
  ui.scroll = passthrough(new("ScrollBox"))
  ui.scroll:AddChild(ui.grid)
  Ui.vadd(vb, ui.scroll, 0, 0, true)
  ui.drawer = Ui.box(vb, C.surface, 10, 14, 16, 12, 12)
  return ui.drawer
end

local function legend()
  local hb = new("HorizontalBox")
  for i, k in ipairs(Wardrobe.LEGEND) do
    local d, dotBox = Ui.dot(C.clear, 12)
    paintDot(d, k)
    Ui.hadd(hb, dotBox, false, i == 1 and 18 or 26)
    Ui.hadd(hb, Ui.text(Wardrobe.BADGE[k], 13, C.dim), false, 8)
  end
  return hb
end

local function leftColumn()
  local list = passthrough(new("VerticalBox"))
  for i, s in ipairs(Wardrobe.ORDER) do slotRow(s, i, list) end
  ui.list = Ui.sized(list, LIST_W)
  local main = passthrough(new("HorizontalBox"))
  Ui.hadd(main, ui.list, false, nil, ALIGN_FILL)
  Ui.hadd(main, drawer(), true, 14, ALIGN_FILL)
  local vb = passthrough(new("VerticalBox"))
  Ui.vadd(vb, main, 0, 0, true)
  Ui.vadd(vb, legend(), 10)
  return Ui.sized(vb, LIST_W)
end

local function modal()
  local vb = new("VerticalBox")
  Ui.vadd(vb, Ui.text("Reset all looks?", 24, C.bone, true), 0, 12)
  ui.dlgText = Ui.text("", 15, C.dim)
  try("dialog wrap", function() ui.dlgText:SetAutoWrapText(true) end)
  Ui.vadd(vb, ui.dlgText, 0, 16)
  ui.dlgList = new("WrapBox")
  Ui.vadd(vb, ui.dlgList, 0, 18)
  local btns = new("HorizontalBox")
  Ui.hadd(btns, (bigButton("Cancel", function() ask(false) end, ui.dlg)), true)
  Ui.hadd(btns, (bigButton("Reset", function() removeAll() ask(false) end, ui.dlg, C.danger, C.danger_hover)), true, 12)
  Ui.vadd(vb, btns)
  local veilBox = Ui.box(nil, C.modal_veil, 12)
  local card = veilBox:SetContent(Ui.sized(Ui.box(vb, C.surface, 12, 34, 32, 34, 28), 640))
  try("dialog center", function()
    card:SetHorizontalAlignment(ALIGN_CENTER)
    card:SetVerticalAlignment(ALIGN_CENTER)
  end)
  ui.modal = veilBox
  show(veilBox, false)
  return veilBox
end

local function sideColumn()
  local vb = passthrough(new("VerticalBox"))
  local seg = new("HorizontalBox")
  ui.seg = {}
  for _, v in ipairs({ { false, "This slot" }, { true, "Whole body" } }) do
    local whole = v[1]
    local tb = Ui.text(v[2], 16, C.dim, true)
    local rec = button(ui.btns, centered(tb), 4, function()
      if ui.cap.whole == whole then return end
      ui.cap.whole = whole
      markSeg()
      Wardrobe.shotLater(ui.cap)
      say("wardrobe view", whole and "whole" or "part")
    end)
    rec.label = tb
    ui.seg[whole] = rec
    Ui.hadd(seg, Ui.sized(rec.bg, nil, 40), true, nil, ALIGN_FILL)
  end
  markSeg()
  Ui.vadd(vb, Ui.box(seg, C.surface, 6, 3, 3, 3, 3))
  ui.cap.img = new("Image")
  try("picture bright", function() ui.cap.img:SetColorAndOpacity(BRIGHT) end)
  Ui.vadd(vb, Ui.box(ui.cap.img, C.preview, 10), 14, 0, true)
  local turn = new("HorizontalBox")
  Ui.hadd(turn, Ui.text("Turn", 15, C.dim))
  ui.slider = new("Slider")
  try("slider value", function() ui.slider:SetValue(ui.sv) end)
  try("slider bar", function() ui.slider:SetSliderBarColor(C.line) end)
  try("slider handle", function() ui.slider:SetSliderHandleColor(C.amber) end)
  Ui.hadd(turn, ui.slider, true, 14)
  ui.angle = Ui.text(Wardrobe.angle(ui.sv), 15, C.bone)
  try("angle justify", function() ui.angle:SetJustification(JUSTIFY_RIGHT) end)
  Ui.hadd(turn, Ui.sized(ui.angle, 52), false, 14)
  Ui.vadd(vb, turn, 14)
  local foot = new("HorizontalBox")
  local resetBox, resetRec = bigButton("Reset all looks", function() if ui.resetOn then ask(true) end end)
  ui.reset = resetRec
  Ui.hadd(foot, resetBox, true)
  Ui.hadd(foot, (bigButton("Close Wardrobe", function() Wardrobe.close() end)), true, 12)
  Ui.vadd(vb, foot, 14)
  return Ui.sized(vb, SIDE_W)
end

local function build(slot, inv)
  say("wardrobe step build")
  local pc = Render.localPc()
  local gi = FindFirstOf("GameInstance")
  if not valid(pc) then error("no PlayerController", 0) end
  local host = StaticConstructObject(StaticFindObject("/Script/UMG.UserWidget"), valid(gi) and gi or pc)
  local tree = valid(host) and StaticConstructObject(StaticFindObject("/Script/UMG.WidgetTree"), host)
  if not (valid(host) and valid(tree)) then error("cannot construct UserWidget or WidgetTree", 0) end
  host.WidgetTree = tree
  Ui.tree = tree
  ui = { host = host, tree = tree, pc = pc, slot = slot, inv = inv, sv = Wardrobe.startValue(slot), btns = {}, looks = {}, rail = {}, dlg = {},
    labels = {}, next = 0, cap = { pc = pc, pawn = Render.localPawn(), slot = slot, angle = (Wardrobe.startValue(slot) - 0.5) * 360 } }
  Wardrobe.thirdPerson(ui.cap)
  local canvas = new("CanvasPanel")
  tree.RootWidget = canvas
  pcall(function() canvas:SetVisibility(SELF_HIT_TEST_INVISIBLE) end)
  veil(canvas)
  local fit = passthrough(new("ScaleBox"))
  try("scalebox stretch", function() fit:SetStretch(SCALE_TO_FIT) end)
  try("scalebox direction", function() fit:SetStretchDirection(DOWN_ONLY) end)
  stretch(canvas:AddChildToCanvas(fit))
  local content = passthrough(new("VerticalBox"))
  local layers = passthrough(new("Overlay"))
  for _, w in ipairs({ passthrough(Ui.box(content, C.night, 12, 32, 30, 32, 22)), modal() }) do
    local s = layers:AddChildToOverlay(w)
    pcall(function() s:SetHorizontalAlignment(ALIGN_FILL) end)
    pcall(function() s:SetVerticalAlignment(ALIGN_FILL) end)
  end
  fit:AddChild(Ui.sized(layers, PANEL_W, PANEL_H))
  local head = new("HorizontalBox")
  Ui.hadd(head, Ui.text("Wardrobe", 44, C.bone, true), true, nil, ALIGN_BOTTOM)
  Ui.hadd(head, Ui.text("A look changes how an item appears. Its stats stay.", 16, C.dim), false, nil, ALIGN_BOTTOM)
  Ui.vadd(content, head)
  local body = passthrough(new("HorizontalBox"))
  Ui.hadd(body, leftColumn(), false, nil, ALIGN_FILL)
  Ui.hadd(body, sideColumn(), false, GAP, ALIGN_FILL)
  Ui.vadd(content, body, 22, 0, true)
  host:AddToViewport(50)
  markRail()
  for _, s in ipairs(Wardrobe.ORDER) do railRow(s) end
  markReset()
  fill()
  Wardrobe.shotLater(ui.cap)
end

function Wardrobe.open(slot)
  if ui then return end
  local inv = Render.openInventory()
  if not inv then say("wardrobe: inventory not open") return end
  if not Render.localPawn() then say("wardrobe: no local character") return end
  local ok, err = pcall(build, slot, inv)
  if not ok then
    say("wardrobe open failed", err)
    Wardrobe.close()
    return
  end
end

function Wardrobe.toggle()
  if ui then Wardrobe.close() else Wardrobe.open() end
end

function Wardrobe.requestToggle() want.toggle = true end

function Wardrobe.requestClose() want.close = true end

function Wardrobe.tick()
  Wardrobe.ticks = Wardrobe.ticks + 1
  if want.close then
    want.close = false
    Wardrobe.close()
  end
  if want.toggle then
    want.toggle = false
    Wardrobe.toggle()
  end
  if not ui then return end
  Wardrobe.captureDue(ui.cap)
  if Wardrobe.ticks % LIVE_TICKS == 0 and not ui.cap.dueTick then ui.cap.dueTick = Wardrobe.ticks end
  poll()
end

local function guarded()
  local ok, err = pcall(Wardrobe.tick)
  if not ok then
    say("wardrobe tick failed", err)
    Wardrobe.close()
  end
end

function Wardrobe.init(s)
  store = s
  Wardrobe.bindKey(Render.config)
  local ok, err = pcall(RegisterHook, "/Script/Engine.PlayerController:ClientRestart", Wardrobe.requestClose)
  if not ok then say("wardrobe hook failed", err) end
  if LoopInGameThreadWithDelay then
    local lok, lerr = pcall(LoopInGameThreadWithDelay, POLL_MS, guarded)
    if lok then return end
    say("wardrobe game-thread loop unavailable", lerr)
  end
  local aok, aerr = pcall(LoopAsync, POLL_MS, function()
    ExecuteInGameThread(guarded)
    return false
  end)
  if not aok then say("wardrobe loop failed", aerr) end
end

function Wardrobe.bindKey(cfg)
  if type(cfg) ~= "table" then cfg = {} end
  local key, mod = Key[cfg.WardrobeKey], ModifierKey[cfg.WardrobeModifier]
  if not key then
    say("unknown WardrobeKey", cfg.WardrobeKey, "using F2")
    key = Key.F2
  end
  if not mod then
    say("unknown WardrobeModifier", cfg.WardrobeModifier, "using CONTROL")
    mod = ModifierKey.CONTROL
  end
  local ok, err = pcall(RegisterKeyBind, key, { mod }, Wardrobe.requestToggle)
  if not ok then say("wardrobe keybind failed", err) end
end

return Wardrobe