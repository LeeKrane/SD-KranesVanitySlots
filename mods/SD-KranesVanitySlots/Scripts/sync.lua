local Codec = require("codec")
local Render = require("render")
local Catalog = require("catalog")

local Sync = {}
Sync.HELLO = "hello"

local say = Render.log
local dbg = Render.debug
local u = Render.util
local remote, peers, listeners = {}, {}, {}
local state = { store = nil, charId = nil, hooked = {}, looping = false, sent = false, got = false, failed = false, role = nil }
local MAX_RAW, MAX_KEYS, CLIP = 512, 16, 64
local LOOP_MS = 2000
local JOIN_DELAY_MS = 6000
local HELLO_TRIES = 15

local VALID = { [Sync.HELLO] = true }
for _, s in ipairs(Render.ORDER) do VALID[s] = true end

function Sync.accept(tbl, key, slot, look)
  if (tbl[key] and tbl[key][slot]) == look then return false end
  if not tbl[key] then
    local n = 0
    for _ in pairs(tbl) do n = n + 1 end
    if n >= MAX_KEYS then
      if not state.capLogged then state.capLogged = true say("sync: player cap reached, ignoring new player", key) end
      return false
    end
  end
  tbl[key] = tbl[key] or {}
  tbl[key][slot] = look
  if next(tbl[key]) == nil then tbl[key] = nil end
  return true
end

function Sync.pawnFor(pawns, key, keyOf)
  for _, p in ipairs(pawns) do
    if keyOf(p) == key then return p end
  end
end

