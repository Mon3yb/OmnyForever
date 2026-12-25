-- Arcade: the Crazy Murlocs window: title bar (Rules, X), the table (UI/MurlocTable.lua) with a card over it
-- for the countdown, questions, the end of a hand and the result (UI/Overlay.lua), and a line with "Draw a card".
-- Shows the round of App.tables; every move goes through its Act. It takes any size (UI/Resize.lua;
-- OmnyArcadeDB.murlocWindow and .sizes).
--
-- For Main.lua: ShowTable(tables), RefreshTable(tables), TableShown, Hide, AskClose.
local _, ns = ...

local Style, Cards, Murlocs, Places, MurlocTable = ns.Style, ns.MurlocCards, ns.Murlocs, ns.Places, ns.MurlocTable
local C = Style.COLOR
local floor, ceil, max = math.floor, math.ceil, math.max

local Window = {}
ns.MurlocWindow = Window

local TITLE_H, FOOT_H = 30, 40
local MIN_W, MIN_H = 620, 480
local CONFIRM_FOR = 6
local DARK = { 0.063, 0.125, 0.173 }
local SOUND = { play = "card", draw = "card", hit = "bonk", forgot = "bonk", call = "mrgl", jump = "card", swap = "card", round = "card" } -- by what happened

local frame, winW, winH, titleText, tbl, over, move, secs
local tables, match -- the round on show
local showRules, confirmUntil, told, noteSeen, lastCount, lastLeft, said, wasMine, couldJump, called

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
  if choice == "player" then
    local only, n = nil, 0
    for by = 1, st.n - 1 do if Cards.Other(st, match.me, by) then only, n = by, n + 1 end end
    if n == 1 then return play(id, only) end
  end
  tbl:Pick(tbl.picking ~= id and id or nil)
  Window.Refresh()
end

local function draw() if not over:IsShown() then act("draw") end end

-- The button at the left does what is left to do besides playing a card.
local function clickMove() act(match.away and "back" or match.st.drawn > 0 and "pass" or "draw") end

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
  local close = Style.Button(bar, "X", 22, 22, function() Window.AskClose() end)
  close:SetPoint("RIGHT", -4, 0)
  local rules = Style.Button(bar, "Rules", 46, 22, function()
    showRules = not showRules
    Window.Refresh()
  end)
  rules:SetPoint("RIGHT", close, "LEFT", -4, 0)
  tbl = MurlocTable.New(frame, { card = clickCard, stock = draw, pick = function(n) play(tbl.picking, n) end, call = function() act("call") end })
  tbl.frame:SetPoint("TOPLEFT", 1, -TITLE_H)
  over = ns.Overlay.New(tbl.frame, function() Window.Hide() end)
  move = Style.Button(frame, "Draw a card", 104, 26, clickMove)
  move:SetPoint("BOTTOMLEFT", 12, 7)
  secs = Style.Text(frame, "GameFontHighlight", C.text)
  secs:SetPoint("LEFT", move, "RIGHT", 12, 0)
  frame:SetScript("OnUpdate", function(_, dt) Window.Tick(dt) end)
  frame:SetScript("OnHide", function() showRules, confirmUntil = nil, nil end)
  ns.Resize.Free(frame, { key = "murlocWindow", handle = bar, onResize = function(w, h)
    winW, winH = w, h
    tbl:Resize(winW - 2, winH - TITLE_H - FOOT_H)
  end })
end

-- Refresh ---------------------------------------------------------------------------------------------------

-- Between two hands of a match to points.
local function handCard()
  local st, lines = match.st, {}
  for i, x in ipairs(tables:Standings()) do
    local n = #st.hands[x.seat]
    lines[i] = x.place .. ".  " .. Style.Colored(Places.Name(tables, x.seat), Places.ColorOf(match, x.seat)) .. ": " .. x.points .. " of " .. match.set.points
      .. (st.quit[x.seat] and ", left the round" or x.seat == st.winner and Style.Colored("  +" .. st.won, C.hp) or ", still held " .. n .. (n == 1 and " card" or " cards"))
  end
  local mine = st.winner == match.me
  return { title = mine and "YOU WIN THE HAND" or Places.Name(tables, st.winner):upper() .. " WINS THE HAND", color = mine and C.hp or C.amber,
    text = table.concat(lines, "\n"), width = 440, main = "Next hand in " .. max(0, ceil(tables:Left())) .. " s" }
end

local function refreshCard()
  if showRules and not confirmUntil and (match.over or tables:Countdown() == 0) then
    return over:Rules(Murlocs.name, Murlocs.Rules(match.set), function()
      showRules = nil
      Window.Refresh()
    end)
  elseif match.over then
    return over:Card(Places.Result(tables, Window.Hide))
  elseif match.quit then
    return over:Card({ title = "YOU GAVE UP", color = C.dim, text = "The others play on. You can close the window: the result will open it again.",
      main = "Close", onMain = Window.Hide })
  elseif confirmUntil then
    return over:Card({ title = "GIVE UP?", color = C.low, text = "You are out of this round. You are in again for the next one.",
      main = "Yes, give up", onMain = function()
        confirmUntil = nil
        tables:Quit()
        Window.Refresh()
      end, other = "Keep playing", onOther = function()
        confirmUntil = nil
        Window.Refresh()
      end })
  elseif tables:Countdown() > 0 then
    return over:Big(tostring(ceil(tables:Countdown())), match.me and "Your cards are below." or "You are watching.")
  elseif match.st.over then
    return over:Card(handCard())
  end
  over:Hide()
