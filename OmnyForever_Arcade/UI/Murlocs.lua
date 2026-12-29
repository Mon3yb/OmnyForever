-- Arcade: the Crazy Murlocs window: the title bar of the game night (UI/NightBar.lua) with Rules and X, and the table
-- (UI/MurlocTable.lua) with a card over it for the countdown, the rules, the end of a hand and the result (UI/Overlay.lua).
-- Shows the round of App.tables, also to whoever only looks on; every move goes through its Act. X only closes it: the seat
-- stays, and so does the round. It takes any size (UI/Resize.lua; OmnyArcadeDB.murlocWindow and .sizes).
--
-- For Main.lua: ShowTable(tables), RefreshTable(tables), TableShown, Hide.
local _, ns = ...

local Style, Cards, Murlocs, Places, MurlocTable = ns.Style, ns.MurlocCards, ns.Murlocs, ns.Places, ns.MurlocTable
local C = Style.COLOR
local floor, ceil, max = math.floor, math.ceil, math.max

local Window = {}
ns.MurlocWindow = Window

local TITLE_H = 30
local MIN_W, MIN_H = 620, 480
local SOON = 8 -- seconds left from which on the line says what happens then
local SOUND = { play = "card", draw = "card", hit = "bonk", forgot = "bonk", call = "mrgl", jump = "card", swap = "card", round = "card" } -- by what happened

local frame, night, titleText, tbl, over
local tables, match -- the round on show
local showRules, told, noteSeen, lastCount, lastLeft, said, wasMine, couldJump, called

ns.Resize.Window("murlocWindow", { label = Murlocs.name, y = 20,
  size = function(_, screenH) return 880, math.min(640, floor(screenH * 0.85)) end,
  min = function() return MIN_W, MIN_H end })

local function now() return ns.Game.Now() end

-- Moves --------------------------------------------------------------------------------------------------

local function act(...)
  local done = tables:Act(...)
  if not done then ns.App.Sound("no") end
  Window.Refresh()
end

-- In my turn, or out of it when it is the same card as the one on top.
local function play(id, pick) act(tbl.jump == id and "jump" or "play", id, pick) end

local function clickCard(id)
  if over:IsShown() then return end
  local st = match.st
  local can = tbl.jump == id
  if tbl.myTurn then for _, fit in ipairs(Cards.Playable(st)) do can = can or fit == id end end
  if not can then return ns.App.Sound("no") end
  local choice = Cards.Choice(st, match.me, id)
  if not choice then return play(id) end
  if choice == "color" and #st.hands[match.me] == 1 then return play(id, st.color) end -- the last card: no colour matters any more
  if choice == "player" and st.n == 2 then return play(id, 1) end -- there is only one to swap with
  tbl:Pick(tbl.picking ~= id and id or nil)
  Window.Refresh()
end

-- The stock: one card, all that are pending, or (nothing left in it) the end of my turn.
local function clickStock()
  if over:IsShown() or not tbl.myTurn or tbl.picking then return end
  if Cards.CanDraw(match.st) then act("draw") elseif #match.st.stock == 0 and Cards.CanEnd(match.st) then act("pass") end -- else a click too many would end the turn
end

-- Building ----------------------------------------------------------------------------------------------

local function raise()
  frame:Show()
  frame:Raise()
  over:SetLevel(tbl:Relevel() + MurlocTable.TOP)
end

local function build()
  frame = CreateFrame("Frame", "OmnyArcadeMurlocWindow", UIParent)
  frame:SetFrameStrata("HIGH")
  frame:SetToplevel(true)
  frame:EnableMouse(true)
  Style.Fill(frame, { C.bg[1], C.bg[2], C.bg[3], 1 })
  Style.Border(frame, C.line)
  frame:Hide()
  local bar
  bar, titleText = Style.TitleBar(frame, Murlocs.name, TITLE_H)
  local close = Style.Button(bar, "X", 22, 22, function() Window.Hide() end)
  close:SetPoint("RIGHT", -4, 0)
  local rules = Style.Button(bar, "Rules", 46, 22, function()
    showRules = not showRules
    Window.Refresh()
  end)
  night = ns.NightBar.New(frame, bar, titleText, close, rules)
  tbl = MurlocTable.New(frame, { card = clickCard, stock = clickStock, stop = function() act("pass") end, call = function() act("call") end,
    back = function() act("back") end, pick = function(n) if tbl.picking then play(tbl.picking, n) end end })
  tbl.frame:SetPoint("TOPLEFT", 1, -TITLE_H)
  over = ns.Overlay.New(tbl.frame, function() Window.Hide() end)
  frame:SetScript("OnUpdate", function(_, dt) Window.Tick(dt) end)
  frame:SetScript("OnHide", function()
    showRules = nil
    night.box:Hide()
  end)
  ns.Resize.Free(frame, { key = "murlocWindow", handle = bar, onResize = function(w, h)
    tbl:Resize(w - 2, h - TITLE_H - 1)
    Window.Refresh()
  end })
