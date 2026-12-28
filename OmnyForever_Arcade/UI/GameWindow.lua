-- Arcade: the window of the board games (660x596, movable, scaled by its grip:
-- UI/Resize.lua; position per account in OmnyArcadeDB.gameWindow). Top to bottom: title bar (Rules,
-- Surrender, X), the score, the board (640x470) with a card over it for the
-- rules, the Surrender question and the result, the tools with Replay and
-- Lock in, two lines of text (what to do now, or what just happened) and the
-- Pick timer. What is on the board is the game's own: see Boards.
--
-- It shows the player's Session, or a match of others in a game night (App.watch, Core/Watch.lua): then
-- nothing on it can be done.
--
-- A board (ns.Boards[game key]) gets the view v: { seat (mine, or the first player's), me (mine, nil
-- when I only watch: whoever a text is about has a name then), state (the one
-- shown), plan (its own, fresh each turn), canPlan, last, play (a
-- Sim.Playback while a turn is shown), frame, names, canvas } and has
--   Reset(v)            a fresh v.plan
--   Key(v), Back(v, g)  the still part of the picture, redrawn when Key changes
--   Look(v, x, y)       optional: a click while I may not plan (a turn is shown, I am locked in, I only watch)
--   LAYOUT              optional: the board fills the window from the title down to the two lines and draws the score
--                       and the timer (v.left of v.time seconds, nil: none) itself: { h (its height), lock (where that button goes
--                       on it: { x, y, w, h }) }. Its Tools get their place the same way, as at, may have more lines
--                       (sub), and are asked for at any time
--   ReplayAt(v)         with LAYOUT: where the Replay button goes now
--   LockNote(v)         with LAYOUT: a small line on the Lock in button
--   Covers(v)           with LAYOUT: true while something lies over the Lock in and Replay buttons
--   Draw(v, g)          the rest, every frame
--   Down/Move/Up(v, x, y)   the mouse (Down and Move only while I may plan)
--   Tools(v)            the buttons: { text, icon, tip, on, off (disabled), width, click }
--   Choice(v)           the plan as a Pick, nil when there is none yet
--   Draft(v)            the plan as the Session keeps it for when the time runs out, if that is not
--                       Choice(v) (optional; Gadget Gauntlet: nil for an empty plan, which Lock in may still send)
--   Hint(v), Tip(v)     what to do now, and one more line
--   Score(v)            my text, the middle one, theirs
--   Event(v, e)         something happened in the turn being shown
--   Over(v)             that turn has come to rest (optional)
--   DIRECT              true: letting go of the mouse is the Pick at once, no Lock in and no Replay (optional)
--   Playback(v, last)   a turn of a game without frames: what Sim.Playback gives (:Advance(dt), .last, .index,
--                       .started, .over, .done), made by the board itself (optional)
--   TURN                what a turn is called, "Turn" when it does not say (optional)
--   TOOLS_ALWAYS        true: Tools(v) is also asked while I cannot plan (optional; Gadget Gauntlet: the speed
--                       of the Waves against the Training Dummy)
-- and may use, besides what stands in v: v.Colors, v.Whose, v.Name, v.Say, v.Sound, v.Changed, v.practice (the
-- other one is the Training Dummy) and v.RevealIn(seconds).
--   Wait(v)             DIRECT games: the text while the other player is to act
local _, ns = ...

local Style, Sim = ns.Style, ns.Sim
local C = Style.COLOR

local GameWindow = {}
ns.GameWindow = GameWindow
ns.Boards = ns.Boards or {}

local W, H, TITLE_H = 660, 596, 24
local PAD, BOARD_W, BOARD_H = 10, 640, 470
local BOARD_Y = -(TITLE_H + 24)
local TOOLS_Y = BOARD_Y - BOARD_H - 6
local CONFIRM_FOR = 6 -- seconds the Surrender question stays
local SLOW_START = 4 -- seconds without an answer to the start before the window says so
local ME, THEM = { 0.49, 0.86, 0.54 }, { 0.94, 0.54, 0.50 } -- my side green, theirs red
GameWindow.ME, GameWindow.THEM = ME, THEM
GameWindow.FILL = { me = { 0.17, 0.42, 0.22 }, them = { 0.49, 0.18, 0.17 } }

