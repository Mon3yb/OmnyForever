-- Arcade: the Racing Demon window: title bar (UI/NightBar.lua, Rules, X), everybody's place and points
-- (UI/Places.lua), the table (UI/DemonTable.lua) with a card over it for the countdown, questions
-- and the result (UI/Overlay.lua), and a line with the button to give up. Shows the round of
-- App.tables; every move goes through its Act. It takes any size (UI/Resize.lua;
-- OmnyArcadeDB.demonWindow and .sizes).
--
-- For Main.lua: ShowTable(tables), RefreshTable(tables), TableShown, Hide, OptionsChanged.
local _, ns = ...

local Style, Middle, Places, DemonTable, Demon = ns.Style, ns.Middle, ns.Places, ns.DemonTable, ns.Demon
local C = Style.COLOR
local floor, max = math.floor, math.max

local Window = {}
ns.DemonWindow = Window

local TITLE_H, FOOT_H = 30, 42
local MIN_W, MIN_H = 520, 440
local DRAG_FROM = 6 -- the cursor's way before a click becomes a drag
local CONFIRM_FOR = 6

local frame, night, winW, winH, titleText, statusText, places, tbl, over, note, give
local tables, match -- the round on show
local grab -- a press on a card: { place, n, x, y, moved, card }
local showRules, confirmUntil, told, noteSeen, lastCount, hoverX, hoverY

ns.Resize.Window("demonWindow", { label = "Racing Demon", y = 20,
  size = function(_, screenH) return 880, math.min(690, floor(screenH * 0.85)) end,
  min = function() return MIN_W, MIN_H end })

local function now() return ns.Game.Now() end
local function hand() return match.hands[match.me] end

-- Whether my cards may be moved now.
local function playable()
  return match ~= nil and tables:Match() == match and tables:Playing() and tables:Countdown() == 0 and match.mid.over == "-"
end

local function act(...)
  local done = playable() and tables:Act(...)
  ns.App.Sound(done and "card" or "no")
  return done
end

-- The mouse ------------------------------------------------------------------------------------------

