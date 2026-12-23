-- NeedyGreedy: the Board. A window that shows one card per running Drop
-- (newest on top, UI/Card.lua) with the Picks, Rolls and Winner, or the
-- sample Drops of Preview; when it opens and closes
-- and which cards it shows is the Board timing's (Core/BoardTiming.lua).
-- Display only: it never rolls and never touches the game's roll popups.
-- Movable by its title bar; the position is kept in NeedyGreedyDB.board (per
-- account). Grows with its cards up to the look's maximum height (a share of
-- the screen height), then scrolls with the mouse wheel. The Board look
-- (Core/Look.lua, applied live by Board.ApplyLook): scale, background
-- opacity (the Board's and its cards' fill; the title bar stays solid),
-- width, maximum height, compact cards.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local Board = {}
ns.Board = Board

local PAD, TITLE_H, GAP = 8, 24, 6
local SCROLL_STEP = 40
-- Seconds between checks of the mouse, and between renders (the time left).
local HOVER_EVERY, RENDER_EVERY = 0.2, 1

local frame, scroll, content
local cards = {} -- card frames, reused
local timing -- the Board timing (BoardTiming.New), set by Board.Init
local hovered, scrollOffset, maxScroll = false, 0, 0
local look = ns.Look.DEFAULTS -- the Board look (Board.ApplyLook)

local function cardWidth() return look.width - 2 * PAD end

-- Position ----------------------------------------------------------------------------

local function savePosition()
  if type(NeedyGreedyDB) ~= "table" then return end
  local point, _, relPoint, x, y = frame:GetPoint(1)
  NeedyGreedyDB.board = { point = point, relPoint = relPoint, x = x, y = y }
end

-- The saved position, else the right side of the screen, vertically centred.
local function restorePosition()
  frame:ClearAllPoints()
  local p = type(NeedyGreedyDB) == "table" and NeedyGreedyDB.board
  if type(p) == "table" and p.point then
    frame:SetPoint(p.point, UIParent, p.relPoint or p.point, p.x or 0, p.y or 0)
  else
    frame:SetPoint("RIGHT", UIParent, "RIGHT", -40, 0)
  end
end

-- Cards (UI/Card.lua) ------------------------------------------------------------------

local function cardFrame(i)
  cards[i] = cards[i] or ns.Card.New(content, cardWidth(), look.compact)
  return cards[i]
end

local function setScroll(offset)
  scrollOffset = math.max(0, math.min(offset, maxScroll))
  scroll:SetVerticalScroll(scrollOffset)
end

local function render(now)
  local list = timing:Cards(now)
  local y = -PAD
  for i, card in ipairs(list) do
    local f = cardFrame(i)
    f.key = card.key
    f.bg:SetVertexColor(C.panel[1], C.panel[2], C.panel[3], look.opacity)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", content, "TOPLEFT", PAD, y)
    f:Show()
    y = y - ns.Card.Fill(f, card) - GAP
  end
  for i = #list + 1, #cards do cards[i]:Hide() end
  local contentHeight = -y - GAP + PAD
  content:SetHeight(contentHeight)
  -- The screen in the Board's own units (its scale shrinks or grows them).
  local screen = UIParent:GetHeight()
  local maxBody = (type(screen) == "number" and screen > 0 and screen or 768) * look.maxHeight / look.scale - TITLE_H
  local body = math.min(contentHeight, maxBody)
  frame:SetHeight(TITLE_H + body)
  maxScroll = math.max(0, contentHeight - body)
  setScroll(scrollOffset)
end

-- Frame ---------------------------------------------------------------------------------

local function createTitle()
  local title = CreateFrame("Frame", nil, frame)
  title:SetPoint("TOPLEFT"); title:SetPoint("TOPRIGHT"); title:SetHeight(TITLE_H)
  Style.Fill(title, C.title)
  title:EnableMouse(true)
  title:RegisterForDrag("LeftButton")
  title:SetScript("OnDragStart", function() frame:StartMoving() end)
  title:SetScript("OnDragStop", function()
    frame:StopMovingOrSizing()
    frame:SetUserPlaced(false) -- NeedyGreedyDB keeps the position, not the layout cache
    savePosition()
  end)
  local name = Style.Text(title, "GameFontNormal", C.accent)
  name:SetPoint("LEFT", PAD + 2, 0)
  name:SetText("NeedyGreedy")

  local close = CreateFrame("Button", nil, title)
  close:SetSize(22, 22)
  close:SetPoint("RIGHT", -3, 0)
  local x = Style.Text(close, "GameFontHighlight", C.dim)
  x:SetPoint("CENTER")
  x:SetText("x")
  close:SetScript("OnEnter", function() x:SetTextColor(C.accent[1], C.accent[2], C.accent[3]) end)
  close:SetScript("OnLeave", function() x:SetTextColor(C.dim[1], C.dim[2], C.dim[3]) end)
  close:SetScript("OnClick", function()
    timing:Close()
    Board.Refresh()
  end)
  frame.close = close
end