local frame, night, titleText, turnText, surrenderBtn, scores, canvas, board
local faces -- of both, beside the score
local toolButtons, replayBtn, lockBtn, hintText, tipText, timerBar
local card -- over the board: rules, question, result
local v = { names = {} }
local confirmUntil, showRules, hoverTip
local stopShowing
local RULES_TIME = 45 -- seconds the rules may hold the timer of a turn against a player
ns.Resize.Window("gameWindow", { label = "Games", width = W, height = H, y = 20 })

local function S() return ns.App.watch or ns.App.session end
local function paint(fs, color) fs:SetTextColor(color[1], color[2], color[3]) end

-- For the boards ------------------------------------------------------------------------

-- The fill and edge colour of seat's side.
function v.Colors(seat)
  if seat == v.seat then return GameWindow.FILL.me, ME end
  return GameWindow.FILL.them, THEM
end

-- "Your gnome", "Bob's gnome".
function v.Whose(seat, what)
  return (seat == v.me and "Your " or v.names[seat] .. "'s ") .. what
end
function v.Name(seat) return seat == v.me and "You" or v.names[seat] end

-- A line about what happened in the turn shown.
function v.Say(text)
  table.insert(v.lines, 1, text)
  v.lines[3] = nil
end

function v.Sound(what) ns.App.Sound(what) end

-- Ends the Battle being shown early: a replay at once; against the Training Dummy the first time it goes to the
-- end, the second time to the next turn. nil when the other player still watches it.
function v.Skip()
  local p = v.play
  if not p then return nil end
  if v.replay then return "Close replay", function() stopShowing() GameWindow.Refresh() end end
  if S().opponent ~= ns.Practice.BOT or S().watching then return nil end
  return p.over and "Next " .. (board.TURN or "turn") or "Skip", function()
    if p.over then
      canvas:StopEffects()
      return ns.App.Hurry(0)
    end
    p.started, p.over, p.index, p.nextEvent, p.left = true, true, #p.last.frames, #p.last.events + 1, 0
    canvas:StopEffects()
    ns.App.Hurry(p.rest)
    GameWindow.Refresh()
  end
end

-- The plan changed: the Session keeps it for when the time runs out.
function v.Changed()
  S():SetDraft((board.Draft or board.Choice)(v))
  GameWindow.Refresh()
end

-- Against the Training Dummy: the turn being shown is over in so many seconds, whatever its RevealTime said
-- (a board that lets the speed be changed while it shows a turn). Not for a Replay, which nothing waits for.
function v.RevealIn(seconds)
  if v.play and not v.replay then ns.App.RevealIn(seconds) end
end

-- Showing a turn --------------------------------------------------------------------------

stopShowing = function()
  if not v.play then return end
  v.play, v.frame = nil, nil
  v.state = v.next or v.state
  v.next, v.scratch = nil, nil
end

-- Shows the last turn from its start (replay: again, while the next one waits).
local function showTurn(replay)
  local last = v.last
  if not last then return end
  stopShowing()
  canvas:StopEffects()
  v.lines, v.scratch, v.replay = {}, {}, replay
  v.next = v.state
  v.state = last.before
  v.play = board.Playback and board.Playback(v, last) or Sim.Playback(last, function(e) board.Event(v, e) end)
  v.frame = last.frames and last.frames[1]
end

-- The card over the board ----------------------------------------------------------------

local function buildCard()
  card = CreateFrame("Frame", nil, frame)
  card:SetFrameLevel((canvas:GetFrameLevel() or 1) + 10)
  card:SetPoint("CENTER", canvas, "CENTER", 0, 0)
  card:EnableMouse(true)
  Style.Fill(card, { C.bg[1], C.bg[2], C.bg[3], 0.95 })
  Style.Border(card, C.accent, "OVERLAY")
  card.title = Style.Text(card, "GameFontNormalHuge", C.text)
  card.title:SetPoint("TOP", 0, -16)
  card.body = Style.Text(card, "GameFontHighlight", C.text)
  card.body:SetPoint("TOP", 0, -48)
  card.body:SetSpacing(4)
  card.main = Style.PrimaryButton(card, "", 130, 24, function(self) if self.go then self.go() end end)
  card.other = Style.Button(card, "", 110, 24, function(self) self.go() end)
  card.faces, card.gain = ns.Gain.Faces(card), ns.Gain.New(card)
  card:Hide()
end