function Sync.targets(peerNames, exceptName)
  local out = {}
  for name in pairs(peerNames) do
    if name ~= exceptName then out[#out + 1] = name end
  end
  table.sort(out)
  return out
end

function Sync.onReceive(fn) listeners[#listeners + 1] = fn end

local function keyOf(pawn)
  local ps = u.prop(pawn, "PlayerState")
  if not u.valid(ps) then return nil end
  local id = u.call(ps, "GetPlayerId")
  if type(id) ~= "number" then id = u.prop(ps, "PlayerId") end
  if type(id) == "number" then return tostring(math.floor(id)) end
end

local function ownKey()
  local pawn = Render.localPawn()
  return pawn and keyOf(pawn)
end

local function pawns() return FindAllOf("BP_PlayerCharacter_C") or {} end

local function role()
  local ok, r = pcall(function()
    local ksl = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary")
    local pc = Render.localPc()
    if not (u.valid(ksl) and pc) then return "unknown" end
    if ksl:IsStandalone(pc) == true then return "standalone" end
    local srv = ksl:IsServer(pc)
    if srv == true then return "host" end
    if srv == false then return "client" end
    return "unknown"
  end)
  r = ok and r or "unknown"
  if r ~= state.role then
    state.role = r
    if r ~= "unknown" and r ~= state.known then
      state.known = r
      Sync.reset()
    end
    if r == "host" or r == "client" then
      say("sync on, role", r)
      if not state.noted then
        state.noted = true
        dbg("sync: SDCoop dress re-runs on the own pawn every 2 s and skips remote pawns; remote looks are re-applied here every 2 s and after OnRep")
      end
    else say("sync off:", r, "(local vanity still works)") end
  end
  return r
end

local function peerName(pc) return tostring(u.call(pc, "GetFullName")) end

local function sendTo(pc, msg, down)
  local ok, err = pcall(function()
    if down then pc:ClientMessage(msg, FName("VS1"), 0.0) else pc:ServerExecRPC(msg) end
  end)
  if not state.sent then
    state.sent = true
    dbg("FIRST SEND", down and "host->client" or "client->host", msg, ok and "ok" or ("ERR " .. tostring(err)))
  end
  if not ok and not state.failed then
    state.failed = true
    say("send failed", err)
  end
end

local function emit(key, slot, look, exceptName)
  local msg = Codec.encode(key, slot, look)
  local r = role()
  if r == "host" then
    for _, name in ipairs(Sync.targets(peers, exceptName)) do
      local pc = peers[name]
      if not u.valid(pc) then peers[name] = nil else sendTo(pc, msg, true) end
    end
  elseif r == "client" then
    local pc = Render.localPc()
    if pc then sendTo(pc, msg, false) end
  end
end

function Sync.broadcast(slot, lookId)
  local ok, err = pcall(function()
    local key = ownKey()
    if not key then say("sync: no own player key, not sent") return end
    emit(key, slot, lookId)
  end)
  if not ok then say("sync broadcast", err) end
end

function Sync.resendAll(store, charId)
  local ok, sent = pcall(function()
    local key = ownKey()
    if not key then say("sync: no own player key, not sent") return false end
    local r = role()
    if (r ~= "host" and r ~= "client") then return false end
    if r == "client" then emit(key, Sync.HELLO, nil) end
    for _, slot in ipairs(Render.ORDER) do
      emit(key, slot, store:get(charId, slot))
    end
    return true
  end)
  if not ok then say("sync resendAll", sent) end
  return ok and sent == true
end

local function snapshot(pc)
  local key = ownKey()
  if key then
    for _, slot in ipairs(Render.ORDER) do
      sendTo(pc, Codec.encode(key, slot, state.store:get(state.charId, slot)), true)
    end
  end
  for k, slots in pairs(remote) do
    for slot, look in pairs(slots) do sendTo(pc, Codec.encode(k, slot, look), true) end
  end
end

local ensureLoop

local function senderKey(pc)
  local pawn = u.prop(pc, "Pawn")
  return pawn and u.valid(pawn) and keyOf(pawn) or nil
end

Sync.env = {
  ownKey = ownKey,
  senderKey = senderKey,
  hasLook = function(slot, look) return Catalog.has(Render.catalog(), slot, look) end,
  peerName = peerName,
  emit = emit,
  snapshot = snapshot,
}
Sync.remote, Sync.peers = remote, peers
Sync.role = role

function Sync.reset()
  for k in pairs(remote) do remote[k] = nil end
  for k in pairs(peers) do peers[k] = nil end
end

local function applyRemote(key, slot, look)
  local pawn = Sync.pawnFor(pawns(), key, keyOf)
  if pawn then Render.applyRemote(pawn, slot, look) end
end

function Sync.receive(raw, pc)
  local env = Sync.env
  if #raw > MAX_RAW then say("sync dropped oversize message", #raw, raw:sub(1, CLIP)) return end
  local key, slot, look = Codec.decode(raw)
  if not key then say("sync dropped:", slot, raw:sub(1, CLIP)) return end
  if not VALID[slot] then say("sync dropped unknown slot", slot:sub(1, CLIP)) return end
  if not state.got then
    state.got = true
    dbg("FIRST RECEIVE", pc and "client->host" or "host->client", raw)
  end
  local name
  if pc then
    name = env.peerName(pc)
    if not peers[name] then
      peers[name] = pc
      dbg("sync peer joined", name)
      env.snapshot(pc)
    elseif slot == Sync.HELLO then env.snapshot(pc) end
  end
  if slot == Sync.HELLO then return end
  if key == env.ownKey() then return end
  if pc and env.senderKey(pc) ~= key then say("sync dropped: key does not match sender", name) return end
  if look and not env.hasLook(slot, look) then say("sync dropped unknown look", slot, look:sub(1, CLIP)) return end
  if not Sync.accept(remote, key, slot, look) then return end
  if pc then env.emit(key, slot, look, name) end
  for _, fn in ipairs(listeners) do pcall(fn, key, slot, look) end
end

function ensureLoop()
  if state.looping then return end
  state.looping = true
  LoopAsync(LOOP_MS, function()
    if next(remote) == nil then state.looping = false return true end
    ExecuteInGameThread(function()
      pcall(function()
        local all = pawns()
        local live, any = {}, false
        for _, ps in ipairs(FindAllOf("PlayerState") or {}) do
          local id = u.call(ps, "GetPlayerId")
          if type(id) == "number" then live[tostring(math.floor(id))] = true any = true end
        end
        for key, slots in pairs(remote) do
          local pawn = Sync.pawnFor(all, key, keyOf)
          if not pawn then if any and not live[key] then remote[key] = nil end else
            local list
            for slot, look in pairs(slots) do
              if not list and Render.isHead(slot) then list = Render.scan(pawn) end
              Render.applyRemote(pawn, slot, look, list)
            end
          end
        end
      end)
    end)
    return false
  end)
end

local function text(p)
  local v = p and p:get()
  if type(v) == "string" then return v end
  return v and tostring(v:ToString()) or ""
end

local function installHooks()
  local P = "/Script/Engine.PlayerController:"
  if not state.hooked.down then
    state.hooked.down = pcall(RegisterHook, P .. "ClientMessage", function(_, s)
      pcall(function()
        local raw = text(s)
        if raw:sub(1, 4) == "VS1|" and role() == "client" then Sync.receive(raw) end
      end)
    end)
  end
  if not state.hooked.up then
    state.hooked.up = pcall(RegisterHook, P .. "ServerExecRPC", function(ctx, m)
      pcall(function()
        local raw = text(m)
        if raw:sub(1, 4) ~= "VS1|" then return end
        local pc = ctx:get()
        if u.valid(u.prop(pc, "NetConnection")) and role() == "host" then Sync.receive(raw, pc) end
      end)
    end)
  end
  if not (state.hooked.down and state.hooked.up) and not state.hookWarned then
    state.hookWarned = true
    say("sync: RPC hook missing, sync degraded", state.hooked.down, state.hooked.up)
  end
end

function Sync.init(store, charId)
  state.store, state.charId = store, charId
  Sync.onReceive(function(key, slot, look)
    applyRemote(key, slot, look)
    ensureLoop()
  end)
  Render.onRemote = function(pawn, slot)
    local look = remote[keyOf(pawn)] and remote[keyOf(pawn)][slot]
    if look then Render.applyRemote(pawn, slot, look) end
  end
  installHooks()
  pcall(RegisterHook, "/Script/Engine.PlayerController:ClientRestart", function()
    installHooks()
    state.helloGen = (state.helloGen or 0) + 1
    local gen, tries, sent = state.helloGen, 0, false
    local skip = math.ceil(JOIN_DELAY_MS / LOOP_MS)
    LoopAsync(LOOP_MS, function()
      tries = tries + 1
      if sent or gen ~= state.helloGen or tries > HELLO_TRIES + skip then return true end
      if tries > skip then ExecuteInGameThread(function() sent = Sync.resendAll(store, charId) end) end
      return false
    end)
  end)
end

return Sync
