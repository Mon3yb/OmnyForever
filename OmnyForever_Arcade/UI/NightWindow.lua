-- Arcade: the window of the game night (Core/Tables.lua, OmnyArcadeNightWindow), one for the whole evening. Its title bar
-- (UI/NightBar.lua) is that of every window a game of the night is played in, and all stand at the same place. Three tabs:
--   Play      between two rounds who is here, what is played and how (three columns that grow downwards); while the next round
--             is called its game and the seconds; while one runs that I have no window for, how it stands
--   Players   who is here, and whom to invite (UI/NightPlayers.lua)
--   Tonight   the wins, the last round and all rounds
-- Below them one sentence, "Take a break" and one large button. X and Escape only close it: the seat stays, and the token
-- (UI/Strip.lua) says what goes on.
--   NightWindow.Show(tab), Hide(), IsShown(), Refresh()
--   NightWindow.State()             what Play shows: "joining", "lobby", "call", "run" (nil: I am in no night), and the round
--                                   that runs or was the last one
--   NightWindow.Named(name, brief), .SHORT (the short names of games)
local _, ns = ...

local Style, SetupStep, Tables, Setup, Games, Duels, Places, Parts, Art, Players =
  ns.Style, ns.SetupStep, ns.Tables, ns.Setup, ns.Games, ns.Duels, ns.Places, ns.NightParts, ns.Art, ns.NightPlayers
local C, GOLD = Style.COLOR, Parts.GOLD
local floor, max, ceil = math.floor, math.max, math.ceil

local Window = {}
ns.NightWindow = Window

local WIDTH, HEIGHT, MIN_W, MIN_H = 880, 640, 620, 480
local BAR_H, GAP = 30, 10
local PLAYER_H, GAME_H, LINE_H, FACE = 48, 52, 23, 28
local TICK, ASK_EVERY, ASK_RAID_EVERY = 0.25, 30, 60 -- seconds: a refresh, and asking the group who has Omny Arcade
local NOTE_FOR = 8 -- seconds a line about the night stands below
local MINE = { 0.161, 0.125, 0.224, 1 }
local CARD = { 0.098, 0.118, 0.153, 1 }
local CHOSEN = { 0.231, 0.180, 0.329, 1 }
local INK, STOP = { 0.063, 0.125, 0.173 }, { 0.208, 0.235, 0.275 }
local SHORT = { boom = "Boomtown", hockey = "Air Hockey", shove = "Shove Off", hooligans = "Hooligans", gauntlet = "Gauntlet", tictactoe = "Tic-Tac-Toe", cards = "Class Duel" }
Window.SHORT = SHORT
Window.Named = Parts.Named

ns.Resize.Window("nightWindow", { label = "Game night", width = WIDTH, height = HEIGHT, min = { MIN_W, MIN_H }, y = 20 })

local frame, nb, small, step
local tab = "play"
local people, games, opts, stage, call, tonight, foot, joining -- the parts
local askedAt = 0
local look -- the game a guest looks at, to suggest it

local named, ink, tint = Parts.Named, Parts.Ink, Parts.Tint
local function App() return ns.App end
local function same(a, b) return ns.Session.SameName(a, b) end
local function refresh() Window.Refresh() end
local function artOf(key) return key == "group" and "solitaire" or key end
local function nameOf(key) return SHORT[key] or Tables.GameName(key) end
local function plural(n, word) return n .. " " .. word .. (n == 1 and "" or "s") end

function Window.State()
  local t = App().tables
  local T, m = t:Table(), t:Match()
  if not T then return nil end
  if look and (T.mine or T.state ~= "open" or look == T.key or not Tables.GameOf(look)) then look = nil end
  if m and m.table ~= T.id then m = nil end
  if T.blank or not Tables.SeatOf(T, App().me) then return "joining" end
  if T.state == "call" then return "call", m end
  if T.state == "run" then return "run", m end
  return "lobby", m and m.over and m or nil
end

