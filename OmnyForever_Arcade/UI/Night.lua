-- Arcade: the view Game night of the Module Tab (Core/Tables.lua). On top the five seats, below them the
-- games one can play together (left) and the panel (right), which always shows the one thing that is on:
-- nobody has started a night, somebody else has, the host picks and sets a game, a round is called, it
-- runs, how it ended. A click on a poster picks that game when I am the host, else it offers to suggest it.
local _, ns = ...

local Style, Panel, Shelf, SetupStep, Tables, Setup, Games, Duels, Places =
  ns.Style, ns.Panel, ns.Shelf, ns.SetupStep, ns.Tables, ns.Setup, ns.Games, ns.Duels, ns.Places
local C = Style.COLOR
local floor, concat = math.floor, table.concat

local Night = {}
ns.Night = Night

local SEAT_H, SEAT_GAP, SIDE_W, BELOW = 46, 8, 76, 12
local FACE_X = 50 -- where the words of a seat start, beside the icon
local GOLD = { 1, 0.808, 0.447 }
local FREE = { 0.075, 0.090, 0.114, 1 }
local MINE = { 0.161, 0.125, 0.224, 1 }
local SHORT = { boom = "Boomtown", hockey = "Air Hockey", shove = "Shove Off", tictactoe = "Tic-Tac-Toe", cards = "Class Duel" }
Night.SHORT = SHORT
local LINE = { murlocs = "2 to 5  ·  Card shedding", group = "2 to 5  ·  Same deal", demon = "2 to 5  ·  Fast" }

local view, shelf, panel, step, menu
local seats = {}
local sit, leave
local look -- the game a guest looks at, to suggest it
local seen -- the id of the round whose result the host has seen enough of
local picked -- the night looked at while I am in none

local short = Style.Short
local function App() return ns.App end
local function same(a, b) return ns.Session.SameName(a, b) end
local function first(name) return short(name):match("^%S+") or name end

-- A player as this view writes the name: "You", in class colour, "Dummy 1".
local function classOf(name)
  if same(name, App().me) then return ns.Game.Class() end
  for _, member in ipairs(App().Members()) do if same(member.name, name) then return member.class end end
end
local function named(name, brief)
  if same(name, App().me) then return "You" end
  if Tables.IsDummy(name) then return (name:gsub("[<>]", "")) end
  return Style.PlayerName(brief and first(name) or short(name), classOf(name))
end
Night.Named = named

local function gameText(T) return T.game or T.key end

-- The seats --------------------------------------------------------------------------------------------

local OUT = { x = "Sits out", c = "In combat", a = "Away", d = "In a Challenge" }

-- What somebody in the night does: words and colour.
local function doing(T, i)
  local seat, m = T.seats[i], App().tables:Match()
  if seat.left then return "Has left", C.faint end
  if OUT[seat.num] then return OUT[seat.num], C.amber end
  if T.state == "run" and m and m.table == T.id and m.round == T.round and not m.over then
    for n, name in ipairs(m.names) do
      if same(name, seat.name) then
        if not m.pairs then return "Playing", C.hp end
        for k, p in ipairs(Duels.List(m)) do if (p[1] == n or p[2] == n) and m.res[k] == "-" then return "Playing", C.hp end end
        return "Waiting", C.dim
      end
    end
    return "Next round", C.dim
  end
  return "In", seat.num == "-" and C.dim or C.hp
end

