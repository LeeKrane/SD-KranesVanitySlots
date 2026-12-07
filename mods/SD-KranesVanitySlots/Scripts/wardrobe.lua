local Catalog = require("catalog")
local Render = require("render")
local Sync = require("sync")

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

local FILL, TOP, BOTTOM, LEFT, RIGHT, SELF_HIT_TEST_INVISIBLE = 1, 1, 3, 1, 3, 4
local SELECTED, PLAIN = { R = 0.08, G = 0.42, B = 0.18, A = 1 }, { R = 1, G = 1, B = 1, A = 1 }
local DARK = { R = 0.04, G = 0.04, B = 0.05, A = 0.62 }
local CLEAR = { R = 0, G = 0, B = 0, A = 0 }
local VEIL = { R = 0, G = 0, B = 0, A = 0.55 }
local SHORT = { Torso = "Torso", Legs = "Legs", Feet = "Feet", Gloves = "Gloves", BodyArmor = "Armor", Headwear = "Head",
  Facewear = "Face", Eyewear = "Eyes", Accessory = "Acc", Backpack = "Pack" }
local ROUNDED_BOX, FIXED_RADIUS, CENTER, RADIUS, BLUR, CLOSE = 4, 0, 2, 12, 8, 36
local SCALE_TO_FIT, DOWN_ONLY, GAP, SLIDER_H, ALIGN_FILL, COLS, SCROLL_W = 2, 1, 6, 24, 0, 3, 20
local BACKDROP_TINT, BRIGHT = { R = 0.16, G = 0.16, B = 0.18, A = 1 }, { R = 1.6, G = 1.6, B = 1.6, A = 1 }
local BTN, WHITE = { R = 0.05, G = 0.05, B = 0.05, A = 1 }, { R = 1, G = 1, B = 1, A = 1 }
local F = { BLACK_BUTTONS = true, WHITE_TEXT = true, SQUARE_BUTTONS = true, SLOT_PADDING = true, GRID_PADDING = true,
  LIGHT_RIG = true, DISPLAY_NAMES = true, SLOT_ICONS = true, ROUND_PICTURE = true, BACKDROP = true, AUTO_ZOOM = true,
  FULLSCREEN_BUTTON = true }
local POLL_MS, LIVE_TICKS, FORCE_TICKS = 16, 2, 4
local RTF_RGBA8, LATE_TICKS, ORTHOGRAPHIC = 2, 5, 1
local CAPTURE_DIST, CAPTURE_DZ, PRM_SHOW_ONLY = 220, 20, 2
local FRAME_FOV, PART_FILL, WHOLE_FILL, PAWN_HALF = 35, 0.50, 0.90, 90
local MOBILITY_MOVABLE, LIGHT_INTENSITY, LIGHT_RADIUS, LIGHT_RISE = 2, 12000, 900, 90
local START_ANGLE = { Backpack = 180 }
local PARTS = { Headwear = { 0.92, 0.20 }, Facewear = { 0.92, 0.20 }, Eyewear = { 0.92, 0.20 }, Accessory = { 0.92, 0.20 }, Backpack = { 0.64, 0.38 }, Torso = { 0.68, 0.40 },
  BodyArmor = { 0.68, 0.40 }, Gloves = { 0.50, 0.35 }, Legs = { 0.28, 0.55 }, Feet = { 0.05, 0.16 } }

Wardrobe.ZOOM = 0.75
Wardrobe.FLAGS = F
Wardrobe.CHARACTER_ONLY = true