-- While shown: checks the mouse (hovering holds the Board open, leaving
-- starts the delay again), lets the Board timing close it and renders the
-- time left once a second.
local function onUpdate(_, elapsed)
  frame.sinceHover = frame.sinceHover + elapsed
  frame.sinceRender = frame.sinceRender + elapsed
  if frame.sinceHover < HOVER_EVERY then return end
  frame.sinceHover = 0
  local now = ns.Game.Now()
  local over = frame:IsMouseOver() == true
  if over ~= hovered then
    hovered = over
    timing:SetHovered(over, now)
  else
    timing:Tick(now)
  end
  if not timing:IsShown() then frame:Hide(); return end
  if frame.sinceRender >= RENDER_EVERY then
    frame.sinceRender = 0
    render(now)
  end
end

local function create()
  frame = CreateFrame("Frame", "NeedyGreedyBoard", UIParent)
  frame:SetWidth(look.width)
  frame:SetScale(look.scale)
  frame:SetFrameStrata(look.strata)
  frame:SetMovable(true)
  frame:SetClampedToScreen(true)
  frame:EnableMouse(true)
  frame:Hide()
  frame.bg = Style.Fill(frame, C.bg)
  frame.bg:SetVertexColor(C.bg[1], C.bg[2], C.bg[3], look.opacity)
  Style.Border(frame, C.line, "OVERLAY")
  createTitle()

  scroll = CreateFrame("ScrollFrame", nil, frame)
  scroll:SetPoint("TOPLEFT", 0, -TITLE_H)
  scroll:SetPoint("BOTTOMRIGHT", 0, 0)
  scroll:EnableMouseWheel(true)
  scroll:SetScript("OnMouseWheel", function(_, delta) setScroll(scrollOffset - delta * SCROLL_STEP) end)
  content = CreateFrame("Frame", nil, scroll)
  content:SetWidth(look.width)
  scroll:SetScrollChild(content)

  frame.sinceHover, frame.sinceRender = 0, 0
  frame:SetScript("OnUpdate", onUpdate)
  -- Only the X and the Board timing close the Board: hiding the whole UI
  -- (Alt+Z) hides it with UIParent and leaves it open underneath.
  frame:SetScript("OnShow", function()
    restorePosition()
    scrollOffset = 0
  end)
end

-- The Board timing the Board shows (ns.BoardTiming.New).
function Board.Init(boardTiming)
  timing = boardTiming
end