end

-- Refresh ---------------------------------------------------------------------------------------------------

local function name(seat) return Places.Name(tables, seat) end
local function cards(n) return n .. (n == 1 and " card" or " cards") end

-- Between two hands of a match to points.
local function handCard()
  local st, lines = match.st, {}
  for i, x in ipairs(tables:Standings()) do
    lines[i] = x.place .. ".  " .. Style.Colored(name(x.seat), Places.ColorOf(match, x.seat)) .. ": " .. x.points .. " of " .. match.set.points
      .. (st.quit[x.seat] and ", left the round" or x.seat == st.winner and Style.Colored("  +" .. st.won, C.hp) or ", still held " .. cards(#st.hands[x.seat]))
  end
  local hand, all = Cards.Played(st)
  lines[#lines + 1] = Style.Colored(cards(hand) .. " played" .. (all > hand and ", " .. all .. " in all hands" or ""), C.dim)
  local mine = st.winner == match.me
  return { title = mine and "YOU WIN THE HAND" or name(st.winner):upper() .. " WINS THE HAND", color = mine and C.hp or C.amber,
    text = table.concat(lines, "\n"), width = 440, main = "Next hand in " .. max(0, ceil(tables:Left())) .. " s" }
end

local function refreshCard()
  if showRules and (match.over or tables:Countdown() == 0) then
    return over:Rules(Murlocs.name, Murlocs.Rules(match.set, #match.names), function()
      showRules = nil
      Window.Refresh()
    end)
  elseif match.over then return over:Card(Places.Result(tables, Window.Hide))
  elseif match.quit then
    return over:Card({ title = "YOU LEFT THE ROUND", color = C.dim, text = "A dummy plays on for you.", main = "Close", onMain = Window.Hide })
  elseif tables:Countdown() > 0 then
    return over:Big(tostring(ceil(tables:Countdown())), match.me and "Your cards are below." or "You look on. You play from the next round.")
  elseif match.st.over and not match.st.done then return over:Card(handCard()) end
  over:Hide()
end

local THREAT = { take = function(n) return "take " .. cards(n) end, draw = function() return "draw a card and end your turn" end,
  pass = function() return "end your turn" end }

-- What is to be done now, over my hand; and whether it is my turn.
local function todo()
  local st, me = match.st, match.me
  local WAIT = { 0.902, 0.784, 0.698 } -- readable on the wood
  local function wait(text) return Style.Colored(text, WAIT), false end
  local function gold(text, mine) return Style.Colored(text, MurlocTable.GOLD), mine end
  local due = Cards.Due(st)
  if not due then return "", false end
  if match.away then return gold("You are away. A dummy plays for you.", false) end
  if st.owes > 0 and st.owes == me then return gold("One card left: call it, or take two!", false) end
  if st.owes > 0 then return wait(name(st.owes) .. " has one card left. Will there be a Mrgl?") end
  if due ~= me then
    local far = me and Cards.Between(st, due, me) or 0
    if st.dir < 0 then far = (st.n - far) % st.n end
    local next = not me and ". You are watching." or far == 1 and ". You are next." or ". You are on in " .. far .. " turns."
    if st.pending > 0 then return wait(name(due) .. " faces " .. Style.Colored("+" .. st.pending, MurlocTable.RED) .. "|c" .. Style.Hex(WAIT) .. next) end
    return wait(name(due) .. " is thinking" .. next)
  end
  local left = max(0, ceil(tables:Left()))
  if left <= SOON then
    local what, n = Murlocs.Threat(match)
    local text, last = THREAT[what](n), match.missed + 1 >= Murlocs.Pace(#match.names, "AWAY")
    return gold(left .. " s, then you " .. (last and text:gsub(" and .*", "") .. " and a dummy plays on for you" or text) .. ".", true)
  end
  if tbl.picking then return Cards.Choice(st, me, tbl.picking) == "player" and "Whose hand do you take? Click a player." or "Pick a colour. Click the card again to cancel.", true end
  local can, more = #Cards.Playable(st) > 0, Cards.CanDraw(st)
  if st.pending > 0 then
    local _, n = Murlocs.Threat(match)
    local take = Style.Colored(cards(n), MurlocTable.RED) .. "."
    return can and "Pass it on, or take " .. take or (st.from > 0 and st.from ~= me and name(st.from):match("^%S+") .. " hit you: take " or "Take ") .. take, true
  end
  if #st.drew > 0 then
    if can then return more and "This fits. Play, draw again or end your turn." or "Play a card or end your turn.", true end
    return not more and "Nothing fits. End your turn." or st.draws == 9 and "Still nothing. Keep drawing." or "Nothing fits. Draw again or end your turn.", true
  end
  if not can then return more and "Nothing fits: draw a card." or "No cards left. Pass.", true end
  local top = Cards.ALL[st.pile[#st.pile]]
  return "Play " .. Cards.COLORS[st.color] .. (top.s > 0 and " or a " .. (top.r or Cards.WORDS[top.k]) or "") .. "."
    .. (match.calling and Style.Colored(" Mrgl! is called.", MurlocTable.GOLD) or ""), true
end

local function refreshLine()
  if tables:Countdown() > 0 or match.over then return tbl:Say("", false) end
  tbl:Say(todo())
end

-- A sound for what happened since the last look, when my turn begins, and when I have to call.
local function listen()
  local st = match.st
  local n = math.min(#st.events, max(0, st.said - said))
  local kinds = {}
  for i = #st.events - n + 1, #st.events do
    local what = SOUND[st.events[i].what]
    if what then kinds[what] = true end
  end
  said = st.said
  if kinds.mrgl then ns.App.Sound("mrgl") elseif kinds.bonk then ns.App.Sound("bonk") elseif kinds.card then ns.App.Sound("card") end
  if (tbl.myTurn and not wasMine) or (tbl.jump and not couldJump) then ns.App.Sound("pick") end
  wasMine, couldJump = tbl.myTurn, tbl.jump
  local must = st.owes > 0 and st.owes == match.me and not match.away
  if must and not called then ns.App.Sound("reveal") end
  called = must
end

function Window.Refresh()
  if not Window.TableShown() then return end
  night:Refresh(true, "play")
  tbl:Layout()
  listen()
  refreshLine()
  refreshCard()
end

local slow = 0
function Window.Tick(dt)
  if not match then return end
  if tables:Match() ~= match then return Window.Hide() end
  slow = slow + dt
  if slow < 0.1 then return end
  slow = 0
  over:Tick(now())
  local count = match.over and -1 or ceil(tables:Countdown())
  if count ~= lastCount then
    if count == 0 and lastCount and lastCount > 0 then ns.App.Sound("reveal") end
    lastCount = count
    Window.Refresh()
  end
  local left = max(0, ceil(tables:Left()))
  if left ~= lastLeft then
    lastLeft = left
    refreshLine()
    night:Refresh(true, "play")
    if match.st.over and not match.over then refreshCard() end
  end
  tbl:Clock(floor(now() * 2.5) % 2 == 0)
end

-- From outside ------------------------------------------------------------------------------------------------

function Window.TableShown() return frame ~= nil and frame:IsShown() and match ~= nil end

function Window.ShowTable(t)
  local m = t:Match()
  local fresh = match ~= m
  tables, match = t, m
  if fresh then
    showRules, told, noteSeen, lastCount, lastLeft, wasMine, couldJump, called = nil, nil, t.note, nil, nil, nil, nil, nil
    said = m.st.said
  end
  if not frame then build() end
  if fresh then
    over:Quiet()
    tbl:SetGame(t, m)
  end
  raise()
  Window.Refresh()
end

-- Something the round shows has changed. Its result opens the window again.
function Window.RefreshTable(t)
  local m = t:Match()
  if not frame or match ~= m then return end
  if m.over and not told then
    told = true
    over:Quiet()
    if m.me and t:Table() and ns.App.session:IsFree() and not ns.Game.InCombat() and not ns.NightWindow.IsShown() then raise() end
  end
  local n = t.note
  if n and n ~= noteSeen and not m.over then
    noteSeen = n
    over:Say(n.text, n.bad)
  end
  Window.Refresh()
end

function Window.Hide()
  if not frame then return end
  frame:Hide()
  ns.Tab.Refresh()
end

-- The table itself (UI/MurlocTable.lua) and the bar above it, for the tests and the renderer.
function Window.Table() return tbl, night end