function Wardrobe.layout(vx, vy, scale)
  local pad, gap, label, clearH, gp = 16, 12, 32, 56, GAP
  local w, h = 0.7 * vx / scale, 0.75 * vy / scale
  local inner, innerH = w - 2 * pad, h - 2 * pad
  local unit = math.min(w / 1344, h / 810)
  local slot = math.max(40, math.min(math.floor(88 * unit), (inner - CLOSE - (#Render.ORDER + 2) * gp) // #Render.ORDER))
  local bodyH = innerH - slot - label - 2 * gp - 16
  local pic = math.floor(math.min(bodyH - clearH - 2 * gp - SLIDER_H, inner * 0.4))
  local cols, avail = COLS, inner - pic - gap
  local tileW = math.max(60, (avail - SCROLL_W) // cols - gp)
  local gridW = cols * (tileW + gp) + SCROLL_W
  return { w = w, h = h, pad = pad, gap = gp, inner = inner, innerH = innerH, slot = slot, clearH = clearH,
    bodyH = bodyH, pic = pic, gridW = gridW, cols = cols, tileW = tileW, tileH = clearH, gap2 = gap }
end
local L
local RT = 512

local function pictureBrush(rt)
  local r = RADIUS
  return { ResourceObject = rt, ImageSize = { X = RT, Y = RT }, TintColor = { SpecifiedColor = WHITE }, DrawAs = ROUNDED_BOX,
    OutlineSettings = { CornerRadii = { X = r, Y = r, Z = r, W = r }, RoundingType = FIXED_RADIUS } }
end

Wardrobe.ticks = 0
local store, ui, serial = nil, nil, 0
local want = {}

local function tail(id) return id:match("([^/.]+)$") end

function Wardrobe.pretty(id)
  return (tail(id):gsub("^DA_", ""):gsub("_", " "):gsub("(%u)(%u%l)", "%1 %2"):gsub("(%l)(%u)", "%1 %2"):gsub("(%a)(%d)", "%1 %2"))
end


function Wardrobe.rows(cat, slot, current, namer)
  local rows = { { name = "Clear", selected = current == nil } }
  for _, id in ipairs(Catalog.looksFor(cat, slot)) do
    rows[#rows + 1] = { id = id, name = namer and namer(id) or Wardrobe.pretty(id), selected = id == current }
  end
  return rows
end

function Wardrobe.slotButtons(order, current)
  local list = {}
  for _, s in ipairs(order) do list[#list + 1] = { slot = s, selected = s == current } end
  return list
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
      local fr = Wardrobe.frame(c.slot, { Z = ploc.Z }, { Z = PAWN_HALF }, c.fov, c.whole and WHOLE_FILL or PART_FILL, c.whole)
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
    local rt = call(krl, "CreateRenderTarget2D", c.pc, RT, RT, RTF_RGBA8, { R = 0, G = 0, B = 0, A = 0 }, false, false)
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

local function make(short)
  serial = serial + 1
  local o = StaticConstructObject(StaticFindObject("/Script/UMG." .. short), ui.tree, FName("kvs_" .. short .. serial))
  if not valid(o) then error("cannot construct " .. short, 0) end
  return o
end

local function roundBrush()
  local r = RADIUS
  return { TintColor = { SpecifiedColor = { R = 1, G = 1, B = 1, A = 1 } }, DrawAs = ROUNDED_BOX,
    OutlineSettings = { CornerRadii = { X = r, Y = r, Z = r, W = r }, RoundingType = FIXED_RADIUS } }
end

local function roundButton(btn)
  try("round button", function() btn:SetStyle({ Normal = roundBrush(), Hovered = roundBrush(), Pressed = roundBrush() }) end)
end

local function roundBorder(border, tint)
  try("round border", function() border:SetBrush(roundBrush()) end)
  try("border tint", function() border:SetBrushColor(tint) end)
end

local function whiten(tb)
  if F.WHITE_TEXT then try("text color", function() tb:SetColorAndOpacity({ SpecifiedColor = WHITE }) end) end
end

local function textBlock(text)
  local tb = make("TextBlock")
  tb:SetText(FText(text))
  whiten(tb)
  try("text centered", function() tb:SetJustification(1) end)
  return tb
end

local function sized(w, h, child)
  local box = make("SizeBox")
  box:SetWidthOverride(w)
  box:SetHeightOverride(h)
  box:AddChild(child)
  return passthrough(box)
end

local function gap(sl, key, l, t, r, b)
  if F.SLOT_PADDING then try(key, function() sl:SetPadding({ Left = l, Top = t, Right = r, Bottom = b }) end) end
  return sl
end

local function place(box, w, valign, halign)
  local sl = box:AddChild(w)
  try("valign", function() sl:SetVerticalAlignment(valign) end)
  try("halign", function() sl:SetHorizontalAlignment(halign) end)
  return sl
end

local function textButton(text)
  local btn, fit = make("Button"), make("ScaleBox")
  roundButton(btn)
  if F.BLACK_BUTTONS then try("button color", function() btn:SetBackgroundColor(BTN) end) end
  try("scalebox stretch", function() fit:SetStretch(SCALE_TO_FIT) end)
  try("scalebox direction", function() fit:SetStretchDirection(DOWN_ONLY) end)
  fit:AddChild(textBlock(text))
  place(btn, fit, CENTER, CENTER)
  return btn
end

local SLOT_TEXTURES = { Torso = "TorsoSlot", Legs = "LegsSlot", Feet = "FeetSlot", Gloves = "GlovesSlot", BodyArmor = "ArmorSlot",
  Headwear = "HeadwearSlot", Facewear = "FacewearSlot", Eyewear = "EyewearSlot", Accessory = "AccessorySlot", Backpack = "BackpackSlot" }

local function slotButton(slot)
  local name = SLOT_TEXTURES[slot]
  if F.SLOT_ICONS then crumb("slot icon find") end
  local tex = F.SLOT_ICONS and name and StaticFindObject("/Game/Inventory/Textures/" .. name .. "." .. name)
  if not valid(tex) then once("slot icon " .. slot, false, "texture not found") return textButton(SHORT[slot] or slot) end
  local btn, img = make("Button"), make("Image")
  roundButton(btn)
  if F.BLACK_BUTTONS then try("button color", function() btn:SetBackgroundColor(BTN) end) end
  try("slot icon brush", function() img:SetBrushResourceObject(tex) end)
  place(btn, sized(L.slot * 0.7, L.slot * 0.7, img), CENTER, CENTER)
  return btn
end

local function idle() return F.BLACK_BUTTONS and BTN or PLAIN end

local function paint()
  for _, row in ipairs(ui.rows) do
    call(row.btn, "SetBackgroundColor", row.selected and SELECTED or idle())
  end
  for _, s in ipairs(Wardrobe.slotButtons(Render.ORDER, ui.slot)) do
    local e = ui.slotBtns[s.slot]
    call(e.btn, "SetBackgroundColor", s.selected and SELECTED or idle())
  end
  local look = store:get(Render.CHAR_ID, ui.slot)
  ui.label:SetText(FText(ui.slot .. ": " .. (look and nameOf(look) or "none")))
  ui.cap.dirty = true
  local ok, err = pcall(Wardrobe.shot, ui.cap)
  if not ok then say("wardrobe capture error", err) end
end

local function fill()
  say("wardrobe step fill", ui.slot)
  ui.grid:ClearChildren()
  ui.rows, ui.rowDown = {}, {}
  local n = 0
  for i, row in ipairs(Wardrobe.rows(Render.catalog(), ui.slot, store:get(Render.CHAR_ID, ui.slot), nameOf)) do
    if row.id then
      row.btn = textButton(row.name)
      ui.grid:AddChildToUniformGrid(sized(L.tileW, L.tileH, row.btn), n // L.cols, n % L.cols)
      n = n + 1
    else
      row.btn = ui.clearBtn
    end
    ui.rows[i] = row
  end
  paint()
end

function Wardrobe.startValue(slot) return (START_ANGLE[slot] or 0) / 360 + 0.5 end

local function setSlot(slot)
  ui.slot, ui.cap.slot = slot, slot
  ui.sv = Wardrobe.startValue(slot)
  ui.cap.angle = (ui.sv - 0.5) * 360
  pcall(function() ui.slider:SetValue(ui.sv) end)
  fill()
  Wardrobe.shotLater(ui.cap)
end

local function edge(down, key, btn)
  local pressed = call(btn, "IsPressed") == true
  local was = down[key]
  down[key] = pressed
  return pressed and not was
end

local function poll()
  if not valid(ui.inv) or call(ui.inv, "IsInViewport") ~= true then Wardrobe.close() return end
  Wardrobe.reforce(ui.cap)
  local sv = call(ui.slider, "GetValue")
  if type(sv) == "number" and math.abs(sv - ui.sv) > 0.003 then
    ui.sv, ui.cap.angle = sv, (sv - 0.5) * 360
    ui.cap.dirty = true
    ui.cap.dueTick = Wardrobe.ticks
  end
  if edge(ui.down, "close", ui.closeBtn) then Wardrobe.close() return end
  if ui.fullBtn and edge(ui.down, "full", ui.fullBtn) then
    ui.cap.whole = not ui.cap.whole
    call(ui.fullBtn, "SetBackgroundColor", ui.cap.whole and SELECTED or idle())
    Wardrobe.shotLater(ui.cap)
    say("wardrobe view", ui.cap.whole and "whole" or "part")
    return
  end
  for _, s in ipairs(Render.ORDER) do
    if edge(ui.down, s, ui.slotBtns[s].btn) then
      if s ~= ui.slot then setSlot(s) end
      return
    end
  end
  for i, row in ipairs(ui.rows) do
    if edge(ui.rowDown, i, row.btn) then
      if Wardrobe.choose(ui.slot, row.id) then
        for _, r in ipairs(ui.rows) do r.selected = r.id == row.id end
        paint()
        Wardrobe.shotLater(ui.cap)
        say("wardrobe", ui.slot, row.name)
      end
      return
    end
  end
end

function Wardrobe.close()
  local u = ui
  if u then say("wardrobe close") end
  ui = nil
  if u and valid(u.host) then pcall(function() u.host:RemoveFromParent() end) end
  if u then Wardrobe.release(u.cap) end
end

local function viewport(pc)
  local ok, vx, vy, scale = pcall(function()
    local wll = StaticFindObject("/Script/UMG.Default__WidgetLayoutLibrary")
    local size = wll:GetViewportSize(pc)
    return size.X, size.Y, wll:GetViewportScale(pc)
  end)
  if ok and type(vx) == "number" and type(vy) == "number" and vx > 0 and vy > 0 then
    return vx, vy, type(scale) == "number" and scale > 0 and scale or 1
  end
  say("wardrobe viewport size unavailable, assuming 1920x1080", ok and "" or tostring(vx))
  return 1920, 1080, 1
end

local function layoutSlot(slot)
  local worked = {}
  for _, step in ipairs({
    { "anchors", function() slot:SetAnchors({ Minimum = { X = 0.5, Y = 0.5 }, Maximum = { X = 0.5, Y = 0.5 } }) end },
    { "alignment", function() slot:SetAlignment({ X = 0.5, Y = 0.5 }) end },
    { "position", function() slot:SetPosition({ X = 0, Y = 0 }) end },
    { "autosize", function() slot:SetAutoSize(false) end },
    { "size", function() slot:SetSize({ X = L.w, Y = L.h }) end },
  }) do
    local ok, err = pcall(step[2])
    worked[#worked + 1] = step[1] .. (ok and " ok" or (" FAIL " .. tostring(err):match("[^\n]*")))
  end
  say("wardrobe layout", math.floor(L.w) .. "x" .. math.floor(L.h), table.concat(worked, ", "))
end

local LIGHT = { R = 0.9, G = 0.9, B = 0.9, A = 1 }

local function bar(parent, bw, bh, va, ha)
  local b = make("Border")
  try("glyph bar color", function() b:SetBrushColor(LIGHT) end)
  place(parent, sized(bw, bh, b), va, ha)
end

local function fullButton()
  local btn, box, glyph = make("Button"), make("SizeBox"), make("Overlay")
  roundButton(btn)
  try("fullscreen colors", function() btn:SetBackgroundColor(BTN) end)
  try("fullscreen glyph", function()
    for _, c in ipairs({ { TOP, LEFT }, { TOP, RIGHT }, { BOTTOM, LEFT }, { BOTTOM, RIGHT } }) do
      bar(glyph, 9, 2, c[1], c[2])
      bar(glyph, 2, 9, c[1], c[2])
    end
    box:SetWidthOverride(20)
    box:SetHeightOverride(20)
    box:AddChild(glyph)
    place(btn, box, CENTER, CENTER)
  end)
  return btn
end

local function picture(backdrop)
  if not F.FULLSCREEN_BUTTON then return backdrop end
  local ov = make("Overlay")
  local fs = ov:AddChild(backdrop)
  try("overlay halign", function() fs:SetHorizontalAlignment(ALIGN_FILL) end)
  try("overlay valign", function() fs:SetVerticalAlignment(ALIGN_FILL) end)
  local sink = make("Button")
  try("mouse sink", function() sink:SetBackgroundColor(CLEAR) end)
  local ss = ov:AddChild(sink)
  try("sink halign", function() ss:SetHorizontalAlignment(ALIGN_FILL) end)
  try("sink valign", function() ss:SetVerticalAlignment(ALIGN_FILL) end)
  ui.fullBtn = fullButton()
  gap(place(ov, sized(CLOSE, CLOSE, ui.fullBtn), TOP, RIGHT), "fullscreen padding", 0, GAP, GAP, 0)
  return ov
end

local function veil(canvas)
  local v = make("Border")
  try("veil tint", function() v:SetBrushColor(VEIL) end)
  local sl = canvas:AddChildToCanvas(v)
  try("veil anchors", function() sl:SetAnchors({ Minimum = { X = 0, Y = 0 }, Maximum = { X = 1, Y = 1 } }) end)
  try("veil offsets", function() sl:SetOffsets({ Left = 0, Top = 0, Right = 0, Bottom = 0 }) end)
  local sink = make("Button")
  try("veil sink color", function() sink:SetBackgroundColor(CLEAR) end)
  local ss = canvas:AddChildToCanvas(sink)
  try("veil sink anchors", function() ss:SetAnchors({ Minimum = { X = 0, Y = 0 }, Maximum = { X = 1, Y = 1 } }) end)
  try("veil sink offsets", function() ss:SetOffsets({ Left = 0, Top = 0, Right = 0, Bottom = 0 }) end)
end

local function build(slot, inv)
  say("wardrobe step build")
  local pc = Render.localPc()
  local gi = FindFirstOf("GameInstance")
  local wbl = StaticFindObject("/Script/UMG.Default__WidgetBlueprintLibrary")
  if not (valid(pc) and valid(wbl)) then error("no PlayerController or WidgetBlueprintLibrary", 0) end
  say("wardrobe step host")
  local host = StaticConstructObject(StaticFindObject("/Script/UMG.UserWidget"), valid(gi) and gi or pc)
  local tree = valid(host) and StaticConstructObject(StaticFindObject("/Script/UMG.WidgetTree"), host)
  if not (valid(host) and valid(tree)) then error("cannot construct UserWidget or WidgetTree", 0) end
  host.WidgetTree = tree
  L = Wardrobe.layout(viewport(pc))
  ui = { host = host, tree = tree, pc = pc, wbl = wbl, slot = slot, rows = {}, down = {}, rowDown = {}, slotBtns = {},
    cap = { pc = pc, pawn = Render.localPawn(), slot = slot, angle = (Wardrobe.startValue(slot) - 0.5) * 360 }, inv = inv, sv = Wardrobe.startValue(slot) }
  Wardrobe.thirdPerson(ui.cap)
  say("wardrobe step canvas")
  local canvas = make("CanvasPanel")
  tree.RootWidget = canvas
  pcall(function() canvas:SetVisibility(SELF_HIT_TEST_INVISIBLE) end)
  say("wardrobe step veil")
  veil(canvas)
  say("wardrobe step panel")
  local blur, border, content = make("BackgroundBlur"), make("Border"), passthrough(make("VerticalBox"))
  try("blur strength", function() blur:SetBlurStrength(BLUR) end)
  try("blur alpha", function() blur:SetApplyAlphaToBlur(true) end)
  try("blur corners", function() blur:SetCornerRadius({ X = RADIUS, Y = RADIUS, Z = RADIUS, W = RADIUS }) end)
  roundBorder(border, DARK)
  try("blur passthrough", function() blur:SetVisibility(SELF_HIT_TEST_INVISIBLE) end)
  try("border passthrough", function() border:SetVisibility(SELF_HIT_TEST_INVISIBLE) end)
  border:SetPadding({ Left = L.pad, Top = L.pad, Right = L.pad, Bottom = L.pad })
  local frame = passthrough(make("Overlay"))
  frame:AddChild(sized(L.inner, L.innerH, content))
  ui.closeBtn = textButton("X")
  place(frame, sized(CLOSE, CLOSE, ui.closeBtn), TOP, RIGHT)
  border:AddChild(frame)
  blur:AddChild(border)
  layoutSlot(canvas:AddChildToCanvas(blur))
  say("wardrobe step slot buttons")
  local bar = passthrough(make("HorizontalBox"))
  for _, k in ipairs(Render.ORDER) do
    crumb("slot button " .. k)
    local btn = slotButton(k)
    ui.slotBtns[k] = { btn = btn }
    gap(bar:AddChild(sized(L.slot, F.SQUARE_BUTTONS and L.slot or 56, btn)), "bar padding", GAP // 2, 0, GAP // 2, 0)
  end
  crumb("bar spacer")
  local sslot = bar:AddChild(make("Spacer"))
  pcall(function() sslot:SetSize({ Value = 1, SizeRule = FILL }) end)
  gap(content:AddChild(bar), "bar row padding", 0, 0, 0, GAP)
  ui.label = passthrough(make("TextBlock"))
  whiten(ui.label)
  gap(content:AddChild(ui.label), "label padding", 0, 0, 0, GAP)
  say("wardrobe step body")
  local body, side = passthrough(make("HorizontalBox")), passthrough(make("VerticalBox"))
  ui.cap.img = make("Image")
  local backdrop = ui.cap.img
  if F.BACKDROP then
    backdrop = make("Border")
    roundBorder(backdrop, BACKDROP_TINT)
    try("backdrop padding", function() backdrop:SetPadding({ Left = 0, Top = 0, Right = 0, Bottom = 0 }) end)
    backdrop:AddChild(ui.cap.img)
    try("picture bright", function() ui.cap.img:SetColorAndOpacity(BRIGHT) end)
  end
  ui.grid = passthrough(make("UniformGridPanel"))
  if F.GRID_PADDING then
    try("grid slot padding", function() ui.grid:SetSlotPadding({ Left = GAP // 2, Top = GAP // 2, Right = GAP // 2, Bottom = GAP // 2 }) end)
    try("grid min width", function() ui.grid:SetMinDesiredSlotWidth(L.tileW) end)
    try("grid min height", function() ui.grid:SetMinDesiredSlotHeight(L.tileH) end)
  end
  ui.clearBtn = textButton("Clear")
  local scroll = passthrough(make("ScrollBox"))
  local wrap = passthrough(make("HorizontalBox"))
  wrap:AddChild(ui.grid)
  scroll:AddChild(wrap)
  gap(place(side, sized(L.pic, L.clearH, ui.clearBtn), TOP, LEFT), "clear padding", 0, 0, 0, GAP)
  gap(place(side, sized(L.pic, L.pic, picture(backdrop)), TOP, LEFT), "picture padding", 0, 0, 0, GAP)
  ui.slider = make("Slider")
  try("slider value", function() ui.slider:SetValue(ui.sv) end)
  place(side, sized(L.pic, SLIDER_H, ui.slider), TOP, LEFT)
  place(body, sized(L.gridW, L.bodyH, scroll), TOP, LEFT)
  gap(place(body, side, TOP, LEFT), "side padding", L.gap2, 0, 0, 0)
  content:AddChild(body)
  say("wardrobe step add to viewport")
  host:AddToViewport(50)
  fill()
end

function Wardrobe.open(slot)
  if ui then return end
  local inv = Render.openInventory()
  if not inv then say("wardrobe: inventory not open") return end
  if not Render.localPawn() then say("wardrobe: no local character") return end
  local ok, err = pcall(build, slot or Render.ORDER[1], inv)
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