-- Made-up sample Drops for Preview (BoardTiming's Timing:Preview): one
-- running with mixed Picks and players still Waiting, one with a Winner (and
-- a player who could not roll), one All Passed.
local function sampleLink(itemID, color, name)
  return "|c" .. color .. "|Hitem:" .. itemID .. "::::::::60:::::|h[" .. name .. "]|h|r"
end
-- ending: nil while it runs, { winner = { name, class } } or { allPassed = true }.
Board.SAMPLE_WON = "sample:2" -- the key of the sample with a Winner
local function sample(n, itemLink, groups, ending)
  local d = { itemLink = itemLink, itemID = ns.Drop.ItemID(itemLink), groups = groups, finished = ending ~= nil,
    winner = ending and ending.winner, allPassed = ending and ending.allPassed == true or false }
  return { key = "sample:" .. n, drop = d, timeLeft = not ending and 42 or nil }
end
local function samples()
  return {
    sample(1, sampleLink(16922, "ffa335ee", "Leggings of Transcendence"), {
      { pick = "Need", players = { { name = "Bonk", class = "WARRIOR", roll = 87 }, { name = "Ann", class = "MAGE", roll = 12 } } },
      { pick = "Greed", players = { { name = "Dee", class = "PRIEST", roll = 64 } } },
      { pick = "Pass", players = { { name = "Cid", class = "ROGUE" } } },
      { pick = "Waiting", players = { { name = "Eli", class = "HUNTER" }, { name = "Fin", class = "DRUID" } } },
    }),
    sample(2, sampleLink(18563, "ffff8000", "Bindings of the Windseeker"), {
      { pick = "Need", players = { { name = "Ann", class = "MAGE", roll = 93, isWinner = true } } },
      { pick = "Greed", players = { { name = "Bonk", class = "WARRIOR", roll = 99 } } },
      { pick = "Pass", players = { { name = "Cid", class = "ROGUE" }, { name = "Dee", class = "PRIEST" } } },
      { pick = "No Roll", players = { { name = "Eli", class = "HUNTER" } } },
    }, { winner = { name = "Ann", class = "MAGE" } }),
    sample(3, sampleLink(16801, "ffa335ee", "Arcanist Belt"), {
      { pick = "Pass", players = { { name = "Ann", class = "MAGE" }, { name = "Bonk", class = "WARRIOR" },
        { name = "Cid", class = "ROGUE" }, { name = "Dee", class = "PRIEST" } } },
    }, { allPassed = true }),
  }
end

-- Preview: opens the Board with the sample Drops; a real Drop replaces them.
function Board.Preview()
  timing:Preview(samples(), ns.Game.Now())
  Board.Refresh()
end

-- A click on a Preview button (Timing:TogglePreview): the samples, or off
-- again, or the Board with the real Drops while one runs (never hides one).
-- Returns "shown", "ended" or "live".
function Board.TogglePreview()
  local result = timing:TogglePreview(samples(), ns.Game.Now())
  Board.Refresh()
  return result
end

-- Whether the Board shows Preview's samples.
function Board.Previewing() return timing ~= nil and timing:Previewing() end

-- Whether the Board is open (also with Preview's samples).
function Board.IsShown() return timing ~= nil and timing:IsShown() end

-- Where the Winner of Drop `key` is named on the open Board, in UIParent
-- units (at the edge of its cards when scrolled out of sight); nothing when
-- the Board or the Drop does not show.
function Board.WinnerSpot(key)
  if not (key and frame and frame:IsVisible()) then return end
  for _, f in ipairs(cards) do
    if f.key == key and f:IsVisible() then
      local ok, x, y = pcall(function()
        local name = f.winnerName or f.state
        local k = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
        local _, middle = name:GetCenter()
        middle = math.max(scroll:GetBottom(), math.min(scroll:GetTop(), middle))
        return ((name:GetLeft() or 0) + 24) * k, middle * k
      end)
      if ok then return x, y end
      return
    end
  end
end

-- The Board look { scale, opacity, width, maxHeight, compact, strata } (Look:Get()),
-- applied at once: an open Board takes it on the spot (it stays clamped to
-- the screen), compact cards are made anew.
function Board.ApplyLook(newLook)
  local before = look
  look = newLook or ns.Look.DEFAULTS
  if before.compact ~= look.compact then
    for _, f in ipairs(cards) do f:Hide() end
    cards = {}
  end
  if not frame then return end
  frame:SetScale(look.scale)
  frame:SetFrameStrata(look.strata) -- its cards are its children: they follow
  frame:SetWidth(look.width)
  content:SetWidth(look.width)
  frame.bg:SetVertexColor(C.bg[1], C.bg[2], C.bg[3], look.opacity)
  for _, f in ipairs(cards) do ns.Card.Resize(f, cardWidth()) end
  if frame:IsShown() then render(ns.Game.Now()) end
end

-- Shows the Board with the Board timing's cards, or hides it.
function Board.Refresh()
  if ns.Tab and ns.Tab.ShowPreview then ns.Tab.ShowPreview() end -- its Preview buttons follow (X, a real Drop)
  if not timing:IsShown() then
    if frame then frame:Hide() end
    return
  end
  if not frame then create() end
  frame:Show()
  render(ns.Game.Now())
end

-- Edit layout (OmnyForever.RegisterAnchor) ---------------------------------------------
-- The Board's place in the Core's layout editor. The editor speaks in
-- UIParent units; the saved offsets are in the Board's own scale (the look's
-- Scale), so they are turned both ways. Its size: the Board as it shows
-- now, else a Board with several rolls (PREVIEW_BODY, within the look's
-- maximum height). The editor draws its stand-in: no Drop and no Preview
-- is made, the Board timing is not touched.
Board.ANCHOR = "NeedyGreedy.Board"
local DEFAULT = { point = "RIGHT", relPoint = "RIGHT", x = -40, y = 0 }
local PREVIEW_BODY, PREVIEW_BODY_COMPACT = 260, 150 -- about three cards with their rolls

local function scaled(p, s)
  return { point = p.point, relPoint = p.relPoint or p.point, x = (p.x or 0) * s, y = (p.y or 0) * s }
end

function Board.AnchorSize()
  local s = look.scale
  local h = frame and frame:IsShown() and frame:GetHeight()
  if type(h) ~= "number" or h <= 0 then
    local screen = UIParent:GetHeight()
    local maxBody = (type(screen) == "number" and screen > 0 and screen or 768) * look.maxHeight / s - TITLE_H
    h = TITLE_H + math.min(look.compact and PREVIEW_BODY_COMPACT or PREVIEW_BODY, maxBody)
  end
  return look.width * s, h * s
end

function Board.AnchorRead()
  local p = type(NeedyGreedyDB) == "table" and NeedyGreedyDB.board
  if type(p) ~= "table" or type(p.point) ~= "string" then return nil end
  return scaled(p, look.scale)
end

function Board.AnchorDefault() return scaled(DEFAULT, look.scale) end

-- Saves position p (UIParent units; nil: the default place) and moves the Board there.
function Board.AnchorSave(p)
  if type(NeedyGreedyDB) == "table" then
    local s = look.scale
    NeedyGreedyDB.board = p and { point = p.point, relPoint = p.relPoint or p.point, x = (p.x or 0) / s,
      y = (p.y or 0) / s } or nil
  end
  if frame then restorePosition() end
end

if OmnyForever and OmnyForever.RegisterAnchor then
  OmnyForever.RegisterAnchor(Board.ANCHOR, {
    module = "NeedyGreedy",
    label = "Roll board",
    accent = { C.accent[1], C.accent[2], C.accent[3] },
    size = Board.AnchorSize,
    read = Board.AnchorRead,
    default = Board.AnchorDefault,
    save = Board.AnchorSave,
  })
end
