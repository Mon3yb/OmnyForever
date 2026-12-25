local H = require("harness")

print("Comm (the client's side of the Line)")

-- A client with only what o gives it; Forever may lack any of the functions.
local GLOBALS = { "C_ChatInfo", "CreateFrame", "ERR_CHAT_PLAYER_NOT_FOUND_S", "ChatFrame_AddMessageEventFilter", "ChatFrameUtil", "IsInGroup", "IsInRaid", "issecretvalue", "Ambiguate" }
local function client(o)
  local c = { t = 100, sent = {}, heard = {}, events = {} }
  for _, name in ipairs(GLOBALS) do _G[name] = nil end
  for name, value in pairs(o.globals or {}) do _G[name] = value end
  if o.api then
    _G.C_ChatInfo = { SendAddonMessage = function(_, text, channel, target)
      if c.lock then return 11 end
      c.sent[#c.sent + 1] = channel .. " " .. (target or "-") .. " " .. text
      return o.result and o.result() or 0
    end, RegisterAddonMessagePrefix = function() return 0 end }
    if o.asks then _G.C_ChatInfo.InChatMessagingLockdown = function() return c.lock == true end end
  end
  _G.CreateFrame = function()
    local f = {}
    function f.RegisterEvent(_, event)
      if o.knows ~= nil and not o.knows[event] then error("unknown event") end
      c.events[event] = true
    end
    function f.SetScript(_, _, fn) c.fire = function(event, ...) if c.events[event] then fn(f, event, ...) end end end
    return f
  end
  local ns = H.loadAll()
  ns.Game = { Now = function() return c.t end, InInstance = function() return false end }
  assert(loadfile("Adapter/Comm.lua"))("OmnyForever_Arcade", ns)
  c.Comm = ns.Comm
  c.Comm.Init(function(channel, from, text) c.heard[#c.heard + 1] = channel .. " " .. from .. " " .. text end)
  return c
end

H.test("a client with nothing at all: no error, nothing sent", function()
  local c = client({ knows = { CHAT_MSG_ADDON = true } })
  c.Comm.Whisper("Bob Stone", "2|PING")
  c.Comm.Quietly("Bob Stone", "k", "2|PING")
  c.Comm.Reach("k", "x", {}, true, true)
  H.eq(c.Comm.Group("2|PING"), false)
  c.Comm.Pump()
  c.Comm.Flush()
  H.eq({ #c.sent, c.Comm.registered, c.Comm.watching, c.Comm.restrictions }, { 0, "no C_ChatInfo", false, false })
  H.ok(c.Comm.Describe():find("open"))
  c.fire("CHAT_MSG_ADDON", "OmnyArcade", "2|PONG|ready", "WHISPER", "Bob Stone-Realm")
  c.fire("CHAT_MSG_ADDON", "Other", "x", "WHISPER", "Bob Stone")
  H.eq({ c.heard, c.Comm.line:State("Bob Stone") }, { { "WHISPER Bob Stone 2|PONG|ready" }, "here" })
end)

H.test("whispers at once, the group's states with the next Pump, the newest of a key", function()
  local c = client({ api = true, globals = { IsInGroup = function() return true end } })
  c.Comm.Reach("a", "a1", {}, true, true)
  c.Comm.Reach("a", "a2", {}, true, true)
  c.Comm.Whisper("Bob Stone", "hello")
  H.eq(c.sent, { "WHISPER Bob Stone hello" })
  c.Comm.Pump()
  H.ok(c.Comm.Group("2|PING"))
  H.eq(c.sent, { "WHISPER Bob Stone hello", "PARTY - a2", "PARTY - 2|PING" })
end)

H.test("a message refused by a lockdown goes out when that is over, with or without the event", function()
  for _, o in ipairs({ { api = true }, { api = true, asks = true }, { api = true, asks = true, knows = { CHAT_MSG_ADDON = true } } }) do
    local c = client(o)
    c.lock = true
    c.Comm.Whisper("Bob Stone", "2|LOCK")
    for _ = 1, 100 do c.t = c.t + 0.1 c.Comm.Pump() end
    H.eq(#c.sent, 0)
    H.ok(c.Comm.Describe():find("locked"))
    c.lock = false
    c.fire("ADDON_RESTRICTION_STATE_CHANGED", 5, 0)
    if not o.knows then
      c.Comm.Pump()
      H.eq(#c.sent, 1, "at once by the event")
    end
    for _ = 1, 11 do c.t = c.t + 0.1 c.Comm.Pump() end
    H.eq(c.sent, { "WHISPER Bob Stone 2|LOCK" })
  end
end)

H.test("'No player named': noticed and hidden for whom we have just whispered, nobody else", function()
  for _, newer in ipairs({ true, false }) do
    local filter
    local function add(event, fn) if event == "CHAT_MSG_SYSTEM" then filter = fn end end
    local c = client({ api = true, globals = { ERR_CHAT_PLAYER_NOT_FOUND_S = "No player named '%s' is currently playing.",
      ChatFrame_AddMessageEventFilter = not newer and add or nil, ChatFrameUtil = newer and { AddMessageEventFilter = add } or nil,
      issecretvalue = function(v) return v == "secret" end } })
    local bob, ann = "No player named 'Bob Stone' is currently playing.", "No player named 'Ann Lee' is currently playing."
    H.eq({ filter(nil, "CHAT_MSG_SYSTEM", bob), filter(nil, "CHAT_MSG_SYSTEM", "secret"), filter(nil, "CHAT_MSG_SYSTEM", nil) }, { false, false, false })
    c.Comm.Whisper("Bob Stone", "2|PING")
    c.fire("CHAT_MSG_SYSTEM", ann)
    c.fire("CHAT_MSG_SYSTEM", "secret")
    c.fire("CHAT_MSG_SYSTEM", bob)
    H.eq({ c.Comm.line:State("Bob Stone"), c.Comm.line:State("Ann Lee") }, { "offline", "unknown" })
    H.eq({ filter(nil, "CHAT_MSG_SYSTEM", bob), filter(nil, "CHAT_MSG_SYSTEM", ann), filter(nil, "CHAT_MSG_SYSTEM", "You are now AFK.") }, { true, false, false })
    c.t = c.t + 10.5
    H.eq(filter(nil, "CHAT_MSG_SYSTEM", bob), false, "the player's own whisper later")
  end
end)

for _, name in ipairs(GLOBALS) do _G[name] = nil end
