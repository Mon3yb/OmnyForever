-- Smoke test on Retail: the client stub and the second player of tests/smoke.lua, answering as Retail does: names
-- with realms, whispers that only get to my realm and the connected ones, a chat of its own for the group finder's
-- groups. Once with Bob on my realm, once on another one.
-- Run from the Module folder: luajit tests/retail.lua
local HOME, FAR = "ArgentDawn", "TwistingNether"

local function replaced(text, from, to, least)
  local n
  text, n = text:gsub(from:gsub("%p", "%%%0"), (to:gsub("%%", "%%%%")))
  assert(n >= (least or 1), "tests/smoke.lua has changed, not found: " .. from)
  return text
end

local source = {}
for line in io.lines("tests/smoke.lua") do
  line = line:gsub("\r$", "")
  if line == 'io.write("Smoke\\n")' then source.done = true break end
  source[#source + 1] = line
end
assert(source.done, "tests/smoke.lua has changed: its client stub ends elsewhere")
source = table.concat(source, "\n")

local CHECKS = [==[
local bob, far = RETAIL.bob, RETAIL.far
local N, Comm = ns.Names, ns.Comm
io.write("Retail, Bob ", far and "on another realm" or "on my realm", "\n")
check(App.me == "Omny-ArgentDawn" and N.realms and ns.Style.Short(App.me) == "Omny", "I am Name-Realm, shown without the realm")
check(prefixes[Comm.PrefixOf(App.me)] and #Comm.PrefixOf(App.me) <= 16, "my own prefix is registered and short enough")

-- Not in a group.
local typed = far and "bob-twisting nether" or "bob"
local before = #sent
oa("invite " .. typed)
run(1)
if far then
  check(said("another realm") and #sent == before and not App.tables:Table(), "an invitation to another realm: says why not, sends nothing")
  oa("duel " .. typed)
  run(1)
  check(said("another realm") and #sent == before and App.session.phase == "idle", "nor a Challenge")
else
  check(App.invites:To(bob) and sent[#sent].channel == "WHISPER" and sent[#sent].target == bob, "an invitation to a typed name goes to Bob of my realm")
  App.LeaveNight()
  run(1)
end
_G.C_FriendList = { GetNumFriends = function() return 2 end, GetFriendInfoByIndex = function(i)
  return ({ { name = "Amy", className = "Mage", connected = true }, { name = "Zed-TwistingNether", className = "Mage", connected = true } })[i] end,
  IsIgnored = function(name) return name == "Ivy" or name == "Kim-TwistingNether" end }
_G.C_BattleNet = { GetFriendAccountInfo = function(i) return { gameAccountInfo = ({ { isOnline = true, wowProjectID = 1, characterName = "Bea", realmName = "Area 52", className = "Mage" },
  { isOnline = true, wowProjectID = 1, characterName = "Noa", className = "Mage" } })[i] } end }
_G.BNGetNumFriends = function() return 2 end
local friends = {}
for _, f in ipairs(ns.Game.Friends()) do friends[#friends + 1] = f.name .. (f.unreachable and " far" or "") end
check(table.concat(friends, ", ") == "Amy-ArgentDawn, Zed-TwistingNether far, Bea-Area52", "friends: mine, another realm, a connected one; without a realm nobody")
check(ns.Game.IsIgnored("Ivy-ArgentDawn") and ns.Game.IsIgnored("Kim-TwistingNether") and not ns.Game.IsIgnored("Ivy-TwistingNether"), "ignored: with or without the realm, nobody of the same name elsewhere")
_G.C_FriendList, _G.C_BattleNet, _G.BNGetNumFriends = nil, nil, nil

-- In a group: the whole Duel, whatever way the messages take.
inGroup = true
fireEvent("GROUP_ROSTER_UPDATE")
run(1)
local member = App.Members()[1]
check(member.name == bob and (member.far == true) == far, "Bob is in my group")
before = #sent
oa("duel cards")
run(2)
check(App.session.phase ~= "idle" and App.session.opponent == bob, "a Challenge to my target")
playThrough(600)
check(App.session.phase == "over" and (App.session.result == "win" or App.session.result == "loss" or App.session.result == "draw"), "a whole Duel is played: " .. tostring(App.session.result))
check(RETAIL.lost == 0 and #sent > before + 5 and (RETAIL.addressed > 5) == far, "no whisper of it was lost: " .. RETAIL.addressed .. " went over the group to him alone")

-- Groups of the group finder.
RETAIL.instance = true
RETAIL.channels = {}
oa("night murlocs")
run(3)
check(RETAIL.channels.INSTANCE_CHAT and not RETAIL.channels.PARTY and not RETAIL.channels.RAID, "a group of the group finder: its own channel, never the party's")
local got = 0
App.lobby.answers = {}
fireEvent("CHAT_MSG_ADDON", "OmnyArcade", ns.Protocol.Encode("PING"), "INSTANCE_CHAT", bob)
run(1)
for _, m in ipairs(sent) do if m.text:find("|PONG|", 1, true) then got = got + 1 end end
check(got > 0, "and what comes over it is answered")
local seated = BobTables:List()[1]
check(seated and seated.host == "Omny-ArgentDawn", "Bob sees my game night")
BobTables:Sit(seated.id)
run(3)
check(ns.Tables.SeatOf(App.tables:Table(), bob), "and takes a seat")
check(RETAIL.lost == 0, "nothing was whispered to where no whisper gets")
]==]

local function play(realm)
  local bob, far = "Bob-" .. realm, realm ~= HOME
  local R = { bob = bob, far = far, lost = 0, addressed = 0, instance = false, channels = {} }
  _G.RETAIL = R
  _G.OmnyArcadeDB, _G.OmnyForeverDB = nil, nil
  _G.WOW_PROJECT_ID, _G.WOW_PROJECT_MAINLINE, _G.LE_PARTY_CATEGORY_INSTANCE = nil, 1, 2
  _G.GetBuildInfo = function() return "12.1.7", "71586", "", 120107 end
  _G.GetNormalizedRealmName = function() return HOME end
  _G.C_AutoComplete = { GetAutoCompleteRealms = function() return { HOME, "Area52" } end }
  _G.WOW_PROJECT_ID = 1
  local mine -- the prefix only I listen to
  -- What far Bob whispers comes over the group, too.
  function R.event(event, prefix, text, channel, sender)
    if event == "CHAT_MSG_ADDON" and far and channel == "WHISPER" and sender == bob then return event, mine, text, R.instance and "INSTANCE_CHAT" or "PARTY", sender end
    if event == "CHAT_MSG_ADDON" and channel == "PARTY" and R.instance then channel = "INSTANCE_CHAT" end
    return event, prefix, text, channel, sender
  end
  function R.wrap(ns)
    mine = ns.Comm.PrefixOf("Omny-" .. HOME)
    local his, send = ns.Comm.PrefixOf(bob), C_ChatInfo.SendAddonMessage
    C_ChatInfo.SendAddonMessage = function(prefix, text, channel, target)
      R.channels[channel] = true
      if channel == "WHISPER" and target ~= "Omny-" .. HOME and far then
        R.lost = R.lost + 1
        return 0
      elseif prefix == his then
        assert(far and channel ~= "WHISPER" and not target, "addressed only to who needs it, over the group")
        R.addressed = R.addressed + 1
        return send("OmnyArcade", text, "WHISPER", bob)
      end
      return send(prefix, text, channel == "INSTANCE_CHAT" and "PARTY" or channel, target)
    end
  end
  local text = source
  text = replaced(text, 'return "Omny", "Bonk"', 'return "Omny"')
  text = replaced(text, 'return "Bob", "Stone"', 'return "Bob"' .. (far and ', "' .. realm .. '"' or ""))
  text = replaced(text, "Omny Bonk", "Omny-" .. HOME, 5)
  text = replaced(text, "Bob Stone", bob, 5)
  text = replaced(text, "_G.IsInGroup = function() return inGroup end", "_G.IsInGroup = function(kind) return inGroup and (kind ~= 2 or RETAIL.instance) end")
  text = replaced(text, "local function fireEvent(event, ...)", "local fireEvent\nlocal function fireNow(event, ...)")
  text = replaced(text, "local bobNs = {}", "fireEvent = function(...) return fireNow(RETAIL.event(...)) end\nlocal bobNs = {}")
  text = replaced(text, "local mail = {}", 'bobNs.Names.realms = true\nbobNs.Names.Home = function() return "' .. realm .. '" end\nlocal mail = {}')
  text = replaced(text, "local App = ns.App\n", "local App = ns.App\nRETAIL.wrap(ns)\n")
  assert(loadstring(text .. "\n" .. CHECKS, "=retail"))()
end

play(HOME)
play(FAR)
io.write("\nretail smoke passed\n")