-- The cards in the hand are still where they were taken from: the demon may have moved on meanwhile.
local function stillThere()
  local pile = Demon.Pile(hand(), grab.place)
  return pile[#pile - grab.n + 1] == grab.card and not (grab.n == 1 and Middle.Locked(hand(), grab.place))
end

local function putDown()
  grab = nil
  tbl:Lower()
end

local function press(which)
  if over:IsShown() or not playable() then return end
  if which == "RightButton" then
    if not grab then act("draw") end
    return
  end
  putDown()
  local x, y = tbl:Mouse()
  local place, n = tbl:At(x, y)
  if place == "s" then act("draw")
  elseif place and n > 0 then
    local pile = Demon.Pile(hand(), place)
    grab = { place = place, n = n, x = x, y = y, card = pile[#pile - n + 1] }
  end
end

local function release()
  local d = grab
  if not d then return end
  if not playable() or not stillThere() then return putDown() end
  if not d.moved then
    grab = nil
    act("auto", d.place, d.n)
    return
  end
  local below = tbl:Below()
  putDown()
  for _, to in ipairs(below) do
    if to == d.place then return end -- put back
    local done
    if to == "m" then done = d.n == 1 and tables:Act("middle", d.place) else done = tables:Act("move", d.place, d.n, tonumber(to:sub(2))) end
    if done then return ns.App.Sound("card") end
  end
  if below[1] then ns.App.Sound("no") end
end

local function dragging()
  if ns.Game.MouseHeld() == false then return release() end -- let go where nobody heard it
  if not playable() or not stillThere() then return putDown() end
  local x, y = tbl:Mouse()
  if not grab.moved then
    if math.abs(x - grab.x) + math.abs(y - grab.y) <= DRAG_FROM then return end
    grab.moved = true
    tbl:Lift(grab.place, grab.n, grab.x, grab.y)
  end
  tbl:Carry(x, y)
end

local function hover()
  local x, y = tbl:Mouse()
  if x == hoverX and y == hoverY then return end
  hoverX, hoverY = x, y
  if over:IsShown() or not playable() or not tbl.frame:IsMouseOver() then return tbl:Unmark("hover") end
  local place, n = tbl:At(x, y)
  if place and (n > 0 or place == "s") then tbl:Mark("hover", place, n) else tbl:Unmark("hover") end
end

-- Building ----------------------------------------------------------------------------------------------

local function layout(done)
  places:Resize(winW - 2, tables)
  tbl:Resize(winW - 2, winH - TITLE_H - Places.HEIGHT - FOOT_H, done)
  note:SetWidth(max(60, winW - 130))
end

local function raise()
  frame:Show()
  frame:Raise()
  over:SetLevel(tbl:Relevel() + DemonTable.TOP)
end

local function build()
  frame = CreateFrame("Frame", "OmnyArcadeDemonWindow", UIParent)
  frame:SetFrameStrata("HIGH")
  frame:SetToplevel(true)
  frame:EnableMouse(true)
  Style.Fill(frame, C.bg)
  Style.Border(frame, C.line)
  frame:Hide()
  local bar
  bar, titleText = Style.TitleBar(frame, "Racing Demon", TITLE_H)
  local close = Style.Button(bar, "X", 22, 22, function() Window.Hide() end)
  close:SetPoint("RIGHT", -4, 0)
  local rules = Style.Button(bar, "Rules", 46, 22, function()
    showRules = not showRules
    Window.Refresh()
  end)
  night = ns.NightBar.New(frame, bar, titleText, close, rules)
  statusText = Style.Text(bar, "GameFontHighlightSmall", C.dim)
  statusText:SetPoint("RIGHT", rules, "LEFT", -12, 0)
  places = Places.New(frame)
  places.frame:SetPoint("TOPLEFT", 1, -TITLE_H)
  tbl = DemonTable.New(frame)
  tbl.frame:SetPoint("TOPLEFT", 1, -TITLE_H - Places.HEIGHT)
  tbl.frame:EnableMouse(true)
  tbl.frame:SetScript("OnMouseDown", function(_, which) press(which) end)
  tbl.frame:SetScript("OnMouseUp", function(_, which) if which == "LeftButton" then release() end end)
  over = ns.Overlay.New(tbl.frame, function() Window.Hide() end)
  give = Style.Button(frame, "Give up", 66, 26, function() Window.AskGiveUp() end)
  give:SetPoint("BOTTOMRIGHT", -20, 8) -- clear of the grip
  note = Style.Text(frame, "GameFontDisableSmall", C.dim)
  note:SetPoint("LEFT", frame, "BOTTOMLEFT", 12, 21)
  note:SetJustifyH("LEFT")
  frame:SetScript("OnUpdate", function(_, dt) Window.Tick(dt) end)
  frame:SetScript("OnHide", function()
    putDown()
    showRules, confirmUntil = nil, nil
    night.box:Hide()
  end)
  ns.Resize.Free(frame, { key = "demonWindow", handle = bar, onResize = function(w, h, done)
    winW, winH = w, h
    putDown()
    layout(done)
  end })
end

-- Refresh ---------------------------------------------------------------------------------------------------

local function refreshCard()
  if showRules and not confirmUntil and (match.over or tables:Countdown() == 0) then
    return over:Rules(Middle.name, Middle.Rules(match.set), function()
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
    return over:Big(tostring(math.ceil(tables:Countdown())), "Your cards are below, everybody's piles on top.")
  end
  over:Hide()
end

-- The line at the bottom: what a click does, or that the middle stands still.
local function refreshNote()
  local quiet = playable() and Middle.Quiet(tables, match) or 0
  local waiting = quiet > Middle.QUIET
  local color = waiting and C.amber or C.dim
  note:SetTextColor(color[1], color[2], color[3])
  if waiting then
    note:SetText("No word from " .. Places.Name(tables, match.mid.host) .. ", who keeps the middle. Play on: somebody else takes it over in a moment.")
  else
    note:SetText(playable() and "Click a card: into the middle, else onto a column. Or drag it. Right-click: the next cards." or "")
  end
end

function Window.Refresh()
  if not Window.TableShown() then return end
  if grab and (not playable() or not stillThere()) then putDown() end
  night:Refresh(true, "play")
  statusText:SetText(match.over and "" or Places.Name(tables, match.mid.host) .. (match.mid.host == match.me and " keep the middle" or " keeps the middle"))
  give:SetShown(tables:Match() == match and tables:Playing())
  places:Refresh(tables)
  tbl:Layout()
  refreshNote()
  refreshCard()
  hoverX = nil
end

local slow = 0
function Window.Tick(dt)
  if not match then return end
  if tables:Match() ~= match then return Window.Hide() end
  if grab then dragging() else hover() end
  tbl:Tick(dt)
  slow = slow + dt
  if slow < 0.1 then return end
  slow = 0
  over:Tick(now())
  if confirmUntil and now() >= confirmUntil then
    confirmUntil = nil
    refreshCard()
  end
  local count = match.over and -1 or math.ceil(tables:Countdown())
  if count ~= lastCount then
    if count == 0 and lastCount and lastCount > 0 then ns.App.Sound("reveal") end
    lastCount = count
    Window.Refresh()
  end
  places:Tick(tables)
  refreshNote()
end

-- From outside ------------------------------------------------------------------------------------------------

function Window.TableShown() return frame ~= nil and frame:IsShown() and match ~= nil end

function Window.ShowTable(t)
  local m = t:Match()
  local fresh = match ~= m
  tables, match = t, m
  if not frame then build() end
  if fresh then
    putDown()
    over:Quiet()
    showRules, confirmUntil, told, noteSeen, lastCount = nil, nil, nil, t.note, nil
    tbl:SetFaces(ns.Book.Option("faces"))
    tbl:SetGame(m)
    layout(true)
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
    if t:Table() and ns.App.session:IsFree() and not ns.Game.InCombat() and not ns.NightWindow.IsShown() then raise() end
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

-- A round under way is given up only after a question. (The X just closes the window.)
function Window.AskGiveUp()
  if not match or not tables:Playing() then return end
  confirmUntil = now() + CONFIRM_FOR
  Window.Refresh()
end

function Window.OptionsChanged()
  if frame and match and tbl.faces ~= ns.Book.Option("faces") then tbl:SetFaces(ns.Book.Option("faces")) end
end

-- The table itself (UI/DemonTable.lua), for the tests and the renderer.
function Window.Table() return tbl end
