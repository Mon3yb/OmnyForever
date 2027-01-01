local H = require("harness")

-- Chat lines a Printer sends to the default chat frame.
local function captureChat()
  local lines = {}
  _G.DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) lines[#lines + 1] = m end }
  return lines
end

print("Print")

H.test("a Module's Printer puts its coloured name in front of the text", function()
  local Core = H.loadCore()
  local chat = captureChat()
  local say = Core.Printer("BetaCarrot", "ff9933")
  say("on.")
  H.eq(chat, { "|cffff9933BetaCarrot|r: on." })
end)

print("Style")

local PINK = { 1.0, 0.4, 0.8 }

H.test("a Module's Style has the Module's accent on the shared base colours", function()
  local Core = H.loadCore()
  local C = Core.NewStyle({ accent = PINK }).COLOR
  H.eq(C.accent, PINK)
  H.eq(C.bg, Core.Style.COLOR.bg, "same base as the Core")
  H.eq(C.text, Core.Style.COLOR.text, "same text colour as the Core")
end)

H.test("the Core's own Style is ice blue (#8CD3F5), whatever accent a Module picks", function()
  local Core = H.loadCore()
  Core.NewStyle({ accent = PINK })
  H.eq(Core.Style.COLOR.accent, { 0.549, 0.827, 0.961 })
end)

H.test("Coins colours the g / s / c letters of a money text", function()
  local Style = H.loadCore().NewStyle({ accent = PINK })
  H.eq(Style.Coins("1g 20s 5c"), "1|cffffd100g|r 20|cffc7c7cfs|r 5|cffeda55fc|r")
end)

H.test("Coins leaves letters alone that are not after a digit or are part of a word", function()
  local Style = H.loadCore().Style
  H.eq(Style.Coins("Craft cost (4gs)"), "Craft cost (4gs)")
end)

print("Debug Window text")

H.test("DebugPlain drops colours and textures and writes a link as its text and link data", function()
  local Core = H.loadCore()
  H.eq(Core.DebugPlain("|cffffffff|Hitem:2589::::::::60:::::|h[Linen Cloth]|h|r x2 |T123:0|t ok"),
    "[Linen Cloth] (item:2589::::::::60:::::) x2  ok")
  H.eq(Core.DebugPlain(42), "42")
end)

H.test("DebugPlain drops Forever's named link colours too", function()
  local Core = H.loadCore()
  H.eq(Core.DebugPlain("|cnIQ2:|Hcurrency:3469:0|h[Tarnished Undermine Real]|h|r x1"),
    "[Tarnished Undermine Real] (currency:3469:0) x1")
end)

H.test("without the Debug Window's files (updated, reloaded, client not restarted) the lines go to chat", function()
  local Core = H.loadCore()
  local chat, old = {}, _G.print
  _G.print = function(line) chat[#chat + 1] = line end
  local ok, err = pcall(Core.Debug, "GoldDigger", "OmnyForever_GoldDigger", function(line) chat[#chat + 1] = "GD " .. line end,
    function(print, a) print("  a = " .. a) end, "x")
  _G.print = old
  H.eq(ok, true, tostring(err))
  H.eq(chat, { "GD debug", "  a = x" })
end)

H.test("DebugPlain never reads a secret value", function()
  local Core = H.loadCore()
  local secret = {}
  _G.issecretvalue = function(v) return v == secret end
  H.eq(Core.DebugPlain(secret), "<secret>")
  H.eq(Core.DebugPlain("fine"), "fine")
  _G.issecretvalue = nil
end)

H.test("DebugLines collects what the command prints, line by line, with its arguments", function()
  local Core = H.loadCore()
  local lines = Core.DebugLines(function(print, a, b)
    print("  a = " .. a, b)
    print("two\nlines")
  end, "x", "y")
  H.eq(lines, { "  a = x y", "two", "lines" })
end)

H.test("an error in the command keeps the lines before it and ends with an ERROR line", function()
  local Core = H.loadCore()
  local lines = Core.DebugLines(function(print)
    print("first")
    error("boom", 0)
  end)
  H.eq(lines, { "first", "ERROR: boom" })
end)

H.test("DebugHeader names the Module, its version, the client and the time", function()
  local Core = H.loadCore()
  H.eq(Core.DebugHeader({ title = "GoldDigger", version = "0.14.0", build = "1.60.1.71346", interface = "16001",
    time = "2026-12-18 15:00:00" }), "GoldDigger debug, version 0.14.0, client 1.60.1.71346 (16001), 2026-12-18 15:00:00")
  H.eq(Core.DebugHeader({ title = "Omny Forever" }), "Omny Forever debug")
  H.eq(Core.DebugHeader({ title = "LootBoss", version = "0.3.1", core = "0.4.1" }), "LootBoss debug, version 0.3.1, Core 0.4.1")
end)

print("Flavor")

H.test("only Retail has realms and is called Retail Edition; Forever and an unknown client are Forever", function()
  local function flavor(id, interface)
    _G.WOW_PROJECT_ID, _G.WOW_PROJECT_MAINLINE = id, 1
    _G.GetBuildInfo = interface and function() return "x", "1", "d", interface end or nil
    local f = H.loadCore().Flavor
    _G.WOW_PROJECT_ID, _G.WOW_PROJECT_MAINLINE, _G.GetBuildInfo = nil, nil, nil
    return { f.realms, f.subtitle }
  end
  H.eq(flavor(1, 120107), { true, "Retail Edition" })
  for _, c in ipairs({ { 18, 16001 }, { 1, 16001 }, { 1 }, {} }) do H.eq(flavor(c[1], c[2]), { false, "Your WoW Forever AddOns" }) end
end)
