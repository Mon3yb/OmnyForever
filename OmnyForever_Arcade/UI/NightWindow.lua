-- Arcade: the window of the game night (Core/Tables.lua, OmnyArcadeNightWindow). From the top: who hosts, the five
-- seats, and three columns: everybody one could invite, the invitations to me and who may come (left); the games, below them the options of the chosen
-- one or how the round stands (middle); the one thing that is on now with its big button, the wins and the rounds of
-- tonight (right). A click on a poster picks that game when I am the host, else it offers to suggest it.
-- X and Escape only hide it: the seat stays, and the strip (UI/Strip.lua) says what goes on. A game that opens hides it too.
--   NightWindow.Show(), Hide(), IsShown(), Refresh()
--   NightWindow.State()   what is on: "nobody", "invited", "others", "joining", "pick", "read", "suggest", "call", "run", "over",
--                         and the round it is about
--   NightWindow.Named(name, brief), .SHORT (the names of the small posters)
-- Without a night it shows what there could be; nothing is said to anybody before a click.
local _, ns = ...

local Style, Panel, Shelf, SetupStep, List, Tables, Setup, Games, Duels, Places =
  ns.Style, ns.Panel, ns.Shelf, ns.SetupStep, ns.List, ns.Tables, ns.Setup, ns.Games, ns.Duels, ns.Places
local C = Style.COLOR
local floor, max, min, concat = math.floor, math.max, math.min, table.concat

local Window = {}
ns.NightWindow = Window

local WIDTH, HEIGHT, MIN_W, MIN_H = 980, 600, 800, 510
local TITLE_H, INSET = 36, 12
local ACTION_H, PERSON_H, FOOT_H, PEOPLE_FOOT_H, BOX_H = 202, 36, 44, 72, 32
local LINE_H, HEAD_H = 21, 24
local TICK, ASK_EVERY, ASK_RAID_EVERY = 0.25, 30, 60 -- seconds: a refresh, and asking the group who has Omny Arcade
local FACE_X = 50 -- where the words of a seat start, beside the icon
local GOLD = { 1, 0.808, 0.447 }
local FREE = { 0.075, 0.090, 0.114, 1 }
local MINE = { 0.161, 0.125, 0.224, 1 }
local INK, STOP = { 0.063, 0.125, 0.173 }, { 0.208, 0.235, 0.275 }
local SHORT = { boom = "Boomtown", hockey = "Air Hockey", shove = "Shove Off", tictactoe = "Tic-Tac-Toe", cards = "Class Duel" }
Window.SHORT = SHORT

ns.Resize.Window("nightWindow", { label = "Game night", width = WIDTH, height = HEIGHT, min = { MIN_W, MIN_H }, y = 20 })

local frame, subText, accessText, shelf, step, menu
local seats = {}
local people, middle, action, tonight -- the panels
local askedAt = 0
local look -- the game a guest looks at, to suggest it
local seen -- the id of the round whose result the host has seen enough of

local short = Style.Short
local function App() return ns.App end
local function same(a, b) return ns.Session.SameName(a, b) end
local function first(name) return short(name):match("^%S+") or name end
local function plain(name) return (name:gsub("[<>]", "")) end
local function ink(fs, c) fs:SetTextColor(c[1], c[2], c[3]) end
local function tint(tex, c) tex:SetVertexColor(c[1], c[2], c[3], 1) end

local function classOf(name, class)
  if class then return class end
  if same(name, App().me) then return ns.Game.Class() end
  for _, member in ipairs(App().Members()) do if same(member.name, name) then return member.class end end
end

-- A player as this window writes the name: "You", in class colour, "Dummy 1".
local function named(name, brief, class)
  if same(name, App().me) then return "You" end
  if Tables.IsDummy(name) then return plain(name) end
  return Style.PlayerName(brief and first(name) or short(name), classOf(name, class))
end
Window.Named = named

local function classColor(name, class)
  local hex = ns.Game.ClassColor(classOf(name, class))
  return hex and { tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255, tonumber(hex:sub(7, 8), 16) / 255 } or C.dim
end

local function refresh() Window.Refresh() end

-- Small parts ----------------------------------------------------------------------------------------------

local function newPanel()
  local f = CreateFrame("Frame", nil, frame)
  Style.Fill(f, C.panel)
  Style.Border(f, C.line)
  return f
end

local function newText(parent, template, color, y, oneLine)
  local fs = Style.Text(parent, template, color)
  fs:SetPoint("TOPLEFT", INSET, -y)
  fs:SetJustifyH("LEFT")
  fs:SetJustifyV("TOP")
  if oneLine then fs:SetWordWrap(false) end
  return fs
end

local function newRule(parent)
  local rule = Style.Rect(parent, C.line, "BORDER")
  rule:SetHeight(1)
  return rule
end

-- A button that can do nothing just now.
local function setUsable(b, on)
  if b.usable == on then return end
  b.usable = on
  b:SetAlpha(on and 1 or 0.4)
  b:EnableMouse(on)
end