-- How many play the next round; those who have no room in it, those who have a break, and those who play.
local function bench(T)
  local plays, n = App().tables:Lineup(T)
  local wait, rest, play = {}, {}, {}
  for _, seat in ipairs(T.seats) do
    if not seat.left then
      local list = plays[seat.name] and play or Parts.OUT[seat.num] and rest or wait
      list[#list + 1] = seat.name
    end
  end
  return n, wait, rest, play
end

local function gained(m)
  local gain = m and (App().GainOf(m.id) or m.pair and App().GainOf(Duels.Id(m)))
  return gain and not gain.early and "+" .. gain.xp .. " XP" or nil
end

-- What a player of a round that is over has brought it to.
local function resultWord(m, x, list)
  if x.place == 1 and not (list[2] and list[2].place == 1) then return "won" end
  return m.pairs and plural(x.wins or 0, "win") or Places.Count(m, x)
end

-- The players ---------------------------------------------------------------------------------------------------------------

local PLAYER = {
  player = {
    build = function(row)
      row.card = Style.Rect(row, CARD, "BACKGROUND")
      row.card:SetPoint("TOPLEFT")
      row.card:SetPoint("BOTTOMRIGHT", 0, 4)
      row.stripe = Style.Rect(row, C.accent, "ARTWORK")
      row.stripe:SetPoint("TOPLEFT")
      row.stripe:SetPoint("BOTTOMLEFT", 0, 4)
      row.stripe:SetWidth(3)
      row.face = ns.Avatar.New(row, FACE)
      row.face:SetPoint("LEFT", 10, 2)
      row.wins = Style.Text(row, "GameFontHighlight", GOLD)
      row.wins:SetPoint("RIGHT", -8, 2)
      row.crown = row:CreateTexture(nil, "ARTWORK")
      Art.Set(row.crown, "Crown")
      row.crown:SetSize(13, 10)
      row.crown:SetPoint("RIGHT", row.wins, "LEFT", -4, 0)
      tint(row.crown, GOLD)
      row.who, row.word = Parts.Line(row, "GameFontHighlight"), Parts.Line(row)
      row:SetScript("OnEnter", function(self) if self.item then ns.Avatar.Tooltip(self, self.item.name) end end)
      row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end,
    show = function(row, item, width)
      tint(row.card, same(item.name, App().me) and MINE or CARD)
      tint(row.stripe, Parts.ClassColor(item.name))
      row.face:SetShown(not small)
      row.face:SetPlayer(item.name)
      local x = small and 9 or FACE + 18
      row.who:SetPoint("BOTTOMLEFT", row, "LEFT", x, 3)
      row.word:SetPoint("TOPLEFT", row, "LEFT", x, -1)
      row.wins:SetText(item.wins > 0 and item.wins or "")
      row.wins:SetShown(item.wins > 0)
      row.crown:SetShown(item.wins > 0)
      local room = width - x - 6 - (item.wins > 0 and 36 or 0)
      ns.Avatar.Fit(row.who, named(item.name), named(item.name, true), room)
      row.who:SetWidth(room)
      row.word:SetWidth(room)
      row.word:SetText(item.word)
    end,
  },
}

local function buildPeople()
  local f = Parts.Panel(frame)
  people = { frame = f, stack = Parts.Stack(f, PLAYER), lines = {} }
  people.title = Style.Text(f, "GameFontHighlightSmall", C.dim)
  people.title:SetPoint("TOPLEFT", 10, -14)
  people.invite = Style.Button(f, "+ Invite", 62, 22, function() App().NightTab("players") end)
  people.invite:SetPoint("TOPRIGHT", -10, -9)
  people.stack.frame:SetPoint("TOPLEFT", 10, -38)
  -- How the last round ended.
  local last = CreateFrame("Frame", nil, f)
  last:SetPoint("BOTTOMLEFT", 10, 6)
  local rule = Style.Rect(last, C.line, "BORDER")
  rule:SetHeight(1)
  rule:SetPoint("TOPLEFT")
  rule:SetPoint("TOPRIGHT")
  last.head = Parts.Line(last, nil, C.dim)
  last.head:SetPoint("TOPLEFT", 0, -9)
  last.cards = Style.Text(last, "GameFontHighlightSmall", C.dim)
  last.cards:SetPoint("BOTTOMLEFT", 5, 6)
  last.xp = Style.Text(last, "GameFontHighlightSmall", C.accent)
  last.xp:SetPoint("BOTTOMRIGHT", -5, 6)
  people.last = last
end

-- A line of a result: name left, word right, mine washed.
local function newLine(parent)
  local line = CreateFrame("Frame", nil, parent)
  line.wash = Style.Fill(line, MINE)
  line.who = Parts.Line(line)
  line.who:SetPoint("LEFT", 5, 0)
  line.word = Style.Text(line, "GameFontHighlightSmall", C.dim)
  line.word:SetPoint("RIGHT", -5, 0)
  return line
end

local function showLine(line, who, word, mine, bright, width)
  line.wash:SetShown(mine == true)
  line.word:SetText(word)
  ink(line.word, bright and GOLD or C.dim)
  line.who:SetText(who)
  line.who:SetWidth(max(20, width - (line.word:GetStringWidth() or 40) - 16))
  line:Show()
end

-- Its height.
local function refreshLast(m, n)
  local last, width, rows = people.last, people.w, {}
  local round = App().tables.s.rounds[1]
  last:SetShown(round ~= nil)
  if not round then return 0 end
  local whole = m and m.round == round.round and not small and n < 6
  last.head:SetText("Round " .. round.round .. (small and "" or "  ·  " .. nameOf(round.key)))
  if whole then
    local list = App().tables:Standings()
    for i, x in ipairs(list) do rows[i] = { named(x.name, true), resultWord(m, x, list), x.seat == m.me, x.place == 1 } end
  else for i, name in ipairs(round.winners) do rows[i] = { named(name, true), "won", same(name, App().me), true } end end
  if not rows[1] then rows[1] = { "Nobody won", "" } end
  local y = 28
  for i, row in ipairs(rows) do
    people.lines[i] = people.lines[i] or newLine(last)
    local line = people.lines[i]
    line:SetPoint("TOPLEFT", 0, -y)
    line:SetSize(width, LINE_H)
    showLine(line, row[1], row[2], row[3], row[4], width)
    y = y + LINE_H
  end
  for i = #rows + 1, #people.lines do people.lines[i]:Hide() end
  local cards, xp = round.cards, whole and gained(m)
  last.cards:SetText(cards and (small and cards .. " cards" or cards .. " cards played") or "")
  last.xp:SetText(xp or "")
  if cards or xp then y = y + 24 end
  last:SetSize(width, y)
  return y
end

local function refreshPeople(T, state, m)
  local items, plays, n = {}, App().tables:Lineup(T), 0
  for i, seat in ipairs(T.seats) do
    if not seat.left then n = n + 1 end
    local word, color = Parts.Doing(T, seat, T.key and plays)
    items[i] = { kind = "player", h = PLAYER_H, name = seat.name, wins = seat.wins or 0,
      word = (same(seat.name, T.host) and "Host  ·  " or "") .. Style.Colored(word, color) }
  end
  people.title:SetText(plural(n, "player"))
  people.invite:SetShown(T.mine and state == "lobby" and not App().NightFull(T))
  local used = refreshLast(state == "lobby" and m or nil, n)
  people.stack:Resize(people.w, people.h - 38 - 8 - used)
  people.stack:Set(items)
end

-- The games ------------------------------------------------------------------------------------------------------------------

-- A click on a game: the host picks it, a guest looks at it, to suggest it.
local function pick(key)
  local T = App().tables:Table()
  if not T or T.state ~= "open" then return end
  if T.mine then
    App().Sound("pick")
    App().PickGame(key)
  else look = key ~= T.key and look ~= key and key or nil end
  refresh()
end

local GAME = {
  head = {
    build = function(row)
      row.text = Style.Text(row, "GameFontHighlightSmall", C.dim)
      row.text:SetPoint("BOTTOMLEFT", 0, 6)
    end,
    show = function(row, item) row.text:SetText(item.text) end,
  },
  game = {
    build = function(row)
      row.fill = Style.Rect(row, CARD, "BACKGROUND")
      row.fill:SetPoint("TOPLEFT")
      row.fill:SetPoint("BOTTOMRIGHT", 0, 4)
      row.pic = ns.Poster.Picture(row, "murlocs")
      row.pic:SetPoint("TOPLEFT", 1, -1)
      local top = CreateFrame("Frame", nil, row)
      top:SetPoint("TOPLEFT")
      top:SetPoint("BOTTOMRIGHT", 0, 4)
      top:SetFrameLevel((row.pic:GetFrameLevel() or 1) + 2)
      row.edge = Style.Border(top, C.line, "OVERLAY")
      row.name, row.line = Parts.Line(row, "GameFontHighlight"), Parts.Line(row)
      Style.Highlight(row, 0.06)
      row:SetScript("OnClick", function(self) if self.item then pick(self.item.key) end end)
    end,
    show = function(row, item, width)
      local w = small and 36 or 64
      row.pic:SetArt(artOf(item.key))
      if row.pic.w ~= w then row.pic:Resize(w, GAME_H - 6, 0.9) end
      row.name:SetPoint("BOTTOMLEFT", row, "LEFT", w + 9, 3)
      row.line:SetPoint("TOPLEFT", row, "LEFT", w + 9, 0)
      row.name:SetWidth(width - w - 12)
      row.line:SetWidth(width - w - 12)
      row.name:SetText(nameOf(item.key))
      row.line:SetText(item.line)
      ink(row.line, item.wished and GOLD or C.dim)
      tint(row.fill, item.on and CHOSEN or CARD)
      local edge = item.on and C.accent or C.line
      row.edge(edge[1], edge[2], edge[3], 1)
    end,
  },
}

local function buildGames()
  local f = Parts.Panel(frame)
  games = { frame = f, stack = Parts.Stack(f, GAME) }
  games.stack.frame:SetPoint("TOPLEFT", 10, -4)
end

local function refreshGames(T)
  local items = { { kind = "head", h = 27, text = "Everybody together" } }
  local function add(key)
    local wish = App().tables:Wishes(key)
    local line = Tables.GAMES[key] and "2 to " .. Tables.RoomFor(key) .. " players" or "1 vs 1"
    if wish[1] then line = Parts.List(wish) .. (small and "" or (#wish > 1 or same(wish[1], App().me)) and " want it" or " wants it") end
    local old = App().tables:Lacking(key)
    if old[1] then line = Parts.List(old) .. (#old > 1 and " have" or " has") .. " an older Arcade" end
    items[#items + 1] = { kind = "game", h = GAME_H, key = key, line = line, wished = wish[1] ~= nil, on = (look or T.key) == key }
  end
  for _, key in ipairs(Tables.ORDER) do add(key) end
  items[#items + 1] = { kind = "head", h = 27, text = "In turns or pairs" }
  for _, key in ipairs(Games.Offered(Tables.PAIRS)) do add(key) end
  games.stack:Set(items)
end

-- How it is played --------------------------------------------------------------------------------------------------------------

local function buildOpts()
  local f = Parts.Panel(frame)
  opts = { frame = f, pic = ns.Poster.Picture(f, "murlocs") }
  opts.pic:SetPoint("TOPLEFT", 10, -10)
  opts.name = Style.Text(f, "GameFontHighlight", C.text)
  opts.by = Style.Text(f, "GameFontHighlightSmall", C.dim)
  opts.blurb = Style.Text(f, "GameFontHighlightSmall", C.dim)
  opts.blurb:SetPoint("TOPLEFT", opts.name, "BOTTOMLEFT", 0, -7)
  opts.blurb:SetJustifyH("LEFT")
  opts.blurb:SetJustifyV("TOP")
  opts.blurb:SetSpacing(2)
  step = SetupStep.New(f)
  opts.step = step
end

-- The host's options, with who plays a game for two on top; for everybody else to read.
local function optionRows(T, key, mine)
  local _, set = Setup.Read(key == T.key and T.game or key)
  local rows = SetupStep.Rows(key, mine and function() App().tables:Pick(Setup.Next(key)) end or nil, set)
  if key == T.key and Tables.GameOf(key).duel and #T.seats >= 3 then
    local row = { name = "Who plays", tip = "Winner stays: one match at a time, the next in line plays the winner. In pairs: all play at once.", choices = {} }
    for i, def in ipairs({ { "p", "In pairs" }, { "s", "Winner stays" } }) do
      row.choices[i] = { label = def[2], chosen = Tables.Who(T) == def[1], pick = mine and function() App().tables:SetWho(def[1]) end or nil }
    end
    table.insert(rows, 1, row)
  end
  for _, row in ipairs(rows) do row.hint = nil end
  return rows
end

local function refreshOpts(T)
  local key = look or T.key
  for _, part in ipairs({ opts.name, opts.blurb, opts.by, step.frame }) do part:SetShown(key ~= nil) end
  opts.pic:SetShown(key ~= nil and not small)
  if not key then return end
  opts.pic:SetArt(artOf(key))
  opts.name:SetText(Tables.GameName(key))
  opts.blurb:SetText((Tables.GAMES[key] or Games.Get(key)).blurb)
  opts.by:SetText((T.mine or look) and "" or named(T.host, true) .. " sets it up")
  step:Refresh(optionRows(T, key, T.mine))
end

-- A round runs that I have no window for -----------------------------------------------------------------------------------------

local function newStageRow()
  local row = CreateFrame("Frame", nil, stage.frame)
  row.wash = Style.Fill(row, CARD)
  row.text = Parts.Line(row, "GameFontHighlight")
  row.text:SetPoint("LEFT", 10, 0)
  row.watch = Style.Button(row, "Watch", 60, 22, function() App().WatchPair(row.pair) end)
  row.watch:SetPoint("RIGHT", -8, 0)
  row.word = Style.Text(row, "GameFontHighlight", C.dim)
  return row
end

local function buildStage()
  local f = Parts.Panel(frame)
  stage = { frame = f, rows = {}, pic = ns.Poster.Picture(f, "murlocs") }
  stage.pic:SetPoint("TOPLEFT", 10, -10)
  stage.name = Style.Text(f, "GameFontHighlightLarge", C.text)
  stage.name:SetPoint("TOPLEFT", stage.pic, "BOTTOMLEFT", 0, -12)
  stage.line = Style.Text(f, "GameFontHighlightSmall", C.dim)
  stage.line:SetPoint("BOTTOMRIGHT", stage.pic, "BOTTOMRIGHT", 0, -28)
end

-- { text, word, pair (it can be watched), mine }
local function stageRows(m)
  local rows = {}
  if not m.pairs then
    for i, x in ipairs(App().tables:Standings()) do rows[i] = { x.place .. ".  " .. named(x.name), Places.Count(m, x), nil, x.seat == m.me } end
    return rows
  end
  for i, p in ipairs(Duels.List(m)) do
    local a, b, res, info = m.names[p[1]], m.names[p[2]], m.res[i], m.info[i]
    local won = tonumber(res) and m.names[p[tonumber(res)]]
    rows[i] = { named(a, true) .. Style.Colored("  vs  ", C.dim) .. named(b, true), res == "-" and info[2] .. " : " .. info[3] or res == "d" and "a draw" or res == "x" and "called off"
      or named(won, true) .. (same(won, App().me) and " win" or " wins"), res == "-" and App().CanWatch(i) and i or nil, i == m.pair }
  end
  return rows
end

local function refreshStage(T, m)
  local key = m and m.key or T.key
  stage.pic:SetArt(artOf(key))
  stage.name:SetText(Tables.GameName(key))
  stage.line:SetText("Round " .. T.round)
  local rows = m and m.round == T.round and stageRows(m) or {}
  for i, def in ipairs(rows) do
    local row = stage.rows[i]
    if not row then
      row = newStageRow()
      stage.rows[i] = row
    end
    row:SetSize(stage.w, 34)
    row:SetPoint("TOPLEFT", 10, -stage.y - (i - 1) * 38)
    row.pair = def[3]
    row.text:SetText(def[1])
    row.word:SetText(def[2])
    row.word:ClearAllPoints()
    row.word:SetPoint("RIGHT", def[3] and -78 or -10, 0)
    row.watch:SetShown(def[3] ~= nil)
    tint(row.wash, def[4] and MINE or CARD)
    row:Show()
  end
  for i = #rows + 1, #stage.rows do stage.rows[i]:Hide() end
end

-- The next round is called --------------------------------------------------------------------------------------------------------

local function run(b) if b.click then b.click() end end

-- The look of a large button: "go" or "stop".
local function dress(b, label, style, onClick)
  b.click = onClick
  b.label:SetText(label)
  if b.look == style then return end
  b.look = style
  tint(b.fill, style == "go" and C.accent or STOP)
  ink(b.label, style == "go" and INK or C.text)
end

local function pause(on)
  App().tables:SitOut(on)
  refresh()
end

-- Whether a click ends (or begins) my break: nil when it is the game that keeps me out.
local function canPause(out) return not out or out == "x" or out == "idle" end

local function outWords(out)
  return out == "x" and "You are taking a break." or out == "idle" and "You were away, so you take a break until you are back."
    or "Rounds skip you for now: " .. Parts.OUT[out]:lower() .. "."
end

local function buildCall()
  local f = CreateFrame("Frame", nil, frame)
  call = { frame = f, pic = ns.Poster.Picture(f, "murlocs") }
  call.pic.sprite:SetAlpha(0.45)
  call.pic:SetPoint("TOPLEFT")
  local veil = CreateFrame("Frame", nil, f)
  veil:SetAllPoints()
  veil:SetFrameLevel((call.pic:GetFrameLevel() or 1) + 2)
  Style.Fill(veil, { 0.063, 0.075, 0.094, 0.62 })
  call.left = Style.Text(veil, "GameFontHighlight", C.text)
  call.left:SetFont(ns.SolitaireTable.Font(), 84, "")
  call.left:SetPoint("CENTER", 0, 44)
  call.name = Style.Text(veil, "GameFontHighlight", C.text)
  call.name:SetFont(ns.SolitaireTable.Font(), 24, "")
  call.name:SetPoint("BOTTOM", call.left, "TOP", 0, 18)
  call.who = Style.Text(veil, "GameFontHighlight", C.text)
  call.who:SetPoint("TOP", call.left, "BOTTOM", 0, -18)
  call.next = Style.Text(veil, "GameFontHighlightSmall", C.dim)
  call.next:SetPoint("TOP", call.who, "BOTTOM", 0, -8)
  call.stop = Style.PrimaryButton(veil, "", 200, 40, run)
  call.stop:SetPoint("TOP", call.who, "BOTTOM", 0, -34)
  call.pause = Style.Button(veil, "", 130, 26, function() pause(not App().tables:Out()) end)
  call.pause:SetPoint("TOP", call.stop, "BOTTOM", 0, -10)
end

local function refreshCall(T)
  local _, wait, rest, play = bench(T)
  local out = App().tables:Out()
  call.pic:SetArt(artOf(T.key))
  call.name:SetText(Tables.GameName(T.key))
  call.left:SetText(max(1, ceil(T.callAt - ns.Game.Now())))
  local names = {}
  for i, name in ipairs(play) do names[i] = named(name, true) end
  call.who:SetText(table.concat(names, "  ·  "))
  call.next:SetText(out and Style.Colored(outWords(out), GOLD) or wait[1] and "Next round: " .. Parts.List(wait) or rest[1] and "Without " .. Parts.List(rest) or "")
  local word = out and "I'm back" or "Take a break"
  if T.mine then dress(call.stop, "Stop", "stop", function() App().tables:StopCall() end)
  else dress(call.stop, word, "stop", function() pause(not out) end) end
  call.pause.label:SetText(word)
  call.stop:SetShown(T.mine or canPause(out))
  call.pause:SetShown(T.mine and canPause(out) and #T.seats > 1)
end

-- Tonight ---------------------------------------------------------------------------------------------------------------------------

local TONIGHT = {
  head = GAME.head,
  wins = {
    build = function(row)
      row.face = ns.Avatar.New(row, FACE)
      row.face:SetPoint("LEFT")
      row.who = Parts.Line(row, "GameFontHighlight")
      row.who:SetPoint("LEFT", FACE + 8, 0)
      row.wins = Style.Text(row, "GameFontHighlight", GOLD)
      row.wins:SetPoint("RIGHT", -2, 0)
      row.crown = row:CreateTexture(nil, "ARTWORK")
      Art.Set(row.crown, "Crown")
      row.crown:SetSize(13, 10)
      row.crown:SetPoint("RIGHT", -22, 0)
      local rule = Style.Rect(row, C.line, "BORDER")
      rule:SetHeight(1)
      rule:SetPoint("BOTTOMLEFT")
      rule:SetPoint("BOTTOMRIGHT")
    end,
    show = function(row, item, width)
      local color = item.wins > 0 and GOLD or C.faint
      row.face:SetPlayer(item.name)
      row.who:SetText(named(item.name))
      row.who:SetWidth(width - FACE - 50)
      row.wins:SetText(item.wins)
      ink(row.wins, color)
      tint(row.crown, color)
    end,
  },
  line = {
    build = function(row)
      row.line = newLine(row)
      row.line:SetAllPoints()
    end,
    show = function(row, item, width) showLine(row.line, item.who, item.word, item.mine, item.bright, width) end,
  },
  text = {
    build = function(row)
      row.text = Style.Text(row, "GameFontHighlightSmall", C.dim)
      row.text:SetPoint("TOPLEFT", 0, -4)
    end,
    show = function(row, item) row.text:SetText(item.text) end,
  },
}

local function buildTonight()
  tonight = { frame = CreateFrame("Frame", nil, frame) }
  for _, side in ipairs({ "left", "right" }) do
    local f = Parts.Panel(tonight.frame)
    tonight[side] = { frame = f, stack = Parts.Stack(f, TONIGHT) }
    tonight[side].stack.frame:SetPoint("TOPLEFT", 12, -4)
  end
end

local function refreshTonight(T, m)
  local t, left, right = App().tables, { { kind = "head", h = 30, text = "Wins tonight" } }, { { kind = "head", h = 30, text = "Rounds" } }
  local list = {}
  for i, seat in ipairs(T.seats) do if not seat.left then list[#list + 1] = { kind = "wins", h = 42, name = seat.name, wins = seat.wins or 0, at = i } end end
  table.sort(list, function(a, b)
    if a.wins ~= b.wins then return a.wins > b.wins end
    return a.at < b.at
  end)
  for _, x in ipairs(list) do left[#left + 1] = x end
  if m and m.over then
    local standings = t:Standings()
    left[#left + 1] = { kind = "head", h = 34, text = "Round " .. m.round .. "  ·  " .. Tables.GameName(m.key) }
    for _, x in ipairs(standings) do
      left[#left + 1] = { kind = "line", h = LINE_H + 3, who = x.place .. ".  " .. named(x.name), word = resultWord(m, x, standings), mine = x.seat == m.me, bright = x.place == 1 }
    end
  end
  for _, r in ipairs(t.s.rounds) do
    local names = {}
    for i, name in ipairs(r.winners) do names[i] = named(name, #r.winners > 1 or small) end
    right[#right + 1] = { kind = "line", h = LINE_H + 5, who = r.round .. ".  " .. nameOf(r.key) .. (r.cards and Style.Colored("   " .. r.cards .. " cards", C.dim) or ""),
      word = #names > 2 and #names .. " winners" or names[1] and table.concat(names, ", ") or "nobody" }
  end
  if not t.s.rounds[1] then right[2] = { kind = "text", h = 24, text = "The first round is still to come." } end
  tonight.left.stack:Set(left)
  tonight.right.stack:Set(right)
end

-- The foot: a sentence, the break, the one large button ----------------------------------------------------------------------------------

local function buildFoot()
  local f = CreateFrame("Frame", nil, frame)
  f:SetPoint("BOTTOMLEFT")
  f:SetPoint("BOTTOMRIGHT")
  local rule = Style.Rect(f, C.line, "BORDER")
  rule:SetHeight(1)
  rule:SetPoint("TOPLEFT")
  rule:SetPoint("TOPRIGHT")
  foot = { frame = f }
  foot.text = Style.Text(f, "GameFontHighlight", C.text)
  foot.text:SetPoint("LEFT", 14, 0)
  foot.text:SetJustifyH("LEFT")
  foot.text:SetSpacing(2)
  foot.big = Style.PrimaryButton(f, "", 250, 40, run)
  foot.big:SetPoint("RIGHT", -28, 0)
  foot.pause = Style.Button(f, "", 116, 30, function() pause(not App().tables:Out()) end)
  local cup = foot.pause:CreateTexture(nil, "ARTWORK")
  Art.Set(cup, "Act_cup")
  cup:SetSize(16, 16)
  cup:SetPoint("LEFT", 9, 0)
  foot.pause.label:ClearAllPoints()
  foot.pause.label:SetPoint("LEFT", 31, 0)
end

-- Dummies until a round can be played, then that.
local function playDummies()
  local t = App().tables
  local want = Tables.GameOf(t:Table().key).duel and 2 or 3
  local n = select(2, t:Lineup(t:Table()))
  while n < want and t:AddDummy() do n = n + 1 end
  t:Start()
end

local function goTo(where)
  return function() App().OpenNight(where) end
end

-- What the foot says and offers while a round runs: text, label, look, click.
local function offerRun(m, note)
  local t = App().tables
  local out, playing = t:Out(), t:Playing()
  local text = note or playing and "The round goes on in Play." or out and outWords(out) or "You play from the next round."
  if App().GameOn() then return text, playing and "Back to the game" or "Watch", "go", goTo() end
  for i in ipairs(m and m.pairs and Duels.List(m) or {}) do
    if App().CanWatch(i) and m.res[i] == "-" then return text, "Watch", "go", function() App().WatchPair(i) end end
  end
  if tab ~= "play" then return text, "Show", "stop", goTo("play") end
  return text
end

local function offerGuest(T, note)
  local t = App().tables
  local out = t:Out()
  if look then
    local wished = t.s.wish == look
    return wished and named(T.host, true) .. " sees your name on the game." or "Your name will stand on the game, for everybody to see.",
      wished and "Take it back" or "Suggest " .. nameOf(look), wished and "stop" or "go", function() t:Wish(look) end
  end
  return out and outWords(out) or note or "Waiting for " .. named(T.host, true) .. " to start " .. (T.key and Tables.GameName(T.key) or "a game") .. "."
end

local function offerHost(T, m, note)
  local out = App().tables:Out()
  if not T.key then return note or "Choose a game." end
  local n, wait, rest = bench(T)
  local asked = {}
  for _, i in ipairs(App().invites.sent) do if i.state == "sent" or i.state == "there" then asked[#asked + 1] = i.name end end
  if not Tables.CanStart(T) then
    if out then return outWords(out) end
    if asked[1] then return "Waiting for " .. Parts.List(asked) .. ".", "Play against dummies", "stop", playDummies end
    return #T.seats < 2 and "Invite somebody, or start against dummies." or "One more player is needed.", "Play against dummies", "go", playDummies
  end
  local text = note
  if out then text = "You sit this one out. " .. n .. " play."
  elseif wait[1] then
    local many = #wait > 1 or same(wait[1], App().me)
    text = n .. " can play. " .. (#wait > 2 and "The other " .. #wait or Parts.List(wait)) .. (many and " look on and play" or " looks on and plays") .. " the round after."
  elseif not note and rest[1] then text = "Without " .. Parts.List(rest) .. "." end
  return text or asked[1] and Parts.List(asked) .. (#asked > 1 and " have" or " has") .. " not answered yet." or "Everybody is here.",
    (m and m.game == T.game and "Play again" or "Start " .. nameOf(T.key)) .. " with " .. n, "go", function() App().tables:Start() end
end

local function offer(T, state, m)
  local note = App().tables.note
  note = note and ns.Game.Now() - note.at < NOTE_FOR and note.text or nil
  if state == "run" then return offerRun(m, note) end
  if state == "call" then return Tables.GameName(T.key) .. " starts in " .. max(1, ceil(T.callAt - ns.Game.Now())) .. " s.", "Show", "go", goTo("play") end
  if T.mine then return offerHost(T, m, note) end
  return offerGuest(T, note)
end

local function refreshFoot(T, state, m)
  local text, label, style, click = offer(T, state, m)
  local out, playing = App().tables:Out(), App().tables:Playing()
  foot.big:SetShown(label ~= nil)
  if label then dress(foot.big, label, style, click) end
  local canRest = #T.seats > 1 and state ~= "call" and canPause(out)
  foot.pause:SetShown(canRest)
  foot.pause.label:SetText(out and (playing and "No break after all" or "I'm back") or playing and "Break after this round" or "Take a break")
  local wide = floor(foot.pause.label:GetStringWidth() or 80) + 42
  foot.pause:SetSize(wide, 30)
  foot.pause:ClearAllPoints()
  foot.pause:SetPoint("RIGHT", label and -28 - foot.bigW - 10 or -28, 0)
  foot.text:SetWidth(max(80, foot.w - 14 - 38 - (label and foot.bigW + 10 or 0) - (canRest and wide + 10 or 0)))
  foot.text:SetText(text or "")
end

-- The window ---------------------------------------------------------------------------------------------------------------------------------

local function place(f, x, y, w, h)
  f:ClearAllPoints()
  f:SetPoint("TOPLEFT", x, -y)
  f:SetSize(w, h)
end

local function layout(w, h)
  small = w < 760 or h < 540
  local pad, footH, gap = small and 8 or 12, small and 50 or 60, small and 7 or GAP
  local top, bodyH, inner = BAR_H + gap, h - BAR_H - 2 * gap - footH, w - 2 * pad
  local peopleW, gamesW = small and 142 or 224, small and 158 or 214
  local restW = inner - peopleW - gamesW - 2 * gap

  place(people.frame, pad, top, peopleW, bodyH)
  people.w, people.h = peopleW - 20, bodyH
  place(games.frame, pad + peopleW + gap, top, gamesW, bodyH)
  games.stack:Resize(gamesW - 20, bodyH - 8)
  place(opts.frame, pad + peopleW + gamesW + 2 * gap, top, restW, bodyH)
  local optW, y = restW - 20, small and 10 or 97
  if not small then opts.pic:Resize(optW, 76) end
  opts.name:SetPoint("TOPLEFT", 10, -y)
  opts.by:SetPoint("TOPRIGHT", -10, -y - 1)
  opts.blurb:SetWidth(optW)
  step.frame:SetPoint("TOPLEFT", 10, -y - 54)
  step:Resize(optW, bodyH - y - 54 - 6, 1, 50)

  local stageW, picH = inner - peopleW - gap, small and 80 or 130
  place(stage.frame, pad + peopleW + gap, top, stageW, bodyH)
  stage.w, stage.y = stageW - 20, picH + 48
  stage.pic:Resize(stage.w, picH)

  place(call.frame, 1, BAR_H, w - 2, h - BAR_H - 1)
  call.pic:Resize(w - 2, h - BAR_H - 1, 0.25)
  call.who:SetWidth(w - 40)

  place(Players.frame, pad, top, inner, bodyH)
  Players.Resize(inner, bodyH, small)
  place(tonight.frame, pad, top, inner, bodyH)
  local leftW = floor((inner - gap) * 0.445)
  place(tonight.left.frame, 0, 0, leftW, bodyH)
  tonight.left.stack:Resize(leftW - 24, bodyH - 10)
  place(tonight.right.frame, leftW + gap, 0, inner - gap - leftW, bodyH)
  tonight.right.stack:Resize(inner - gap - leftW - 24, bodyH - 10)

  foot.frame:SetHeight(footH)
  foot.w, foot.bigW = w, small and 190 or 250
  foot.big:SetSize(foot.bigW, small and 34 or 40)
end

local function askGroup(quietly)
  askedAt = ns.Game.Now()
  App().AskGroup(quietly)
end

local function newRules(bar)
  local rules = Style.Button(bar, "Rules", 52, 22, function() end)
  rules:SetScript("OnEnter", function(b)
    local T = App().tables:Table()
    local key = T and (look or T.game)
    if not key then return end
    local name, lines = ns.Panel.Rules(key)
    GameTooltip:SetOwner(b, "ANCHOR_BOTTOMRIGHT")
    GameTooltip:SetText(name, C.accent[1], C.accent[2], C.accent[3])
    for _, line in ipairs(lines) do GameTooltip:AddLine(line, C.text[1], C.text[2], C.text[3], true) end
    GameTooltip:Show()
  end)
  rules:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return rules
end

local function build()
  frame = CreateFrame("Frame", "OmnyArcadeNightWindow", UIParent)
  frame:SetFrameStrata("HIGH")
  frame:SetToplevel(true)
  frame:EnableMouse(true)
  Style.Fill(frame, { C.bg[1], C.bg[2], C.bg[3], 1 })
  Style.Border(frame, C.line)
  frame:Hide()
  local bar, title = Style.TitleBar(frame, "Game Night", BAR_H)
  local close = Style.Button(bar, "X", 24, 22, function() Window.Hide() end)
  close:SetPoint("RIGHT", -4, 0)
  local rules = newRules(bar)
  nb = ns.NightBar.New(frame, bar, title, close, rules)
  buildPeople()
  buildGames()
  buildOpts()
  buildStage()
  buildCall()
  buildTonight()
  Players.frame = Players.Build(frame)
  buildFoot()
  joining = CreateFrame("Frame", nil, frame)
  joining:SetPoint("CENTER")
  joining:SetSize(300, 80)
  joining.text = Style.Text(joining, "GameFontHighlight", C.text)
  joining.text:SetPoint("TOP")
  joining.cancel = Style.Button(joining, "Cancel", 100, 28, function() App().LeaveNight() end)
  joining.cancel:SetPoint("BOTTOM")
  Window.frame, Window.nb, Window.people, Window.games, Window.opts, Window.stage, Window.call, Window.tonight, Window.foot, Window.joining, Window.rules =
    frame, nb, people, games, opts, stage, call, tonight, foot, joining, rules
  local elapsed = 0
  frame:SetScript("OnUpdate", function(_, dt)
    elapsed = elapsed + dt
    if elapsed < TICK then return end
    elapsed = 0
    App().AskFriends()
    if ns.Game.Now() - askedAt >= (#App().Members() > 4 and ASK_RAID_EVERY or ASK_EVERY) then askGroup(true) end
    refresh()
  end)
  frame:SetScript("OnHide", function()
    nb.box:Hide()
    Players.Clear()
    look = nil
    ns.Strip.Refresh()
  end)
  tinsert(UISpecialFrames, "OmnyArcadeNightWindow") -- Escape closes it
  ns.Resize.Free(frame, { key = "nightWindow", handle = bar, onResize = function(w, h)
    layout(w, h)
    refresh()
  end })
end

function Window.Show(which)
  if not App().tables or not App().tables:Table() then return end
  if not frame then build() end
  tab = which or "play"
  frame:Show()
  frame:Raise()
  askGroup()
  refresh()
  ns.Strip.Refresh()
end

function Window.Hide() if frame then frame:Hide() end end
function Window.IsShown() return frame ~= nil and frame:IsVisible() end

function Window.Refresh()
  if not Window.IsShown() then return end
  local T = App().tables:Table()
  local state, m = Window.State()
  if not state then return Window.Hide() end
  local inside = state ~= "joining"
  local play = inside and tab == "play"
  nb:Refresh(inside, tab)
  Window.rules:SetShown(play and T.key ~= nil)
  joining:SetShown(not inside)
  joining.text:SetText("Waiting for " .. named(T.host) .. " to give you a seat...")
  people.frame:SetShown(play and state ~= "call")
  games.frame:SetShown(play and state == "lobby")
  opts.frame:SetShown(play and state == "lobby")
  stage.frame:SetShown(play and state == "run")
  call.frame:SetShown(play and state == "call")
  Players.frame:SetShown(inside and tab == "players")
  tonight.frame:SetShown(inside and tab == "tonight")
  foot.frame:SetShown(inside and not (play and state == "call"))
  if not inside then return end
  if play and state == "call" then return refreshCall(T) end
  if tab == "players" then Players.Refresh(T)
  elseif tab == "tonight" then refreshTonight(T, m)
  else
    refreshPeople(T, state, m)
    if state == "run" then refreshStage(T, m)
    else
      refreshGames(T)
      refreshOpts(T)
    end
  end
  refreshFoot(T, state, m)
end