end

-- What is to be done now, over my hand.
local function todo()
  local st, me = match.st, match.me
  local function wait(text) return Style.Colored(text, C.dim) end
  local due = Cards.Due(st)
  if not due then return "" end
  if match.away then return Style.Colored("You are away. A dummy plays for you.", C.amber) end
  if st.owes > 0 and st.owes == me then return Style.Colored("One card left: click the murloc, or take two cards.", MurlocTable.GOLD) end
  if st.owes > 0 then return wait(Places.Name(tables, st.owes) .. " has one card left. Will there be a Mrgl?") end
  if tbl.picking then return Cards.Choice(st, me, tbl.picking) == "player" and "Whose hand do you take?" or "Pick a colour." end
  if tbl.jump then return Style.Colored("You hold the same card: click it to jump in!", MurlocTable.GOLD) end
  if due ~= me then
    return wait(Places.Name(tables, due) .. " is thinking" .. (not me and "... You are watching." or Cards.Next(st) == me and ". You are next." or "..."))
  end
  local can = #Cards.Playable(st) > 0
  if st.pending > 0 then
    local n = Style.Colored(st.pending .. " cards", MurlocTable.RED)
    return can and "Answer with a draw card, or take " .. n .. "." or "Take " .. n .. "."
  end
  if st.drawn > 0 then return "Your new card fits: play it or keep it." end
  local top = Cards.ALL[st.pile[#st.pile]]
  local sign = top.s > 0 and " or a " .. (top.r or Cards.WORDS[top.k]) or ""
  return "Your turn: " .. Cards.COLORS[st.color] .. sign .. (can and "." or match.set.draw == 1 and ". Nothing fits: draw until a card does." or ". Nothing fits: draw a card.")
    .. (match.calling and Style.Colored(" Mrgl! is called.", MurlocTable.GOLD) or "")
end

-- The murloc in the middle: before the last but one card, when one can be played, and while the call is due.
local function refreshCall()
  local st = match.st
  local can = not match.over and not match.away and tables:Playing() and tables:Countdown() == 0 and Murlocs.CanCall(match)
  local state = can and (st.owes == match.me and "must" or not tbl.picking and #Cards.Playable(st) > 0 and "can") or nil
  if state == "must" and called ~= "must" then ns.App.Sound("reveal") end
  called = state
  tbl:Call(state, floor(now() * 4) % 2 == 0)
end

local function refreshFoot()
  local st = match.st
  local on = (match.away and not match.over and not match.quit) or tbl.myTurn
  move:SetShown(match.me ~= nil and not match.over)
  move:SetEnabled(on)
  move:SetAlpha(on and 1 or 0.45)
  move.label:SetText(match.away and "I am back" or tbl.myTurn and (st.drawn > 0 and "Keep it" or st.pending > 0 and "Take " .. st.pending) or "Draw a card")
  refreshCall()
end

-- A sound for what happened since the last look, and when my turn begins.
local function listen()
  local st = match.st
  local n = math.min(#st.events, max(0, st.said - said))
  local kinds = {}
  for i = #st.events - n + 1, #st.events do
    local what = SOUND[st.events[i].what]
    if what then kinds[what] = true end
  end
  said = st.said
  local mine = tbl.myTurn
  if kinds.mrgl then ns.App.Sound("mrgl") elseif kinds.bonk then ns.App.Sound("bonk") elseif kinds.card then ns.App.Sound("card") end
  if (mine and not wasMine) or (tbl.jump and not couldJump) then ns.App.Sound("pick") end
  wasMine, couldJump = mine, tbl.jump
end

function Window.Refresh()
  if not Window.TableShown() then return end
  titleText:SetText(Murlocs.name .. ", " .. #match.names .. " players" .. (match.set.points > 0 and ", to " .. match.set.points .. " points" or ""))
  tbl:Layout()
  listen()
  tbl:Say(tables:Countdown() == 0 and not match.over and todo() or "")
  refreshFoot()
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
  if confirmUntil and now() >= confirmUntil then
    confirmUntil = nil
    refreshCard()
  end
  local count = match.over and -1 or ceil(tables:Countdown())
  if count ~= lastCount then
    if count == 0 and lastCount and lastCount > 0 then ns.App.Sound("reveal") end
    lastCount = count
    Window.Refresh()
  end
  local left = max(0, ceil(tables:Left()))
  if left ~= lastLeft then
    lastLeft = left
    if match.st.over and not match.over then refreshCard() end
  end
  secs:SetText(tbl.myTurn and left .. " s" or "")
  tbl:Clock()
  refreshCall()
end

-- From outside ------------------------------------------------------------------------------------------------

function Window.TableShown() return frame ~= nil and frame:IsShown() and match ~= nil end

function Window.ShowTable(t)
  local m = t:Match()
  local fresh = match ~= m
  tables, match = t, m
  if not frame then build() end
  if fresh then
    over:Quiet()
    showRules, confirmUntil, told, noteSeen, lastCount, lastLeft, wasMine, couldJump, called = nil, nil, nil, t.note
    said = m.st.said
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
    if t:Table() and ns.App.session:IsFree() and not ns.Game.InCombat() then raise() end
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

-- The X: a round under way asks first.
function Window.AskClose()
  if not match or not match.me or not tables:Playing() then return Window.Hide() end
  confirmUntil = now() + CONFIRM_FOR
  Window.Refresh()
end

-- The table itself (UI/MurlocTable.lua), for the tests and the renderer.
function Window.Table() return tbl end