-- Lines below each other in a frame: { head }, { text } (wrapped), { left, right, color (of the right one), crown, chosen,
-- click }. What does not fit any more is left out.
local function newLines(parent)
  local lines = { frame = CreateFrame("Frame", nil, parent), rows = {} }
  local function newRow()
    local row = CreateFrame("Button", nil, lines.frame)
    row.wash = Style.Rect(row, { C.accent[1], C.accent[2], C.accent[3], 0.12 }, "BACKGROUND")
    row.wash:SetAllPoints()
    Style.Highlight(row, 0.10)
    row.rule = newRule(row)
    row.rule:SetPoint("BOTTOMLEFT")
    row.rule:SetPoint("BOTTOMRIGHT")
    row.right = Style.Text(row, "GameFontHighlightSmall", C.dim)
    row.right:SetPoint("RIGHT", -3, 0)
    row.crown = row:CreateTexture(nil, "ARTWORK")
    ns.Art.Set(row.crown, "Crown")
    row.crown:SetSize(13, 10)
    row.crown:SetPoint("RIGHT", row, "RIGHT", -20, 0)
    row.left = Style.Text(row, "GameFontHighlightSmall", C.text)
    row.left:SetPoint("LEFT", 3, 0)
    row.left:SetJustifyH("LEFT")
    row.left:SetWordWrap(false)
    row.head = Style.Text(row, "GameFontNormalSmall", C.dim)
    row.head:SetPoint("BOTTOMLEFT", 0, 5)
    row.words = Style.Text(row, "GameFontHighlightSmall", C.dim)
    row.words:SetPoint("TOPLEFT", 0, -2)
    row.words:SetJustifyH("LEFT")
    row.words:SetSpacing(3)
    row:SetScript("OnClick", function(b) if b.click then b.click() end end)
    lines.rows[#lines.rows + 1] = row
    return row
  end
  function lines:Resize(w, h)
    self.w, self.h = w, h
    self.frame:SetSize(w, h)
  end
  function lines:Set(list)
    local y = 0
    for i, item in ipairs(list) do
      local row = self.rows[i] or newRow()
      local isRow = item.left ~= nil
      local gold = item.right ~= "0" and GOLD or C.faint
      row.click = item.click
      row:EnableMouse(item.click ~= nil)
      row.left:SetText(item.left or "")
      row.right:SetText(item.right or "")
      ink(row.right, item.crown and gold or item.color or C.dim)
      row.crown:SetShown(item.crown == true)
      tint(row.crown, gold)
      row.wash:SetShown(item.chosen == true)
      row.rule:SetShown(isRow)
      row.head:SetText(item.head or "")
      row.words:SetShown(item.text ~= nil)
      local h = item.head and HEAD_H or LINE_H
      if item.text then
        row.words:SetWidth(self.w)
        row.words:SetText(item.text)
        h = floor(row.words:GetStringHeight() or 12) + 9
      end
      if isRow then row.left:SetWidth(max(20, self.w - (item.crown and 42 or (row.right:GetStringWidth() or 40) + 14))) end
      row:ClearAllPoints()
      row:SetPoint("TOPLEFT", 0, -y)
      row:SetSize(self.w, h)
      row:SetShown(y + h + (item.head and LINE_H or 0) <= self.h + 2) -- no heading with nothing below it
      y = y + h
    end
    for i = #list + 1, #self.rows do self.rows[i]:Hide() end
  end
  return lines
end

-- What goes on ------------------------------------------------------------------------------------------------

local OUT = { x = "Sitting out", c = "In combat", a = "Away", d = "In a Challenge" }

function Window.State()
  local t = App().tables
  local T, m = t:Table(), t:Match()
  if not T then return App().invites.mine[1] and "invited" or t:List()[1] and "others" or "nobody" end
  if look and (T.mine or T.state == "call" or not Tables.GameOf(look)) then look = nil end
  if not Tables.SeatOf(T, App().me) then return "joining" end
  if T.state == "call" then return "call" end
  local ours = m and m.table == T.id
  if look and look ~= T.key then return "suggest" end
  if ours and T.state == "run" and not m.over then return "run", m end
  if ours and m.over and m.round >= T.round - 1 and seen ~= m.id then return "over", m end
  return T.mine and "pick" or "read"
end

-- Who will play, and the first names of those who have not said so yet, and of those who sit out.
local function count(T)
  local n, waiting, out = 0, {}, {}
  for _, seat in ipairs(T.seats) do
    if not seat.left then
      if OUT[seat.num] then out[#out + 1] = named(seat.name, true)
      else
        n = n + 1
        if seat.num == "-" then waiting[#waiting + 1] = named(seat.name, true) end
      end
    end
  end
  return n, waiting, out
end

local function winnerStays(T) return T.key ~= nil and Tables.GameOf(T.key).duel and #T.seats >= 3 and Tables.Who(T) == "s" end

-- The seats ------------------------------------------------------------------------------------------------------

-- What somebody in the night does: words and colour.
local function doing(T, i)
  local seat, m = T.seats[i], App().tables:Match()
  if seat.left then return "Has left", C.faint end
  if OUT[seat.num] then return OUT[seat.num], C.amber end
  if T.state == "run" then
    if m and m.table == T.id and m.round == T.round and not m.over then
      for n, name in ipairs(m.names) do
        if same(name, seat.name) then
          if not m.pairs then return "Playing", C.hp end
          for k, p in ipairs(Duels.List(m)) do if (p[1] == n or p[2] == n) and m.res[k] == "-" then return "Playing", C.hp end end
          return "Waiting", C.dim
        end
      end
    end
    return "Next round", C.dim
  end
  if seat.num == "-" then return T.state == "call" and "Next round" or T.round > 1 and "Waiting" or "Joining", C.dim end
  return "Ready", C.hp
end

-- A question in the menu, with the whole name in it.
local function ask(anchor, question, yes, no, onYes)
  menu:Open(anchor, { { heading = question }, { text = yes, accent = C.low, onClick = onYes }, { text = no } }, 220)
end

local function seatMenu(b)
  local t, name = App().tables, b.name
  local T = t:Table()
  if not name and T and T.mine then return people.box:SetFocus() end
  if not name or same(name, App().me) then return end
  local items = {}
  if not Tables.IsDummy(name) then
    items[1] = { text = "See the scores", onClick = function()
      OmnyForever.OpenHub("Arcade")
      ns.Scores.ShowPlayer(name)
    end }
  end
  if T and T.mine and T.state ~= "call" then
    if Tables.IsDummy(name) then items[1] = { text = "Remove dummy", onClick = function() t:Remove(name) end }
    else
      items[2] = { text = "Make host", onClick = function()
        ask(b, "Make " .. short(name) .. " the host?", "Yes, hand it over", "Cancel", function() t:MakeHost(name) end)
      end }
      items[3] = { text = "Remove player", accent = C.low, onClick = function()
        ask(b, "Remove " .. short(name) .. "?", "Yes, remove", "Cancel", function() t:Remove(name) end)
      end }
    end
  end
  if items[1] then menu:Open(b, items, 160) end
end

local function newSeat()
  local b = CreateFrame("Button", nil, frame)
  b.fill = Style.Fill(b, C.panel)
  Style.Border(b, C.line)
  Style.Highlight(b, 0.10)
  b.stripe = Style.Rect(b, C.accent, "ARTWORK")
  b.stripe:SetPoint("TOPLEFT")
  b.stripe:SetPoint("BOTTOMLEFT")
  b.stripe:SetWidth(3)
  b.face = ns.Avatar.New(b, 32)
  b.face:SetPoint("LEFT", 10, 0)
  b.who = Style.Text(b, "GameFontHighlight", C.text)
  b.who:SetPoint("BOTTOMLEFT", b, "LEFT", FACE_X, 2)
  b.state = Style.Text(b, "GameFontHighlightSmall", C.dim)
  b.state:SetPoint("TOPLEFT", b, "LEFT", FACE_X, -3)
  for _, fs in ipairs({ b.who, b.state }) do
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
  end
  b.free = Style.Text(b, "GameFontHighlightSmall", C.faint)
  b.free:SetPoint("CENTER")
  b.free:SetText("Open seat")
  b:SetScript("OnClick", seatMenu)
  b:SetScript("OnEnter", function(self) if self.name then ns.Avatar.Tooltip(self, self.name) end end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return b
end

-- name: who sits there; nil: nobody, then words say what a free one is for, click: whether it leads to the search box.
local function fillSeat(b, name, words, click)
  b.name = name
  for _, part in ipairs({ b.stripe, b.face, b.who, b.state }) do part:SetShown(name ~= nil) end
  b.free:SetShown(name == nil)
  b.free:SetText(not name and words or "Open seat")
  b:EnableMouse(name ~= nil or click == true)
  tint(b.fill, not name and FREE or same(name, App().me) and MINE or C.panel)
  if not name then return end
  b.face:SetPlayer(name)
  local room = b.w - FACE_X - 6
  ns.Avatar.Fit(b.who, named(name), named(name, true), room)
  b.who:SetWidth(room)
  b.state:SetText(words)
  b.state:SetWidth(room)
  tint(b.stripe, classColor(name))
end

local function refreshSeats(T, inNight)
  local coming = {}
  for _, i in ipairs(T and T.mine and App().invites.sent or {}) do if i.state == "sent" or i.state == "there" then coming[#coming + 1] = i.name end end
  for i, b in ipairs(seats) do
    local seat = T and T.seats[i]
    if seat then
      local words, color = doing(T, i)
      if not inNight then words, color = "Is in", C.hp end
      fillSeat(b, seat.name, (same(seat.name, T.host) and "Host  ·  " or "") .. Style.Colored(words, color))
    elseif not T and i == 1 then fillSeat(b, App().me, "Not started yet")
    elseif T and T.mine then
      local name = coming[i - #T.seats]
      fillSeat(b, nil, name and "Waiting for " .. named(name, true) or "+  Invite", true)
    else fillSeat(b) end
  end
end

-- The players ------------------------------------------------------------------------------------------------------
-- Everybody one could play with (App.People), in parts that fold: the group, friends, recent players, on request the
-- guild. On top the invitations to me, and whoever was typed in and is in no list. The search box filters.

local STATUS = { ready = { "Has Omny Arcade", C.text, 3 }, busy = { "Playing something else", C.amber, 3 }, dnd = { "Do not disturb", C.dim, 4 },
  asking = { "Asking...", C.dim, 5 }, version = { "Another Arcade version", C.low, 6 } }
local SENT = { sent = { "Inviting...", C.dim }, there = { "Invited, no answer yet", C.amber }, no = { "Does not come", C.low }, dnd = { "Do not disturb", C.dim },
  quiet = { "No reply yet", C.dim } }
local PARTS = { { "group", "Your group" }, { "friend", "Friends" }, { "recent", "Recent players" }, { "guild", "Guild" } }
local ACCESS = { g = "Group & friends", i = "Invite only" }
local entries, folded = {}, { guild = true }

-- The word below a name, its colour, its place in the part, and what the button does: "join", "invite", "again",
-- "undo", nil: there is none.
local function describe(p, T, nights)
  if T and Tables.SeatOf(T, p.name) then return "At the table", C.hp, 2 end
  for _, night in ipairs(nights) do
    if night ~= T and same(night.host, p.name) then return "Hosts a game night", C.accent, 1, not T and #night.seats < Tables.SEATS and "join" or nil, night.id end
    if night ~= T and Tables.SeatOf(night, p.name) then return "In " .. first(night.host) .. "'s game night", C.accent, 2 end
  end
  local mine = not T or T.mine
  local sent = T and T.mine and App().invites:To(p.name)
  if sent then
    local def = SENT[sent.state]
    local offline = (sent.state == "sent" or sent.state == "quiet") and ns.Comm.line:State(p.name) == "offline"
    return offline and "Offline, hears of it later" or def[1], offline and C.dim or def[2], 2, (sent.state == "sent" or sent.state == "there") and "undo" or "again"
  end
  if p.unreachable then return "Only the first name is known", C.faint, 8 end
  if App().CanInvite(p.version) == false then return "Has " .. p.version .. ", needs " .. App().INVITES_NEED, C.low, 6 end
  if p.online == false then return "Offline", C.faint, 7 end
  local free = mine and (not T or #T.seats < Tables.SEATS) and "invite" or nil
  local def = STATUS[p.status]
  if def then return def[1], def[2], def[3], p.status ~= "version" and free or nil end
  if p.typed and not p.name:find(" ", 1, true) then return "First name and surname, please", C.dim, 1 end
  return p.version and "Had Omny Arcade" or p.status == "silent" and "No answer" or p.from == "group" and "No Omny Arcade seen" or "Not known if they have it", C.faint, p.version and 4 or 5, free
end

local function searched()
  local text = people.box:GetText() or ""
  return text:match("^%s*(.-)%s*$"):lower()
end

local function gather(T, nights)
  for i = #entries, 1, -1 do entries[i] = nil end
  if not T and App().invites.mine[1] then
    entries[1] = { head = "Invitations", count = #App().invites.mine }
    for _, i in ipairs(App().invites.mine) do entries[#entries + 1] = { name = i.from, invited = i, word = App().InviteWords(i, true), color = C.text } end
  end
  local all, search, known = App().People(), searched(), false
  local typedAt = #entries + 1
  for _, part in ipairs(PARTS) do
    local list = {}
    for _, p in ipairs(all) do
      known = known or p.name:lower() == search
      if p.from == part[1] and (search == "" or p.name:lower():find(search, 1, true)) then
        local e = { name = p.name, class = p.class, at = #list }
        e.word, e.color, e.rank, e.act, e.night = describe(p, T, nights)
        list[#list + 1] = e
      end
    end
    table.sort(list, function(a, b)
      if a.rank ~= b.rank then return a.rank < b.rank end
      return a.at < b.at
    end)
    if list[1] then
      local shut = folded[part[1]] and search == ""
      entries[#entries + 1] = { head = part[2], key = part[1], count = #list, shut = shut }
      if not shut then for _, e in ipairs(list) do entries[#entries + 1] = e end end
    end
  end
  local typed = App().ProperName(search)
  if search ~= "" and not known and ns.Protocol.IsName(typed) and not same(typed, App().me) and (not T or T.mine) then
    local p = { name = typed, typed = true, status = App().lobby:StatusOf(typed, ns.Game.Now()), version = App().lobby:Known(typed) }
    local e = { name = typed }
    e.word, e.color, e.rank, e.act, e.night = describe(p, T, nights)
    table.insert(entries, typedAt, e)
  end
end

local LABEL = { join = "Join", invite = "Invite", again = "Again", undo = "Undo" }
local function press(b)
  local e = b.entry
  if not e then return end
  if e.invited then App().Accept(e.invited.id)
  elseif e.act == "join" then App().JoinNight(e.night)
  elseif e.act == "undo" then App().Uninvite(e.name)
  elseif e.act and App().Invite(e.name) and searched() ~= "" then people.box:SetText("") end
  refresh()
end

-- Enter in the search box invites: the only one who is left in the list, or the name as it is typed.
local function typedIn(text)
  local only, n = nil, 0
  gather(App().tables:Table(), App().tables:List())
  for _, e in ipairs(entries) do if e.act == "invite" or e.act == "again" then only, n = e, n + 1 end end
  return text:match("%S") ~= nil and App().Invite(n == 1 and only.name or text)
end

local function addDummy()
  local t = App().tables
  if t:Table() or App().StartNight() then t:AddDummy() end
end

local function chooseAccess(b)
  local now, items = App().tables:Table() and App().tables:Table().access or App().NightAccess(), { { heading = "Who may come?" } }
  for _, def in ipairs({ { "g", "Group & friends, without asking" }, { "i", "Only whom you invite" } }) do
    items[#items + 1] = { text = def[2], active = now == def[1], onClick = function() App().SetNightAccess(def[1]) end }
  end
  menu:Open(b, items, 230)
  menu.box:ClearAllPoints()
  menu.box:SetPoint("BOTTOMLEFT", b, "TOPLEFT", 0, 3)
end

local function newPerson(row)
  row.card = Style.Rect(row, C.title, "BACKGROUND")
  row.card:SetPoint("TOPLEFT")
  row.card:SetPoint("BOTTOMRIGHT", 0, 2)
  row.stripe = Style.Rect(row, C.accent, "ARTWORK")
  row.stripe:SetPoint("TOPLEFT")
  row.stripe:SetPoint("BOTTOMLEFT", 0, 2)
  row.stripe:SetWidth(2)
  row.act = Style.Button(row, "", 46, 22, press)
  row.act:SetPoint("RIGHT", -6, 1)
  row.no = Style.Button(row, "No", 28, 22, function(b)
    if b.entry and b.entry.invited then App().Refuse(b.entry.invited.id) end
    refresh()
  end)
  row.no:SetPoint("RIGHT", row.act, "LEFT", -4, 0)
  row.who = Style.Text(row, "GameFontHighlightSmall", C.text)
  row.who:SetPoint("BOTTOMLEFT", row, "LEFT", 10, 2)
  row.word = Style.Text(row, "GameFontHighlightSmall", C.dim)
  row.word:SetPoint("TOPLEFT", row, "LEFT", 10, -1)
  for _, fs in ipairs({ row.who, row.word }) do
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
  end
  row.head = Style.Text(row, "GameFontNormalSmall", C.dim)
  row.head:SetPoint("BOTTOMLEFT", 1, 7)
  row:SetScript("OnEnter", function(self) if self.name then ns.Avatar.Tooltip(self, self.name) end end)
  row:SetScript("OnLeave", function() GameTooltip:Hide() end)
  row:SetScript("OnClick", function(self)
    local e = entries[self.index]
    if not e or not e.key or searched() ~= "" then return end
    folded[e.key] = not folded[e.key]
    refresh()
  end)
end

local function showPerson(row, i)
  local e = entries[i]
  local person = e.head == nil
  row.name = e.name
  for _, part in ipairs({ row.card, row.stripe, row.who, row.word }) do part:SetShown(person) end
  row.head:SetShown(not person)
  local label = person and (e.invited and "Join" or LABEL[e.act]) or nil
  row.act:SetShown(label ~= nil)
  row.no:SetShown(e.invited ~= nil)
  row.act.entry, row.no.entry = e, e
  if not person then
    row.head:SetText((e.key and (e.shut and "+  " or "-  ") or "") .. e.head .. "  ·  " .. e.count)
    return
  end
  row.act.label:SetText(label or "")
  local room = row.width - 16 - (label and 52 or 0) - (e.invited and 32 or 0)
  ns.Avatar.Fit(row.who, named(e.name, false, e.class), named(e.name, true, e.class), room)
  row.who:SetWidth(room)
  row.word:SetWidth(room)
  row.word:SetText(e.word)
  ink(row.word, e.color)
  tint(row.stripe, classColor(e.name, e.class))
end

local function buildPeople()
  local f = newPanel()
  people = { frame = f }
  people.title = newText(f, "GameFontHighlight", C.text, 13)
  people.count = Style.Text(f, "GameFontHighlightSmall", C.dim)
  people.count:SetPoint("TOPRIGHT", -INSET, -14)
  people.box = ns.Opponents.Box(f, "Search or type a full name", typedIn)
  people.box:SetPoint("TOPLEFT", INSET, -36)
  people.none = newText(f, "GameFontHighlightSmall", C.dim, 72)
  people.none:SetSpacing(3)
  people.list = List.New(f, PERSON_H, newPerson, showPerson)
  people.list.frame:SetPoint("TOPLEFT", INSET, -36 - BOX_H)
  people.rule = newRule(f)
  people.rule:SetPoint("BOTTOMLEFT", INSET, PEOPLE_FOOT_H)
  people.rule:SetPoint("BOTTOMRIGHT", -INSET, PEOPLE_FOOT_H)
  people.access = Style.Button(f, "", 10, 24, chooseAccess)
  people.access:SetPoint("BOTTOMLEFT", INSET, 40)
  people.practice = Style.Text(f, "GameFontHighlightSmall", C.dim)
  people.practice:SetPoint("LEFT", f, "BOTTOMLEFT", INSET, 22)
  people.dummy = Style.Button(f, "Add dummy", 82, 24, addDummy)
  people.dummy:SetPoint("RIGHT", f, "BOTTOMRIGHT", -INSET, 22)
end

-- T: the night I am in, nil: none.
local function refreshPeople(T, nights)
  local host = not T or T.mine
  gather(T, nights)
  local sent = 0
  for _, i in ipairs(App().invites.sent) do if i.state == "sent" or i.state == "there" then sent = sent + 1 end end
  people.title:SetText(host and "Invite players" or "Players")
  people.count:SetText(sent > 0 and sent .. " invited" or "")
  people.none:SetShown(#entries == 0)
  people.none:SetText(searched() ~= "" and "Nobody by that name here. Type the whole name, first name and surname."
    or "Nobody here yet. Your group, friends who are online and those you have played with show up here.\n\nAnybody else: type the full name above.")
  people.list.frame:SetShown(#entries > 0)
  people.list:Refresh(#entries)
  people.dummy:SetShown(host)
  setUsable(people.dummy, not T or #T.seats < Tables.SEATS and T.state ~= "call")
  people.access:SetShown(host)
  people.access.label:SetText("Open to: " .. ACCESS[T and T.access or App().NightAccess()])
  people.practice:SetText(host and "Practice" or first(T.host) .. " invites the players.")
end

-- The games ----------------------------------------------------------------------------------------------------------

local function blurbOf(key) return (Tables.GAMES[key] or Games.Get(key)).blurb end

local function click(key)
  local t = App().tables
  local T, m = t:Table(), t:Match()
  if not T then
    if t:List()[1] then return App().Print("Join the game night first, then you can suggest games.") end
    if App().StartNight() then App().PickGame(key) end
    return
  end
  if T.state == "call" then return end -- the round is called: nothing changes any more
  if not T.mine then
    look = look ~= key and key ~= T.key and key or nil
    return refresh()
  end
  if m and m.over then seen = m.id end
  App().PickGame(key)
end

local function posters(list, small)
  local out = {}
  for i, key in ipairs(list) do
    out[i] = { key = key, name = small and SHORT[key] or Tables.GameName(key), art = key == "group" and "solitaire" or nil }
  end
  return out
end

local function buildMiddle()
  local f = newPanel()
  middle = { frame = f }
  middle.title = newText(f, "GameFontHighlight", C.text, 13, true)
  shelf = Shelf.New(f, { large = { head = "2 to 5 players", posters = posters(Tables.ORDER) },
    small = { head = "1 vs 1  ·  take turns or play in pairs", posters = posters(Games.Offered(Tables.PAIRS), true) }, click = click })
  shelf.frame:SetPoint("TOPLEFT", INSET, -36)
  local d = CreateFrame("Frame", nil, f)
  middle.below = d
  d:SetPoint("BOTTOMLEFT", INSET, 8)
  local rule = newRule(d)
  rule:SetPoint("TOPLEFT")
  rule:SetPoint("TOPRIGHT")
  middle.name = Style.Text(d, "GameFontHighlight", C.text)
  middle.name:SetPoint("TOPLEFT", 0, -9)
  middle.right = Style.Text(d, "GameFontHighlightSmall", C.dim)
  middle.right:SetPoint("TOPRIGHT", 0, -10)
  middle.rules = Panel.RulesButton(d, function() return middle.rulesOf end)
  middle.rules:SetPoint("TOPRIGHT", 4, -7)
  middle.blurb = Style.Text(d, "GameFontHighlightSmall", C.dim)
  middle.blurb:SetPoint("TOPLEFT", 0, -26)
  middle.blurb:SetJustifyH("LEFT")
  middle.blurb:SetWordWrap(false)
  step = SetupStep.New(d)
  step.frame:SetPoint("TOPLEFT", 0, -46)
  middle.lines = newLines(d)
end

local TITLES = { nobody = "Choose a game", invited = "Choose a game", others = "What they play", joining = "What they play", read = "Suggest a game", suggest = "Suggest a game",
  call = "The next round" }
local function middleTitle(T, state)
  if state == "pick" then return T.round == 1 and "Choose a game" or "Choose the next game" end
  if state == "run" then return T.mine and "Choose the next game" or "Suggest the next game" end
  if state == "over" then return T.mine and "Play again or choose a game" or "Suggest a game" end
  return TITLES[state]
end

local function refreshPosters(T, inNight, state, m)
  local now = T and T.state == "run"
  shelf.frame:SetAlpha(state == "call" and 0.45 or 1)
  for key, poster in pairs(shelf.posters) do
    local isNow = now and T.key == key
    local isNext = T and (App().nextGame == key or not now and T.key == key and not (state == "over" and T.game == m.game))
    local last = state == "over" and m.key == key
    poster:SetTag(isNow and "Playing" or isNext and (now or T.round > 1) and "Next" or last and "Last" or nil, not last or isNext)
    poster:SetChosen(T ~= nil and (look == key or not look and (isNow or not now and T.key == key)) or false)
    local names = inNight and App().tables:Wishes(key) or {}
    for i, name in ipairs(names) do names[i] = same(name, App().me) and "You" or first(name) end
    poster:SetWish(names[1] and concat(names, ", ") or nil)
  end
end

-- What stands below the posters: a name, a line, and options or lines.
local function below(name, blurb, rules, right)
  middle.name:SetText(name)
  middle.blurb:SetText(blurb or "")
  middle.rulesOf = rules
  middle.rules:SetShown(rules ~= nil)
  middle.right:SetText(right or "")
  middle.lines.frame:SetPoint("TOPLEFT", 0, blurb and -46 or -28)
end

-- The host's options, with who plays a game for two on top; for everybody else to read.
local function optionRows(T, mine)
  local _, set = Setup.Read(T.game)
  local rows = SetupStep.Rows(T.key, mine and function() App().tables:Pick(Setup.Next(T.key)) end or nil, set)
  if Tables.GameOf(T.key).duel and #T.seats >= 3 then
    local row = { name = "Who plays", choices = {} }
    for i, def in ipairs({ { "p", "Play in pairs" }, { "s", "Winner stays" } }) do
      row.choices[i] = { label = def[2], chosen = Tables.Who(T) == def[1], pick = mine and function() App().tables:SetWho(def[1]) end or nil }
    end
    table.insert(rows, 1, row)
  end
  for _, row in ipairs(rows) do row.hint = nil end
  return rows
end

-- "Bob against Marigold", and how it stands; a click watches it.
local function pairLines(m)
  local lines = {}
  for i, p in ipairs(Duels.List(m)) do
    local a, b, res, info = m.names[p[1]], m.names[p[2]], m.res[i], m.info[i]
    local won = tonumber(res) and m.names[p[tonumber(res)]]
    local right = res == "-" and info[2] .. " : " .. info[3] or res == "d" and "a draw" or res == "x" and "called off"
      or named(won, true) .. (same(won, App().me) and " win" or " wins")
    local watch = res == "-" and App().CanWatch(i)
    lines[i] = { left = named(a, true) .. " against " .. (same(b, App().me) and "you" or named(b, true)), right = right .. (watch and "   Watch" or ""),
      color = watch and C.accent or C.text, chosen = i == m.pair, click = watch and function() App().WatchPair(i) end or nil }
  end
  if m.over then return lines end
  local busy, waiting = {}, {}
  for _, p in ipairs(Duels.List(m)) do busy[p[1]], busy[p[2]] = true, true end
  for i, name in ipairs(m.names) do if not busy[i] then waiting[#waiting + 1] = named(name, true) end end
  if waiting[1] then lines[#lines + 1] = { left = concat(waiting, ", "), right = m.who == "s" and "waiting for the winner" or "having a break" } end
  return lines
end

local function standingLines(t, m)
  local lines = {}
  for i, x in ipairs(t:Standings()) do
    lines[i] = { left = x.place .. ".  " .. named(x.name), right = Places.Count(m, x), color = x.gone and C.faint or C.text, chosen = x.seat == m.me }
  end
  return lines
end

local function wishLines(key)
  local lines = {}
  for i, name in ipairs(App().tables:Wishes(key)) do lines[i] = { left = named(name), right = same(name, App().me) and "suggest it" or "suggests it" } end
  return lines
end

local function refreshMiddle(T, state, m)
  local t, rows, lines = App().tables, nil, nil
  middle.title:SetText(middleTitle(T, state))
  if state == "suggest" then
    below(Tables.GameName(look), blurbOf(look), look)
    lines = wishLines(look)
  elseif m then
    below(Tables.GameName(m.key), nil, nil, state == "run" and "Live standings" or "Final standings")
    lines = m.pairs and pairLines(m) or standingLines(t, m)
  elseif T and T.key then
    below(Tables.GameName(T.key), blurbOf(T.key), T.game)
    rows = optionRows(T, state == "pick")
  else below("For two to five", "Pick a game now or wait for the others. It can change between rounds.") end
  step.frame:SetShown(rows ~= nil)
  if rows then step:Refresh(rows) end
  middle.lines.frame:SetShown(lines ~= nil)
  if lines then middle.lines:Set(lines) end
  refreshPosters(T, t:Table() ~= nil, state, m)
end

-- What is on now ----------------------------------------------------------------------------------------------------------

local function buildAction()
  local f = newPanel()
  action = { frame = f }
  local wash = Style.Rect(f, { C.accent[1], C.accent[2], C.accent[3], 0.09 }, "BORDER")
  wash:SetPoint("TOPLEFT", 1, -1)
  wash:SetPoint("BOTTOMRIGHT", -1, 1)
  local top = Style.Rect(f, C.accent, "ARTWORK")
  top:SetPoint("TOPLEFT")
  top:SetPoint("TOPRIGHT")
  top:SetHeight(2)
  action.caption = newText(f, "GameFontNormalSmall", C.accent, 13, true)
  action.title = newText(f, "GameFontHighlightLarge", C.text, 29, true)
  action.text = newText(f, "GameFontHighlightSmall", C.dim, 51)
  action.text:SetSpacing(2)
  local function run(b) if b.click then b.click() end end
  action.button = Style.PrimaryButton(f, "", 10, 34, run)
  action.button:SetPoint("TOPLEFT", INSET, -88)
  action.second = Style.Button(f, "", 10, 24, run)
  action.second:SetPoint("TOPLEFT", INSET, -128)
  action.note = newText(f, "GameFontHighlightSmall", C.dim, 159)
  action.note:SetSpacing(2)
end

local function head(caption, title, text)
  action.caption:SetText(caption)
  action.title:SetText(title)
  action.text:SetText(text or "")
end

-- The big button: look "go", "stop" or "off" (a dead one); no label: none.
local function act(label, style, onClick)
  local b = action.button
  b:SetShown(label ~= nil)
  if not label then return end
  b.click = onClick
  b.label:SetText(label)
  if b.look == style then return end
  b.look = style
  b:EnableMouse(style ~= "off")
  tint(b.fill, style == "go" and C.accent or STOP)
  ink(b.label, style == "go" and INK or style == "off" and C.dim or C.text)
end

local function second(label, onClick)
  action.second:Show()
  action.second.label:SetText(label)
  action.second.click = onClick
end

local function note(text) action.note:SetText(text) end

local function meanwhile()
  local solved = ns.Book.Daily(ns.Solo.Today())
  second(solved and "Play Solitaire meanwhile" or "Play today's Daily", function() ns.SolitaireWindow.Show(not solved and "daily" or nil) end)
end

local WHY = { c = "Rounds skip you until the fight is over.", a = "Rounds skip you while you are away (/afk).", d = "Rounds skip you until your Challenge is over." }

-- Why I sit out, with the way back in where it takes a click. true: I do.
local function outNow()
  local out = App().tables:Out()
  if out == "x" or out == "idle" then act("Rejoin", "go", function() App().tables:SitOut(false) end)
  elseif out then
    act(OUT[out], "off")
    note(WHY[out])
  end
  return out ~= nil
end

local function autoSwitch(T)
  if T.round ~= 1 then return end
  local t = App().tables
  local on = t:Auto()
  second("Auto-start round 1  ·  " .. (on and "On" or "Off"), function()
    App().SetSetting("autostart", not on)
    t:SetAuto(not on)
  end)
  note(on and "Starts once somebody is in and nothing changes." or "You start when everybody is ready.")
end

-- The host may start: how many are ready, who is not yet, and the button.
local function startable(T, word)
  local n, waiting, out = count(T)
  local left = App().tables:AutoLeft()
  local text = waiting[1] and "Waiting for " .. concat(waiting, ", ") .. "." or out[1] and "Without " .. concat(out, ", ") .. "." or nil
  local _, invited = App().invites:Waiting()
  if left then text = "Starts by itself in " .. math.ceil(left) .. " s." .. (text and "\n" .. text or invited and "\n" .. named(invited, true) .. " has not answered yet." or "") end
  if Tables.CanStart(T) then act(winnerStays(T) and T.round > 1 and "Start next match" or word .. " with " .. n, "go", function() App().tables:Start() end)
  else act(word, "off") end
  return n - #waiting, text
end

local show = {}

function show.nobody()
  head("ROUND 1", "Open a game night", App().NightAccess() == "i" and "Only whom you invite hears of it."
    or ns.Game.InGroup() and "Your group gets one line in the chat, no popup." or "Invite friends, or add a dummy and practise.")
  act("Start Game Night", "go", App().StartNight)
  note("Or invite somebody, or click a game right away.")
end

function show.invited()
  local i = App().invites.mine[1]
  head("INVITATION", first(i.from) .. " invites you", App().InviteWords(i) .. ".")
  act("Join " .. first(i.from), "go", function() App().Accept(i.id) end)
  second("No, thank you", function() App().Refuse(i.id) end)
  note("You stay in for every round until you leave.")
end

function show.others(T)
  head("YOU CAN JOIN", first(T.host) .. "'s Game Night", T.state == "run" and "They are playing " .. Tables.GameName(T.key) .. ". You play from the next round."
    or T.key and "Next: " .. App().GameWords(T.game) .. "." or "No game picked yet.")
  if #T.seats >= Tables.SEATS then act("All seats are taken", "off") else act("Join " .. first(T.host), "go", function() App().JoinNight(T.id) end) end
  second("Start my own", App().StartNight)
  note("You stay in for every round until you leave.")
end

function show.joining(T)
  head("GAME NIGHT", "Joining...", "Waiting for " .. short(T.host) .. " to give you a seat.")
  act("Cancel", "stop", App().LeaveNight)
end

function show.pick(T)
  local ready, text
  if T.key then ready, text = startable(T, "Start")
  else
    local _, waiting = count(T)
    text = waiting[1] and "Waiting for " .. concat(waiting, ", ") .. "." or "Click a poster."
    act("Start", "off")
  end
  if not T.key then head("ROUND " .. T.round, "Choose a game", text)
  elseif Tables.CanStart(T) then head("ROUND " .. T.round, ready .. (ready == 1 and " player" or " players") .. " ready", text or "Everybody is in.")
  else head("ROUND " .. T.round, "It takes two", text or "Others can join now, or add a dummy.") end
  autoSwitch(T)
end

function show.read(T)
  head("ROUND " .. T.round, App().tables:Out() and "You sit out" or "You're in", T.key and first(T.host) .. " starts the round. You have 5 seconds then to sit out."
    or first(T.host) .. " picks the first game.")
  act(nil)
  outNow()
end

function show.suggest(T)
  local wished = App().tables.s.wish == look
  head("SUGGEST A GAME", Tables.GameName(look), wished and first(T.host) .. " sees your name on the poster." or "Your name stands on the poster then, for everybody to see.")
  act(wished and "Take it back" or "Suggest it", wished and "stop" or "go", function() App().tables:Wish(look) end)
  second("Back", function()
    look = nil
    refresh()
  end)
end

function show.call(T)
  local n, late, out = count(T)
  head("ROUND " .. T.round, "Starts in " .. max(0, math.ceil(T.callAt - ns.Game.Now())) .. " s", Tables.GameName(T.key) .. " with " .. (n - #late) .. ".\n"
    .. (out[1] and "Without " .. concat(out, ", ") .. "." or "It opens by itself."))
  if T.mine then return act("Cancel start", "stop", function() App().tables:StopCall() end) end
  if not outNow() then act("Sit out", "stop", function() App().tables:SitOut(true) end) end
end

function show.run(T, m)
  local t = App().tables
  head("ROUND " .. m.round, "Round in progress", Tables.GameName(m.key) .. " with " .. #m.names .. ".")
  if App().nextGame then note("Next: " .. Tables.GameName(App().nextGame) .. ".") elseif T.mine then note("Click a game to have it next.") end
  if t:Playing() then return act("Show game", "go", App().ShowGame) end
  for i in ipairs(m.pairs and Duels.List(m) or {}) do
    if App().CanWatch(i) and m.res[i] == "-" then
      act("Watch", "go", function() App().WatchPair(i) end)
      return meanwhile()
    end
  end
  if m.me and not m.pairs then return act("Show game", "go", App().ShowGame) end
  meanwhile()
  if not m.me and outNow() then return end
  act("You play next round", "off")
  if m.pairs and m.key == "cards" then note("Class Duel cannot be watched yet.") end
end

-- What the round has brought me, in a line.
local function gained(m)
  local gain = App().GainOf(m.id) or m.pair and App().GainOf(Duels.Id(m))
  if not gain or gain.early then return "" end
  return "+" .. gain.xp .. " XP" .. (gain.up and "  ·  " .. Style.Colored("Level " .. gain.level, C.accent) or "") .. "\n"
end

local function whoWon(t, m)
  local list, best = t:Standings(), {}
  for _, x in ipairs(list) do if x.place == 1 then best[#best + 1] = x end end
  if m.pairs and #Duels.List(m) > 1 then return "All matches are over" end
  if #best > 1 or list[1] and list[1].result == "draw" then return "A draw" end
  if not best[1] then return "Called off" end
  return best[1].seat == m.me and "You win" or short(plain(best[1].name)) .. " wins"
end

function show.over(T, m)
  local again = T.game == m.game
  head("ROUND " .. m.round .. "  ·  RESULT", whoWon(App().tables, m), gained(m) .. (not again and "Next: " .. Tables.GameName(T.key) .. "."
    or T.mine and "Same settings." or first(T.host) .. " picks the next game."))
  if T.state == "run" then return act("One moment...", "off") end
  if not T.mine then
    act(nil)
    return outNow()
  end
  local _, text = startable(T, again and "Play again" or "Start")
  note(text or "")
  second("Edit settings", function()
    seen = m.id
    refresh()
  end)
end

-- Tonight ---------------------------------------------------------------------------------------------------------------------

-- The menu of a button at the lower edge opens upwards.
local function upwards(b)
  menu.box:ClearAllPoints()
  menu.box:SetPoint("BOTTOMRIGHT", b, "TOPRIGHT", 0, 3)
end

local function manage(b)
  local T, heir = App().tables:Table(), App().tables:Heir()
  local items = {}
  if heir then items[1] = { text = "Leave, " .. short(heir) .. " takes over", onClick = App().LeaveNight } end
  items[#items + 1] = { text = heir and "End for everyone" or "End Game Night", accent = C.low, onClick = function()
    if not heir then return App().EndNight() end
    ask(b, "End it for all " .. #T.seats .. "?", "Yes, end it", "Cancel", App().EndNight)
    upwards(b)
  end }
  menu:Open(b, items, 240)
  upwards(b)
end

local function buildTonight()
  local f = newPanel()
  tonight = { frame = f, lines = newLines(f) }
  tonight.lines.frame:SetPoint("TOPLEFT", INSET, -6)
  tonight.rule = newRule(f)
  tonight.rule:SetPoint("BOTTOMLEFT", INSET, FOOT_H)
  tonight.rule:SetPoint("BOTTOMRIGHT", -INSET, FOOT_H)
  tonight.sit = Style.Button(f, "Sit out", 10, 24, function() App().tables:SitOut(not App().tables:Out()) end)
  tonight.sit:SetPoint("BOTTOMLEFT", INSET, 10)
  tonight.leave = Style.Button(f, "Leave", 10, 24, function(b)
    local T = App().tables:Table()
    if T and T.mine then manage(b) else App().LeaveNight() end
  end)
  tonight.leave:SetPoint("BOTTOMRIGHT", -INSET, 10)
end

-- T: the night I am in, nil: none.
local function refreshTonight(T)
  local t, lines, list = App().tables, { { head = "TONIGHT" } }, {}
  for i, seat in ipairs(T and T.seats or {}) do list[i] = { name = seat.name, wins = seat.wins, at = i } end
  table.sort(list, function(a, b)
    if a.wins ~= b.wins then return a.wins > b.wins end
    return a.at < b.at
  end)
  local rounds = T and t.s.rounds or {}
  if not rounds[1] and not (list[1] and list[1].wins > 0) then lines[2] = { text = "Wins appear after round one." }
  else for _, x in ipairs(list) do lines[#lines + 1] = { left = named(x.name), right = tostring(x.wins), crown = true } end end
  if rounds[1] then lines[#lines + 1] = { head = "ROUNDS" } end
  for _, r in ipairs(rounds) do
    local names = {}
    for i, name in ipairs(r.winners) do names[i] = named(name, true) end
    lines[#lines + 1] = { left = r.round .. ".  " .. (SHORT[r.key] or Tables.GameName(r.key)), color = C.text,
      right = #names > 1 and #names .. " winners" or names[1] or "nobody" }
  end
  tonight.lines:Set(lines)
  for _, part in ipairs({ tonight.rule, tonight.sit, tonight.leave }) do part:SetShown(T ~= nil) end
  local out = t:Out()
  tonight.sit.label:SetText((out == "x" or out == "idle") and "Rejoin" or "Sit out")
  tonight.leave.label:SetText(T and T.mine and "Manage" or "Leave")
end

-- The window ---------------------------------------------------------------------------------------------------------------------

local function layout(w, h)
  local small = w < 900 or h < 560
  local gap, seatH = small and 7 or 10, small and 50 or 58
  local each = floor((w - (Tables.SEATS + 1) * gap) / Tables.SEATS)
  for i, b in ipairs(seats) do
    b.w = i == Tables.SEATS and w - 2 * gap - (i - 1) * (each + gap) or each
    b:SetSize(b.w, seatH)
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", gap + (i - 1) * (each + gap), -TITLE_H - gap)
  end
  local top, bodyH = TITLE_H + seatH + 2 * gap, h - TITLE_H - seatH - 3 * gap
  local leftW, rightW = min(270, max(210, floor(w * 0.2535))), min(250, max(186, floor(w * 0.2225)))
  local midW = w - leftW - rightW - 4 * gap
  local function place(panel, x, y, width, height)
    panel.frame:ClearAllPoints()
    panel.frame:SetPoint("TOPLEFT", x, -y)
    panel.frame:SetSize(width, height)
  end
  place(people, gap, top, leftW, bodyH)
  people.none:SetWidth(leftW - 2 * INSET)
  people.box:SetWidth(leftW - 2 * INSET)
  people.access:SetSize(leftW - 2 * INSET, 24)
  people.list:Resize(leftW - 2 * INSET, bodyH - 36 - BOX_H - PEOPLE_FOOT_H - 2)

  place(middle, 2 * gap + leftW, top, midW, bodyH)
  local inner, optionH = midW - 2 * INSET, small and 41 or 44
  local belowH = 46 + 3 * optionH
  middle.below:SetSize(inner, belowH)
  middle.title:SetWidth(inner)
  middle.blurb:SetWidth(inner - 44)
  step:Resize(inner, 3 * optionH, 2, optionH)
  middle.lines:Resize(inner, belowH - 28)
  shelf.def.share = small and 0.63 or 0.57 -- so that the pictures of the large ones zoom by a whole number more
  shelf:Resize(inner, bodyH - 36 - belowH - 18)

  local x = 3 * gap + leftW + midW
  place(action, x, top, rightW, ACTION_H)
  inner = rightW - 2 * INSET
  for _, fs in ipairs({ action.caption, action.title, action.text, action.note }) do fs:SetWidth(inner) end
  action.button:SetSize(inner, 34)
  action.second:SetSize(inner, 24)
  place(tonight, x, top + ACTION_H + gap, rightW, bodyH - ACTION_H - gap)
  tonight.lines:Resize(inner, bodyH - ACTION_H - gap - FOOT_H - 10)
  local half = floor((inner - 6) / 2)
  tonight.sit:SetSize(half, 24)
  tonight.leave:SetSize(half, 24)
end

local function askGroup(quietly)
  askedAt = ns.Game.Now()
  App().AskGroup(quietly)
end

local function build()
  frame = CreateFrame("Frame", "OmnyArcadeNightWindow", UIParent)
  frame:SetFrameStrata("HIGH")
  frame:SetToplevel(true)
  frame:EnableMouse(true)
  Style.Fill(frame, { C.bg[1], C.bg[2], C.bg[3], 1 })
  Style.Border(frame, C.line)
  frame:Hide()
  local bar, title = Style.TitleBar(frame, "Game Night", TITLE_H)
  if GameFontNormalLarge then title:SetFontObject(GameFontNormalLarge) end
  ink(title, C.accent)
  subText = Style.Text(bar, "GameFontHighlightSmall", C.text)
  subText:SetPoint("LEFT", title, "RIGHT", 14, -1)
  local close = Style.Button(bar, "X", 24, 24, function() Window.Hide() end)
  close:SetPoint("RIGHT", -6, 0)
  accessText = Style.Text(bar, "GameFontHighlightSmall", C.dim)
  accessText:SetPoint("RIGHT", close, "LEFT", -14, 0)
  for i = 1, Tables.SEATS do seats[i] = newSeat() end
  buildPeople()
  buildMiddle()
  buildAction()
  buildTonight()
  menu = Style.Menu(frame)
  Window.frame, Window.seats, Window.shelf, Window.menu, Window.action, Window.tonight, Window.people = frame, seats, shelf, menu, action, tonight, people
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
    menu:Close()
    people.box:SetText("")
    look = nil
    ns.Strip.Refresh()
  end)
  tinsert(UISpecialFrames, "OmnyArcadeNightWindow") -- Escape closes it
  ns.Resize.Free(frame, { key = "nightWindow", handle = bar, onResize = function(w, h)
    layout(w, h)
    refresh()
  end })
end

function Window.Show()
  if not App().tables then return end
  if not frame then build() end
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
  local t = App().tables
  local mine, nights = t:Table(), t:List()
  local state, m = Window.State()
  local T = mine or state ~= "invited" and nights[1] or nil -- without a seat: the first of the others, those with a free seat stand first
  subText:SetText(not T and "" or (T.mine and "You're hosting" or "Hosted by " .. short(T.host)) .. "  ·  " .. #T.seats .. " of " .. Tables.SEATS)
  local access = T and T.access or App().NightAccess()
  accessText:SetText(access == "i" and "Invite only" or "Open to group & friends")
  refreshSeats(T, mine ~= nil)
  refreshPeople(mine, nights)
  refreshMiddle(T, state, m)
  action.second:Hide()
  note("")
  show[state](T, m)
  refreshTonight(mine)
end