local function seatMenu(b)
  local t, name = App().tables, b.name
  local T = t:Table()
  if T and T.mine and not name then
    if T.state ~= "gone" then t:AddDummy() end
    return
  end
  if not name then
    if not T and b.night then App().JoinNight(b.night) end
    return
  end
  if same(name, App().me) then return end
  local items = {}
  if not Tables.IsDummy(name) then
    items[1] = { text = "See the scores", onClick = function() ns.Scores.ShowPlayer(name) end }
    if T and T.mine then items[2] = { text = "Make host", onClick = function() t:MakeHost(name) end } end
  end
  if T and T.mine then items[#items + 1] = { text = "Take the seat away", onClick = function() t:Remove(name) end } end
  if items[1] then menu:Open(b, items, 150) end
end

local function newSeat()
  local b = CreateFrame("Button", nil, view)
  b.fill = Style.Fill(b, C.panel)
  b.border = Style.Border(b, C.line)
  Style.Highlight(b, 0.10)
  b.stripe = Style.Rect(b, C.accent, "ARTWORK")
  b.stripe:SetPoint("TOPLEFT")
  b.stripe:SetPoint("BOTTOMLEFT")
  b.stripe:SetWidth(3)
  b.who = Style.Text(b, "GameFontHighlight", C.text)
  b.face = ns.Avatar.New(b, 32)
  b.face:SetPoint("LEFT", 10, 0)
  b.who:SetPoint("TOPLEFT", FACE_X, -8)
  b.state = Style.Text(b, "GameFontHighlightSmall", C.dim)
  b.state:SetPoint("BOTTOMLEFT", FACE_X, 8)
  b.crown = b:CreateTexture(nil, "ARTWORK")
  ns.Art.Set(b.crown, "Crown")
  b.crown:SetSize(13, 10)
  b.crown:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 1)
  b.wins = Style.Text(b, "GameFontHighlight", GOLD)
  b.wins:SetPoint("BOTTOMRIGHT", -9, 6)
  b.crown:SetPoint("RIGHT", b.wins, "LEFT", -4, 0)
  for _, fs in ipairs({ b.who, b.state }) do
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
  end
  b:SetScript("OnClick", seatMenu)
  b:SetScript("OnEnter", function(self) if self.name then ns.Avatar.Tooltip(self, self.name) end end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return b
end

local function fillSeat(b, def)
  b.name, b.night = def.name, def.night
  b.face:SetShown(def.name ~= nil)
  local x = def.name and FACE_X or 11
  if b.x ~= x then
    b.x = x
    b.who:SetPoint("TOPLEFT", x, -8)
    b.state:SetPoint("BOTTOMLEFT", x, 8)
  end
  if def.name then
    b.face:SetPlayer(def.name)
    b.face:SetAlpha(def.pale and 0.6 or 1)
    ns.Avatar.Fit(b.who, named(def.name), named(def.name, true), b.w - x - 6)
  else b.who:SetText(def.who or "Free seat") end
  b.who:SetWidth(b.w - x - 6)
  local ink = def.name and not def.pale and C.text or C.faint
  b.who:SetTextColor(ink[1], ink[2], ink[3])
  b.who:SetAlpha(def.pale and 0.6 or 1)
  b.state:SetText(def.state or "")
  b.state:SetTextColor((def.color or C.dim)[1], (def.color or C.dim)[2], (def.color or C.dim)[3])
  local me = def.name and same(def.name, App().me)
  local fill = not def.name and FREE or me and not def.pale and MINE or C.panel
  b.fill:SetVertexColor(fill[1], fill[2], fill[3], 1)
  b.stripe:SetShown(def.name ~= nil)
  if def.name then
    local hex = ns.Game.ClassColor(classOf(def.name))
    local c = hex and { tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255, tonumber(hex:sub(7, 8), 16) / 255 } or C.dim
    b.stripe:SetVertexColor(c[1], c[2], c[3], def.pale and 0.5 or 1)
  end
  local wins = def.wins or 0
  b.crown:SetShown(wins > 0)
  b.wins:SetShown(wins > 0)
  b.wins:SetText(tostring(wins))
  b.state:SetWidth(b.w - x - 8 - (wins > 0 and 34 or 0))
end

-- What stands below a name: there is room for one word beside the icon, and the host is the host first.
local function seatWords(T, name, words, color)
  if same(name, T.host) and (words == "In" or words == "Joined") then return "Host", C.accent end
  return words, color
end

-- Before a night: who could join. Members with Omny Arcade first.
local function candidates()
  local list, now = { { name = App().me, state = "Has Arcade" } }, ns.Game.Now()
  for _, member in ipairs(App().Members()) do
    local status = App().lobby:Status(member.name, now)
    if #list < Tables.SEATS and status ~= "none" and status ~= "asking" and status ~= "version" then
      list[#list + 1] = { name = member.name, state = "Has Arcade", pale = true }
    end
  end
  return list
end

local function refreshSeats(T, inNight)
  local list = {}
  if T then
    for i, seat in ipairs(T.seats) do
      local words, color = doing(T, i)
      if Tables.IsDummy(seat.name) and words == "In" then words, color = "Always in", C.dim end
      if not inNight then words, color = "Joined", C.hp end
      words, color = seatWords(T, seat.name, words, color)
      list[i] = { name = seat.name, state = words, color = color, wins = seat.wins }
    end
    for i = #list + 1, Tables.SEATS do
      list[i] = { state = inNight and T.mine and "+ Training Dummy" or not inNight and "Click to join" or "", night = T.id }
    end
  else list = candidates() end
  for i, b in ipairs(seats) do fillSeat(b, list[i] or { state = "" }) end
  sit:SetShown(inNight)
  leave:SetShown(inNight)
  sit.label:SetText(App().tables:Out() and "I am back" or "Sit out")
end

local function placeSeats(w, inNight)
  local room = w - (inNight and SIDE_W + SEAT_GAP or 0)
  local key = w .. tostring(inNight)
  if seats.laid == key then return end
  seats.laid = key
  local each = floor((room - (Tables.SEATS - 1) * SEAT_GAP) / Tables.SEATS)
  for i, b in ipairs(seats) do
    b.w = each
    b:SetSize(each, SEAT_H)
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", (i - 1) * (each + SEAT_GAP), 0)
  end
end

-- What the panel shows ------------------------------------------------------------------------------------

local function capital(text) return text:sub(1, 1):upper() .. text:sub(2) end

-- What the options of a game are, for those who only read them; the unusual ones in amber.
local function optionLines(text, T)
  local key, set = Setup.Read(text)
  local lines = { { head = "OPTIONS" } }
  if Tables.GameOf(key).duel and #T.seats >= 3 then lines[2] = { left = "Who plays", right = Tables.Who(T) == "p" and "All at once" or "Winner stays", color = C.text } end
  for _, o in ipairs(Setup.OPTIONS[key]) do
    lines[#lines + 1] = { left = o.name, right = o.label(set[o.field]), color = set[o.field] ~= o.usual and C.amber or C.dim }
  end
  return lines
end

local function blurbOf(key) return (Tables.GAMES[key] or Games.Get(key)).blurb end

local function meanwhile()
  local solved = ns.Book.Daily(ns.Solo.Today())
  panel:Second(solved and "Play Solitaire meanwhile" or "Play today's Daily meanwhile", function() ns.SolitaireWindow.Show(not solved and "daily" or nil) end)
end

-- The dead button of somebody who waits, or the way back in. true: it is that.
local function outNow()
  local out = App().tables:Out()
  if out == "x" or out == "idle" then
    panel:Act("I am back", "You sit out until you click here.", "go", function() App().tables:SitOut(false) end)
  elseif out then
    panel:Act(OUT[out], out == "c" and "Rounds skip you until the fight is over." or out == "a" and "Rounds skip you while you are away (/afk)."
      or "Rounds skip you until your Challenge is over.", "off")
  end
  return out ~= nil
end

local function nobody()
  panel:Head("GAME NIGHT", "Play with your group", "For two to five from your party or raid.")
  local white = function(text) return Style.Colored(text, C.text) end
  panel:Lines({
    { text = "1.  " .. white("Start it.") .. " Your group gets one line in the chat, no popup." },
    { text = "2.  " .. white("Others join") .. " with one click and stay in." },
    { text = "3.  " .. white("You pick a game,") .. " then another one, for as long as you like." },
    { text = "Alone? Click a free seat afterwards, and a Training Dummy sits down." },
  })
  panel:Act("Start a game night", "No need to choose a game yet.", "go", App().StartNight)
end

-- The nights of others: the one looked at, else the first with a free seat.
local function foreign(list)
  local T = list[1]
  for _, one in ipairs(list) do if one.id == picked then T = one end end
  return T
end

local function others(list, T)
  local playing = T.state == "run"
  panel:Head("IN YOUR GROUP", first(T.host) .. "'s game night", playing and "They are playing " .. Tables.GameName(T.key) .. " right now."
    or T.key and "Next: " .. App().GameWords(T.game) .. "." or "No game picked yet.", T.game)
  local lines = {}
  if #list > 1 then
    lines[1] = { head = "GAME NIGHTS IN YOUR GROUP" }
    for _, one in ipairs(list) do
      lines[#lines + 1] = { left = named(one.host), right = #one.seats .. " of " .. Tables.SEATS, chosen = one == T, click = function()
        picked = one.id
        ns.Tab.Refresh()
      end }
    end
  end
  lines[#lines + 1] = { head = "WHO IS THERE" }
  for _, seat in ipairs(T.seats) do
    lines[#lines + 1] = { left = named(seat.name), right = same(seat.name, T.host) and "Host" or "", color = C.accent }
  end
  panel:Lines(lines)
  panel:Second("Start one of my own", App().StartNight)
  if #T.seats >= Tables.SEATS then return panel:Act("Join " .. short(T.host), "All five seats are taken.", "off") end
  panel:Act("Join " .. short(T.host), playing and "You get a seat now and play from the next round." or "You stay in for every round until you leave.", "go",
    function() App().JoinNight(T.id) end)
end

local function willPlay(T)
  local n = 0
  for _, seat in ipairs(T.seats) do if not OUT[seat.num] and not seat.left then n = n + 1 end end
  return n
end

local function startNote(T)
  local out, wait = {}, {}
  for _, seat in ipairs(T.seats) do
    if OUT[seat.num] then out[#out + 1] = named(seat.name, true) elseif seat.num == "-" and not seat.left then wait[#wait + 1] = named(seat.name, true) end
  end
  if out[1] then return "Without " .. concat(out, ", ") .. "." end
  return Games.Get(T.key) and T.key == "cards" and #T.seats > 2 and "Class Duel cannot be watched yet." or "Everybody is in."
end

local function startButton(T, word)
  if not Tables.CanStart(T) then return panel:Act(word, "It takes two. Wait for your group, or click a free seat for a Training Dummy.", "off") end
  panel:Act(word .. " with " .. willPlay(T), nil, "go", function() App().tables:Start() end)
end

-- The host's options, with who plays a game for two on top.
local function settingRows(T)
  local rows = SetupStep.Rows(T.key, function() App().tables:Pick(Setup.Next(T.key)) end)
  if Tables.GameOf(T.key).duel and #T.seats >= 3 then
    local row = { name = "Who plays", hint = Tables.Who(T) == "s" and "the others wait their turn" or "", choices = {} }
    for i, def in ipairs({ { "p", "All at once" }, { "s", "Winner stays" } }) do
      row.choices[i] = { label = def[2], chosen = Tables.Who(T) == def[1], pick = function() App().tables:SetWho(def[1]) end }
    end
    table.insert(rows, 1, row)
  end
  return rows
end

local function wishLines(T)
  local lines = {}
  for _, list in ipairs({ Tables.ORDER, Tables.PAIRS }) do
    for _, key in ipairs(list) do
      local names = App().tables:Wishes(key)
      for i, name in ipairs(names) do names[i] = named(name, true) end
      if names[1] and key ~= T.key then
        lines[#lines + 1] = { left = Tables.GameName(key), right = concat(names, ", "), color = C.text, click = function() App().PickGame(key) end }
      end
    end
  end
  if lines[1] then table.insert(lines, 1, { head = "SUGGESTED" }) end
  return lines
end

local function hostPicks(T)
  if not T.key then
    panel:Head("YOU ARE THE HOST", "Pick a game", "Click a poster. You set the options before you start.")
    local lines = wishLines(T)
    table.insert(lines, 1, { text = #T.seats == 1 and "Your group has been told. You can wait for them, or click a free seat for a Training Dummy."
      or "Click a seat to hand the evening to somebody else, or to take the seat away." })
    panel:Lines(lines)
    return panel:Act("Start", "Pick a game first.", "off")
  end
  panel:Head("SET UP THE GAME", Tables.GameName(T.key), blurbOf(T.key), T.game)
  panel:Lines(nil)
  step.frame:Show()
  step:Resize(panel.inner, panel.room)
  step:Refresh(settingRows(T))
  startButton(T, "Start")
  if panel.button.look == "go" then panel.note:SetText(startNote(T)) end
end

local function guestReads(T)
  local host = short(T.host)
  if T.key then
    panel:Head("NEXT  ·  " .. first(T.host):upper() .. " SETS IT UP", Tables.GameName(T.key), blurbOf(T.key), T.game)
    panel:Lines(optionLines(gameText(T), T))
  else
    panel:Head("GAME NIGHT", first(T.host) .. "'s game night", host .. " picks the first game.")
    panel:Lines({ { text = "Click a poster to suggest a game.\n\nThe game opens by itself when " .. first(T.host) .. " starts it. You have five seconds then to sit out." } })
  end
  if not outNow() then panel:Act("You are in", T.key and host .. " starts the round. You can suggest another game." or "Nothing to do for you now.", "off") end
end

-- A guest looks at a game to suggest it.
local function suggest(T)
  panel:Head("SUGGEST A GAME", Tables.GameName(look), blurbOf(look), look)
  local lines, others_ = {}, App().tables:Wishes(look)
  local wished = App().tables.s.wish == look
  for _, name in ipairs(others_) do lines[#lines + 1] = { left = named(name), right = "suggests it", color = C.dim } end
  if lines[1] then table.insert(lines, 1, { head = "WHO WANTS IT" }) end
  panel:Lines(lines)
  panel:Second("Back", function() look = nil ns.Tab.Refresh() end)
  panel:Act(wished and "Take it back" or "Suggest it", wished and first(T.host) .. " sees your name on the poster." or "Your name stands on the poster then, for everybody to see.",
    wished and "stop" or "go", function() App().tables:Wish(look) end)
end

-- "Bob against Marigold", and how it stands.
local function pairLines(m)
  local lines = {}
  for i, p in ipairs(Duels.List(m)) do
    local a, b, res, info = m.names[p[1]], m.names[p[2]], m.res[i], m.info[i]
    local right = res == "-" and info[2] .. " : " .. info[3] or res == "d" and "a draw" or res == "x" and "called off"
      or (named(m.names[p[tonumber(res)]], true)) .. (same(m.names[p[tonumber(res)]], App().me) and " win" or " wins")
    lines[i] = { left = named(a, true) .. " against " .. (same(b, App().me) and "you" or named(b, true)), right = right, color = C.text, chosen = i == m.pair,
      click = App().CanWatch(i) and function() App().WatchPair(i) end or nil }
  end
  return lines
end

local function called(T)
  local secs = math.max(0, math.ceil(T.callAt - ns.Game.Now()))
  panel:Head("STARTS IN " .. secs .. " S", Tables.GameName(T.key), blurbOf(T.key), T.game)
  local lines, m = optionLines(gameText(T), T), App().tables:Match()
  if m and m.pairs and m.over and m.table == T.id and m.round == T.round - 1 then
    table.insert(lines, 1, { head = "LAST MATCH" })
    for i, line in ipairs(pairLines(m)) do
      line.click = nil
      table.insert(lines, i + 1, line)
    end
  end
  panel:Lines(lines)
  local out = App().tables:Out()
  if T.mine then
    panel:Second(out and "I am back" or "Without me", function() App().tables:SitOut(not out) end)
    return panel:Act("Stop", "Starts by itself with " .. willPlay(T) .. " players.", "stop", function() App().tables:StopCall() end)
  end
  if outNow() then return end
  panel:Act("Sit out", "It opens by itself. Without a click you play.", "stop", function() App().tables:SitOut(true) end)
end

local function standingLines(t, m)
  local lines = {}
  for i, x in ipairs(t:Standings()) do
    lines[i] = { left = x.place .. ".  " .. named(x.name), right = Places.Count(m, x), color = x.gone and C.faint or C.dim, chosen = x.seat == m.me }
  end
  return lines
end

local function nextLine(lines)
  if App().nextGame then
    lines[#lines + 1] = { head = "NEXT" }
    lines[#lines + 1] = { left = Tables.GameName(App().nextGame), right = "x", click = function() App().PickGame(App().nextGame) end }
  end
end

local function running(T, t, m)
  local words = Setup.Words(m.game)
  panel:Head("RUNNING", Tables.GameName(m.key), words and capital(words) .. "." or "With the usual options.", m.game)
  local lines = { { head = "RIGHT NOW" } }
  for _, line in ipairs(m.pairs and pairLines(m) or standingLines(t, m)) do lines[#lines + 1] = line end
  if m.pairs then
    local busy, waiting = {}, {}
    for _, p in ipairs(Duels.List(m)) do busy[p[1]], busy[p[2]] = true, true end
    for i, name in ipairs(m.names) do if not busy[i] then waiting[#waiting + 1] = { left = named(name) } end end
    if waiting[1] then lines[#lines + 1] = { head = m.who == "s" and "WAIT FOR THE WINNER" or "HAVE A BREAK" } end
    for _, line in ipairs(waiting) do lines[#lines + 1] = line end
  end
  nextLine(lines)
  panel:Lines(lines)
  if t:Playing() then return panel:Act("Show the game", T.mine and "Click a poster to have that game next." or "", "go", App().ShowGame) end
  for i in ipairs(m.pairs and Duels.List(m) or {}) do
    if App().CanWatch(i) and m.res[i] == "-" then
      meanwhile()
      return panel:Act("Watch", m.pair and "Your match is over, the others still play." or "You are in, but not in this match.", "go", function() App().WatchPair(i) end)
    end
  end
  if m.me and not m.pairs then return panel:Act("Show the game", m.quit and "You gave up. The others play on." or "", "go", App().ShowGame) end
  meanwhile()
  if not m.me and outNow() then return end
  panel:Act("One moment...", m.pairs and m.key == "cards" and "Class Duel cannot be watched yet." or "You play in the next round.", "off")
end

-- What the round has brought me, in a line.
local function gained(m)
  local gain = App().GainOf(m.id) or m.pair and App().GainOf(Duels.Id(m))
  if not gain or gain.early then return "" end
  return "+" .. gain.xp .. " XP" .. (gain.up and "  ·  " .. Style.Colored("Level " .. gain.level, C.accent) or "")
end

local function ended(T, t, m)
  local list = t:Standings()
  local best = {}
  for _, x in ipairs(list) do if x.place == 1 then best[#best + 1] = x end end
  local several = m.pairs and #Duels.List(m) > 1
  local title = several and "All matches are over" or #best > 1 and "A draw" or best[1] and (best[1].seat == m.me and "You win" or short(best[1].name:gsub("[<>]", "")) .. " wins")
    or list[1] and list[1].result == "draw" and "A draw" or "Called off"
  panel:Head("LAST ROUND  ·  " .. Tables.GameName(m.key):upper(), title, gained(m), m.game)
  local lines = m.pairs and pairLines(m) or standingLines(t, m)
  for _, line in ipairs(lines) do line.click = nil end
  if T.mine then for _, line in ipairs(wishLines({})) do lines[#lines + 1] = line end end
  panel:Lines(lines)
  if T.state == "run" then return panel:Act("One moment...", "", "off") end
  if T.mine then
    panel:Second("Change the options", function()
      seen = m.id
      ns.Tab.Refresh()
    end)
    startButton(T, "Again")
    if panel.button.look == "go" then panel.note:SetText("Same options. Or click a poster for another game.") end
    return
  end
  if not outNow() then panel:Act("You are in", short(T.host) .. " picks what comes next. Click a poster to suggest a game.", "off") end
end

-- What is on: "nobody", "others", "pick", "read", "suggest", "call", "run", "over", and the round it is about.
function Night.State()
  local t = App().tables
  local T, m = t:Table(), t:Match()
  if not T then return t:List()[1] and "others" or "nobody" end
  if look and (T.mine or T.state == "call" or not Tables.GameOf(look)) then look = nil end
  if T.state == "call" then return "call" end
  local ours = m and m.table == T.id
  if ours and T.state == "run" and not m.over then return look and "suggest" or "run", m end
  if look and look ~= T.key then return "suggest" end
  if ours and m.over and m.round >= T.round - 1 and seen ~= m.id and not (T.key and T.game ~= m.game) then return "over", m end
  return T.mine and "pick" or "read"
end

-- The posters --------------------------------------------------------------------------------------------

local function click(key)
  local t = App().tables
  local T, m = t:Table(), t:Match()
  if not T then
    if t:List()[1] then return App().Print("Join the game night first, then you can suggest games.") end
    if App().StartNight() then App().PickGame(key) end
    return
  end
  if not T.mine then
    look = look ~= key and key ~= T.key and key or nil
    return ns.Tab.Refresh()
  end
  if m and m.over then seen = m.id end
  App().PickGame(key)
end

local function refreshPosters(T, state, m)
  local now = state == "run" or T and T.state == "run" and m or nil
  for key, poster in pairs(shelf.posters) do
    local isNow = now and T.key == key
    local isNext = T and (App().nextGame == key or T.state ~= "run" and T.key == key and state ~= "over")
    local last = state == "over" and m.key == key
    poster:SetTag(isNow and "Now" or isNext and "Next" or last and "Last" or nil, not last)
    poster:SetChosen(T ~= nil and (look == key or not look and (isNow or isNext and not now) and true or false))
    local names = T and App().tables:Wishes(key) or {}
    for i, name in ipairs(names) do names[i] = same(name, App().me) and "You" or first(name) end
    poster:SetWish(names[1] and concat(names, ", ") or nil)
  end
end

-- The view -----------------------------------------------------------------------------------------------------

local function posters(list, small)
  local out = {}
  for i, key in ipairs(list) do
    out[i] = { key = key, name = small and SHORT[key] or Tables.GameName(key), line = LINE[key], art = key == "group" and "solitaire" or nil, share = key == "demon" and 0.62 or 1 }
  end
  return out
end

function Night.Build(parent)
  view = CreateFrame("Frame", nil, parent)
  for i = 1, Tables.SEATS do seats[i] = newSeat() end
  sit = Style.Button(view, "Sit out", SIDE_W, 20, function() App().tables:SitOut(not App().tables:Out()) end)
  sit:SetPoint("TOPRIGHT")
  leave = Style.Button(view, "Leave", SIDE_W, 20, function() App().LeaveNight() end)
  leave:SetPoint("TOPRIGHT", 0, -26)
  shelf = Shelf.New(view, { large = { head = "For everybody, 2 to 5", posters = posters(Tables.ORDER) },
    small = { head = "1v1, the others watch and wait their turn", posters = posters(ns.Games.Offered(Tables.PAIRS), true) }, click = click })
  shelf.frame:SetPoint("BOTTOMLEFT")
  panel = Panel.New(view)
  step = SetupStep.New(panel.body)
  step.frame:SetPoint("TOPLEFT")
  menu = Style.Menu(view)
  Night.panel, Night.shelf, Night.seats, Night.sit, Night.leave, Night.menu = panel, shelf, seats, sit, leave, menu
  return view
end

function Night.Resize(w, h)
  view:SetSize(w, h)
  view.w = w
  local panelW = Panel.Width(w)
  shelf:Resize(w - Panel.GAP - panelW, h - SEAT_H - BELOW)
  panel:Resize(panelW, h - SEAT_H - BELOW)
end

function Night.IsShown() return view ~= nil and view:IsVisible() end

function Night.Refresh(ticking)
  local t = App().tables
  if not t then return end
  local T = t:Table()
  if ticking and not (T and (T.state == "call" or T.state == "run")) then return end
  local state, m = Night.State()
  local list = not T and t:List() or nil
  local other = list and list[1] and foreign(list) or nil
  placeSeats(view.w, T ~= nil)
  refreshSeats(T or other, T ~= nil)
  step.frame:Hide()
  panel:Second(nil)
  if state == "nobody" then nobody()
  elseif state == "others" then others(list, other)
  elseif state == "call" then called(T)
  elseif state == "run" then running(T, t, m)
  elseif state == "over" then ended(T, t, m)
  elseif state == "suggest" then suggest(T)
  elseif state == "pick" then hostPicks(T)
  else guestReads(T) end
  refreshPosters(T, state, m or t:Match())
end