-- names: of both, for their faces beside the title; gain: what the result has brought (App.GainOf). Both optional.
local function showCard(title, color, text, width, main, onMain, other, onOther, names, gain)
  card.title:SetText(title)
  paint(card.title, color)
  if names then card.faces:Pair(names[1], names[2]) else card.faces:Hide() end
  card.body:SetWidth(width - (names and 144 or 48))
  card.body:SetJustifyH(width > 400 and "LEFT" or "CENTER")
  card.body:SetText(text)
  card.main.label:SetText(main)
  card.main.go = onMain
  card.main:ClearAllPoints()
  card.main:SetPoint("BOTTOM", other and -66 or 0, 14)
  card.other:SetShown(other ~= nil)
  if other then
    card.other.label:SetText(other)
    card.other.go = onOther
    card.other:ClearAllPoints()
    card.other:SetPoint("BOTTOM", 72, 14)
  end
  local height = 48 + math.max(20, math.floor(card.body:GetStringHeight() or 20))
  local more = card.gain:Set(gain, 290)
  if more > 0 then
    card.gain.frame:SetPoint("TOP", 0, -height - 12)
    height = height + 12 + more
  end
  card:SetSize(width, height + 60)
  card:Show()
end

-- The names of the first and the second player shown, with the face of each.
local function namesOf(s)
  if not s.watching then return { ns.App.me, s.opponent } end
  local w = ns.App.watch
  local p = ns.Duels.List(w.match)[w.pair]
  return { w.match.names[p[1]], w.match.names[p[2]] }
end

-- How a match of the game night ended, for its players and those who watched: the evening goes on.
local function nightCard(s, title, color, lines, width)
  local label, go, text = ns.Places.Next(ns.App.tables, GameWindow.Leave)
  lines[#lines + 1] = text
  showCard(title, color, table.concat(lines, "\n"), width, label, go, "All games", function()
    GameWindow.Leave()
    ns.App.OpenNight()
  end, namesOf(s), not s.watching and ns.App.GainOf(s.id) or nil)
end

local function turnsWords(n) return n .. " " .. (board.TURN or "turn"):lower() .. (n == 1 and "" or "s") end

local function refreshCard(s)
  local game = s:Game()
  if confirmUntil then
    return showCard("SURRENDER?", C.low, "You lose this match.", 340, "Yes, surrender", function()
      confirmUntil = nil
      s:Surrender("surrender")
      GameWindow.Refresh()
    end, "Keep playing", function()
      confirmUntil = nil
      GameWindow.Refresh()
    end)
  elseif showRules then
    local lines = {}
    for i, rule in ipairs(game.RULES) do lines[i] = "|cff8a94a1" .. i .. ".|r  " .. rule end
    return showCard(game.name, C.accent, table.concat(lines, "\n"), 500, "Got it", function()
      showRules = false
      if type(OmnyArcadeDB) == "table" then
        if type(OmnyArcadeDB.knows) ~= "table" then OmnyArcadeDB.knows = {} end
        OmnyArcadeDB.knows[game.key] = true
      end
      GameWindow.Refresh()
    end)
  elseif s.phase == "over" and not v.play and s.watching then
    local winner = s:Winner()
    return nightCard(s, winner == "draw" and "DRAW" or winner and (s.names[winner] .. " wins"):upper() or "CALLED OFF", winner and C.text or C.dim,
      { s.duel and turnsWords(s.duel.round - 1) or nil }, 380)
  elseif s.phase == "over" and not v.play then
    local them = Style.Short(s.opponent)
    local r = ns.Duel.RESULT[s.result] or ns.Duel.RESULT.calledoff
    local lines = {}
    if s.duel then lines[1] = turnsWords(s.duel.round - 1) end
    if s.result == "calledoff" then
      lines[#lines + 1] = "Called off: " .. (ns.Duel.CALLED_OFF[s.endReason] or tostring(s.endReason))
    elseif s.endReason and ns.Duel.REASON[s.endReason] then
      lines[#lines + 1] = (s.result == "win" and them or "You") .. " " .. ns.Duel.REASON[s.endReason]
    end
    if ns.App.InNightMatch() then return nightCard(s, r[1], C[r[2]], lines, 340) end
    lines[#lines + 1] = ns.App.DummyNote()
    local theirs, gain = s.incoming and s.incoming.rematch, ns.App.GainOf(s.id)
    local more = gain and (gain.up or gain.feats[1])
    return showCard(r[1], C[r[2]], table.concat(lines, "\n"), 340,
      s.opponent == ns.Practice.BOT and "Play again" or theirs and "Accept rematch" or "Rematch",
      function() ns.App.Rematch() end, more and "Open Profile" or "Close", function()
        GameWindow.Leave()
        if more then ns.App.OpenProfile() end
      end, namesOf(s), gain)
  elseif s.phase == "challenging" then
    return showCard("WAITING", C.dim, "for " .. Style.Short(s.opponent) .. " to accept.", 340, "Cancel",
      function() s:CancelChallenge() end)
  end
  card:Hide()
end

-- Building --------------------------------------------------------------------------------

local function newToolButton(i)
  local b = Style.Button(frame, "", 100, 28, function(self) if self.click then self.click() end end)
  b:SetFrameLevel((canvas:GetFrameLevel() or 1) + 6) -- over a board that fills the window, below the card
  b.sub = Style.Text(b, "GameFontHighlightSmall", C.dim)
  b.sub:SetPoint("TOP", b.label, "BOTTOM", 0, -4)
  b.sub:SetSpacing(3)
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetSize(20, 20)
  b.icon:SetPoint("LEFT", 4, 0)
  b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  b.wash = Style.Rect(b, { C.accent[1], C.accent[2], C.accent[3], 0.35 }, "BORDER")
  b.wash:SetAllPoints()
  b:SetScript("OnEnter", function(self) hoverTip = self.tip; GameWindow.Texts() end)
  b:SetScript("OnLeave", function() hoverTip = nil; GameWindow.Texts() end)
  toolButtons[i] = b
  return b
end

local function lockIn()
  local choice = v.canPlan and board.Choice(v)
  if choice and S():Pick(choice) then ns.App.Sound("pick") end
end

local function build()
  frame = CreateFrame("Frame", "OmnyArcadeGameWindow", UIParent)
  frame:SetFrameStrata("HIGH")
  frame:SetToplevel(true)
  frame:EnableMouse(true)
  Style.Fill(frame, C.bg)
  Style.Border(frame, C.line)
  frame:Hide()
  local bar
  bar, titleText = Style.TitleBar(frame, "", TITLE_H)
  turnText = Style.Text(bar, "GameFontHighlightSmall", C.dim)
  turnText:SetPoint("CENTER")
  local close = Style.Button(bar, "X", 18, 18, function() GameWindow.AskClose() end)
  close:SetPoint("RIGHT", -4, 0)
  surrenderBtn = Style.Button(bar, "Surrender", 72, 18, function() GameWindow.AskSurrender() end)
  night = ns.NightBar.New(frame, bar, titleText, close, surrenderBtn)
  local rules = Style.Button(bar, "Rules", 48, 18, function()
    showRules = not showRules
    GameWindow.Refresh()
  end)
  rules:SetPoint("RIGHT", surrenderBtn, "LEFT", -6, 0)

  scores, faces = {}, {}
  for i, point in ipairs({ "TOPLEFT", "TOP", "TOPRIGHT" }) do
    local fs = Style.Text(frame, "GameFontHighlight", i == 1 and ME or i == 3 and THEM or C.dim)
    fs:SetPoint(point, i == 1 and PAD + 26 or i == 3 and -PAD - 26 or 0, -TITLE_H - 6)
    scores[i] = fs
    if i ~= 2 then
      local face = ns.Avatar.New(frame, 20)
      face:SetPoint(point, i == 1 and PAD or -PAD, -TITLE_H - 2)
      faces[#faces + 1] = face
    end
  end

  canvas = ns.Canvas.New(frame, BOARD_W, BOARD_H)
  canvas:SetPoint("TOPLEFT", PAD, BOARD_Y)
  canvas:EnableMouse(true)
  canvas:SetScript("OnMouseDown", function(_, button)
    if button == "RightButton" and board.Right and v.canPlan and not v.dragging and not card:IsShown() then -- a board that has a use for it
      board.Right(v, canvas:Mouse())
      return v.Changed()
    end
    if button ~= "LeftButton" or card:IsShown() then return end
    if not v.canPlan then
      if board.Look and v.state then board.Look(v, canvas:Mouse()) end
      return
    end
    v.dragging = true
    board.Down(v, canvas:Mouse())
  end)
  canvas:SetScript("OnMouseUp", function()
    if not v.dragging then return end
    v.dragging = false
    if board.Up then board.Up(v, canvas:Mouse()) end
    if not v.canPlan then return end
    if board.DIRECT then lockIn() else v.Changed() end
  end)
  v.canvas = canvas
  buildCard()

  toolButtons = {}
  lockBtn = Style.PrimaryButton(frame, "Lock in", 96, 28, function() lockIn() end)
  lockBtn.sub = Style.Text(lockBtn, "GameFontHighlightSmall", { 0.063, 0.125, 0.173 })
  lockBtn.sub:SetShadowOffset(0, 0)
  lockBtn.sub:SetPoint("TOP", lockBtn.label, "BOTTOM", 0, -4)
  replayBtn = Style.Button(frame, "Replay", 56, 28, function()
    showTurn(true)
    GameWindow.Refresh()
  end)
  for _, b in ipairs({ lockBtn, replayBtn }) do b:SetFrameLevel((canvas:GetFrameLevel() or 1) + 6) end
  hintText = Style.Text(frame, "GameFontHighlight", C.text)
  hintText:SetPoint("TOPLEFT", PAD + 2, TOOLS_Y - 36)
  tipText = Style.Text(frame, "GameFontHighlightSmall", C.dim)
  tipText:SetPoint("TOPLEFT", PAD + 2, TOOLS_Y - 54)
  for _, fs in ipairs({ hintText, tipText }) do
    fs:SetWidth(BOARD_W - 20) -- clear of the grip
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
  end
  timerBar = Style.Bar(frame, W - 2, 3)
  timerBar:SetPoint("BOTTOMLEFT", 1, 1)

  frame:SetScript("OnUpdate", function(_, dt) GameWindow.Tick(dt) end)
  ns.Resize.Scale(frame, { key = "gameWindow", handle = bar })
end

-- Refresh -----------------------------------------------------------------------------------

-- Puts a button on a board that fills the window; at: { x, y, w, h } in the board's px.
local function putOn(b, at)
  b:ClearAllPoints()
  b:SetSize(at[3], at[4])
  b:SetPoint("TOPLEFT", PAD + at[1], -TITLE_H - at[2])
end

-- The window as the board wants it: see LAYOUT.
local function arrange()
  local l = board.LAYOUT
  canvas:Resize(BOARD_W, l and l.h or BOARD_H)
  canvas:ClearAllPoints()
  canvas:SetPoint("TOPLEFT", PAD, l and -TITLE_H or BOARD_Y)
  lockBtn.sub:SetText("")
  lockBtn.label:ClearAllPoints()
  lockBtn.label:SetPoint("CENTER")
  for i = 1, 3, 2 do
    scores[i]:SetWidth(l and 144 or 0) -- the Life begins there
    scores[i]:SetWordWrap(false)
    scores[i]:SetJustifyH(i == 1 and "LEFT" or "RIGHT")
  end
  if l then return putOn(lockBtn, l.lock) end
  lockBtn:SetSize(96, 28)
  lockBtn:ClearAllPoints()
  lockBtn:SetPoint("TOPRIGHT", -PAD, TOOLS_Y)
  replayBtn:SetSize(56, 28)
  replayBtn:ClearAllPoints()
  replayBtn:SetPoint("RIGHT", lockBtn, "LEFT", -4, 0)
end

-- The two lines under the tools and the timer.
function GameWindow.Texts()
  local s = S()
  local them = Style.Short(s.opponent)
  local hint, tip = "", ""
  if s.watching then them = s.names[1] .. " and " .. s.names[2] end
  if v.play then
    hint, tip = v.lines[1] or (v.replay and "Replay" or board.Wait and board.Wait(v) or "Both are locked in. Here goes..."), v.lines[2] or ""
  elseif s.watching then
    hint = s.phase == "round" and (board.Wait and board.Wait(v) or "Both are planning their turn...") or s.phase == "class" and "Waiting for " .. them .. "..." or ""
    tip = s.phase ~= "over" and "You are watching." or ""
  elseif s.phase == "class" then
    local waited = ns.Game.Now() - s.heard
    if waited < SLOW_START then hint = "Getting ready..."
    else
      hint = "Waiting for " .. them .. "... " .. math.floor(waited) .. " s"
      tip = "No answer to the start yet, asking again. Called off after " .. ns.Session.START_WAIT .. " s."
    end
  elseif s.phase == "round" and s.mine.lock then
    hint = board.Wait and board.Wait(v) or "Locked in. Waiting for " .. them .. "..."
  elseif v.canPlan then
    hint, tip = board.Hint(v), hoverTip or board.Tip(v) or ""
    if s.theirs.lock and not board.DIRECT then hint = hint .. "  " .. Style.Colored(them .. " has locked in.", C.amber) end
  end
  hintText:SetText(hint)
  tipText:SetText(tip)
  local left = s.phase == "round" and not s.mine.lock and s.deadline and math.max(0, s.deadline - ns.Game.Now())
  v.left, v.time = left or nil, s:Game().PICK_TIME
  timerBar:SetShown(left and not board.LAYOUT and true or false)
  local turn = v.state and ((board.TURN or "Turn") .. " " .. v.state.round) or ""
  if left then
    timerBar:SetValue(left, s:Game().PICK_TIME)
    timerBar:SetColor(left < 10 and C.low or C.accent)
    turn = turn .. "   " .. (left < 10 and Style.Colored(math.ceil(left) .. " s", C.low) or math.ceil(left) .. " s")
  end
  turnText:SetText(turn)
end

local function refreshTools()
  local list = (v.canPlan or board.LAYOUT and v.state or board.TOOLS_ALWAYS) and board.Tools(v) or {}
  local x = PAD
  for i, tool in ipairs(list) do
    local b = toolButtons[i] or newToolButton(i)
    local width = tool.width or 100
    if tool.at then putOn(b, tool.at) else
      b:SetSize(width, 28)
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", x, TOOLS_Y)
    end
    b.sub:SetText(tool.sub or "")
    b.label:SetText(tool.text or "")
    b.label:ClearAllPoints()
    b.label:SetPoint("CENTER", tool.icon and tool.text and 11 or 0, tool.sub and 17 or 0)
    b.icon:SetShown(tool.icon ~= nil)
    if tool.icon then b.icon:SetTexture("Interface\\Icons\\" .. tool.icon) end
    paint(b.label, tool.off and C.faint or C.text)
    b.wash:SetShown(tool.on and true or false)
    b.tip, b.click = tool.tip, not tool.off and tool.click or nil
    b:Show()
    x = x + width + 4
  end
  for i = #list + 1, #toolButtons do toolButtons[i]:Hide() end
end

local function refreshScores(s)
  local mine, middle, theirs = "", "", ""
  if v.state then mine, middle, theirs = board.Score(v) end
  scores[1]:SetText((s.watching and s.names[1] or Style.Short(ns.Game.Me() or "You")) .. "   " .. mine)
  for i, name in ipairs(namesOf(s)) do faces[i]:SetPlayer(name) end
  scores[2]:SetText(middle)
  scores[3]:SetText(theirs .. "   " .. Style.Short(s.opponent))
end

function GameWindow.Refresh()
  if not frame or not frame:IsShown() then return end
  local s = S()
  local game = s:Game()
  if not game.board or s.phase == "idle" or (s.phase == "challenging" and not s.rematching) then
    frame:Hide()
    return
  end
  if not s:InDuel() or s.watching then confirmUntil = nil end
  if board ~= ns.Boards[game.key] or v.id ~= s.id and s:InDuel() then
    -- Another match (or game) begins.
    stopShowing()
    canvas:StopEffects()
    canvas.back:Clear()
    canvas.main:Clear()
    board, v.id, v.key, v.state, v.last, v.lines = ns.Boards[game.key], s.id, nil, nil, nil, {}
    arrange()
    showRules = not s.watching and not (type(OmnyArcadeDB) == "table" and type(OmnyArcadeDB.knows) == "table" and OmnyArcadeDB.knows[game.key])
  end
  v.seat, v.me, v.names[1], v.names[2] = s.seat, not s.watching and s.seat or nil, Style.Short(s.opponent), Style.Short(s.opponent)
  if s.watching then v.names[1] = s.names[1] end
  v.practice = not s.watching and s.opponent == ns.Practice.BOT
  if s.last and s.last ~= v.last then
    stopShowing()
    v.last = s.last
    v.state = s.duel or s.last.after
    showTurn(false)
  end
  if v.play and not v.replay and s.phase ~= "reveal" then stopShowing() end
  if s.phase == "round" and s.duel ~= v.planned then
    v.planned = s.duel -- the state v.plan is for
    if v.play then v.next = s.duel else v.state = s.duel end
    v.dragging, v.plan = false, {}
    board.Reset(v)
  elseif not v.play then
    v.state = s.duel or v.state
  end
  v.canPlan = s.phase == "round" and s:CanPick() and not v.play

  titleText:SetText(game.name)
  night:Refresh(s.watching or ns.App.InNightMatch(), "play")
  surrenderBtn:SetShown(s:InDuel() and not s.watching and not (s.duel and s.duel.winner))
  refreshScores(s)
  refreshTools()
  if board.LAYOUT then putOn(replayBtn, board.ReplayAt(v)) end
  local covered = board.Covers and board.Covers(v) or false
  replayBtn:SetShown(not covered and not board.DIRECT and v.last ~= nil and not v.play and s.phase ~= "reveal")
  lockBtn:SetShown(not covered and not board.DIRECT and s.phase == "round" and not v.play and not s.watching)
  lockBtn:SetUsable(v.canPlan and board.Choice(v) ~= nil)
  lockBtn.label:SetText(s.mine and s.mine.lock and "Locked" or "Lock in")
  if board.LockNote then
    local note = v.canPlan and board.LockNote(v) or ""
    lockBtn.sub:SetText(note)
    lockBtn.label:SetPoint("CENTER", 0, note ~= "" and 8 or 0)
  end
  refreshCard(s)
  GameWindow.Texts()
end

local textsIn = 0
function GameWindow.Tick(dt)
  local s = S()
  if confirmUntil and ns.Game.Now() >= confirmUntil then
    confirmUntil = nil
    GameWindow.Refresh()
  end
  -- Nobody's time runs while they read the rules: against the dummy as long as they like, against a
  -- player for 45 s a turn (the other client waits Session.GRACE before it calls the match off).
  -- Who only watches holds nobody's time.
  if showRules and not s.watching and not confirmUntil and frame:IsShown() then s:Delay(dt, s.opponent ~= ns.Practice.BOT and RULES_TIME or nil) end
  if v.play then
    v.play:Advance(dt)
    v.frame = v.play.last.frames and v.play.last.frames[v.play.index]
    if v.play.over and not v.scratch.over then
      v.scratch.over = true
      if board.Over then board.Over(v) end
      if board.LAYOUT then refreshTools() end
    end
    if v.play.done then
      -- The turn just revealed stays on show until the Session moves on.
      if v.replay or s.phase ~= "reveal" then
        stopShowing()
        GameWindow.Refresh()
      end
    end
  end
  if not frame:IsShown() then return end
  if v.dragging and v.canPlan then board.Move(v, canvas:Mouse()) end
  if v.state then
    local key = board.Key(v)
    if key ~= v.key then
      v.key = key
      canvas.back:Begin()
      board.Back(v, canvas.back)
      canvas.back:Finish()
    end
    canvas.main:Begin()
    board.Draw(v, canvas.main)
    canvas.main:Finish()
  end
  canvas:UpdateEffects(dt)
  textsIn = textsIn - dt
  if textsIn <= 0 then
    textsIn = 0.2
    GameWindow.Texts()
    if v.play and v.state then refreshScores(s) end
  end
end

-- Leaving --------------------------------------------------------------------------------------

function GameWindow.AskSurrender()
  if not S():InDuel() or ns.App.watch then return end
  if S().phase == "class" then
    S():Surrender("surrender")
    return GameWindow.Refresh()
  end
  confirmUntil = ns.Game.Now() + CONFIRM_FOR
  GameWindow.Refresh()
end

-- The X: asks first while a match runs, else closes.
function GameWindow.AskClose()
  if ns.App.InNightMatch() and S():InDuel() and not ns.App.watch then -- the match goes on, and so does the evening
    frame:Hide()
    return ns.App.AfterClose()
  end
  if S():InDuel() and not ns.App.watch then return GameWindow.AskSurrender() end
  GameWindow.Leave()
end

function GameWindow.Leave()
  if ns.App.watch then
    ns.App.StopWatching()
    frame:Hide()
    return ns.App.AfterClose()
  end
  if S().phase == "challenging" then S():CancelChallenge() end
  S():Close()
  frame:Hide()
  ns.App.AfterClose()
end

function GameWindow.Show()
  if not frame then build() end
  frame:Show()
  frame:Raise() -- over the Hub it was opened from
  GameWindow.Refresh()
end

function GameWindow.Hide() if frame then frame:Hide() end end
function GameWindow.IsShown() return frame ~= nil and frame:IsShown() end
