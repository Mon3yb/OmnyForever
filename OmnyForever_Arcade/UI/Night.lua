-- Arcade: the view Game night of the Module Tab: the door to its window (UI/NightWindow.lua). It says what a game
-- night is, or how the one I am in stands, lists the invitations to me and the nights I can join, and has one big
-- button that starts one or opens the window. Everything else is done there.
local _, ns = ...

local Style, Tables, Poster = ns.Style, ns.Tables, ns.Poster
local C = Style.COLOR
local floor, max, min = math.floor, math.max, math.min

local Night = {}
ns.Night = Night

local GAP, INSET, ROW_H, BUTTON_H = 16, 16, 44, 40
local ROWS = 5
local SMALL_FACE, FACES = 26, 10

local view, card, list
local posters, rows, faces = {}, {}, {}

local short = Style.Short
local function App() return ns.App end

local function newPanel()
  local f = CreateFrame("Frame", nil, view)
  Style.Fill(f, C.panel)
  Style.Border(f, C.line)
  return f
end

local function text(parent, template, color, y)
  local fs = Style.Text(parent, template, color)
  fs:SetPoint("TOPLEFT", INSET, -y)
  fs:SetJustifyH("LEFT")
  fs:SetSpacing(3)
  return fs
end

local function buildCard()
  card = newPanel()
  card:SetPoint("BOTTOMLEFT")
  card.caption = text(card, "GameFontNormalSmall", C.accent, 16)
  card.title = text(card, "GameFontHighlightLarge", C.text, 33)
  card.text = text(card, "GameFontHighlightSmall", C.dim, 58)
  for i = 1, FACES do
    faces[i] = ns.Avatar.New(card, SMALL_FACE)
    faces[i]:SetPoint("BOTTOMLEFT", INSET + (i - 1) * (SMALL_FACE + 6), INSET + BUTTON_H + 16)
  end
  card.open = Style.PrimaryButton(card, "", 10, BUTTON_H, function()
    if App().tables:Table() then App().OpenNight("play") elseif App().StartNight() then App().OpenNight("players") end
  end)
  card.open:SetPoint("BOTTOMLEFT", INSET, INSET)
  card.game = Style.Button(card, "Show game", 96, BUTTON_H, function() App().ShowGame() end)
  card.game:SetPoint("BOTTOMRIGHT", -INSET, INSET)
end

local function buildList()
  list = newPanel()
  list:SetPoint("BOTTOMRIGHT")
  list.head = Style.Heading(list, "Invitations and game nights")
  list.head:SetPoint("TOPLEFT", INSET, -16)
  list.none = text(list, "GameFontHighlightSmall", C.dim, 38)
  for i = 1, ROWS do
    local row = CreateFrame("Frame", nil, list)
    row:SetPoint("TOPLEFT", INSET, -36 - (i - 1) * ROW_H)
    row.face = ns.Avatar.New(row, 28)
    row.face:SetPoint("LEFT", 0, 0)
    row.join = Style.Button(row, "Join", 56, 24, function(b) if App().JoinNight(b.night) then App().OpenNight() end end)
    row.join:SetPoint("RIGHT")
    row.no = Style.Button(row, "No", 30, 24, function(b) App().Refuse(b.night) end)
    row.no:SetPoint("RIGHT", row.join, "LEFT", -4, 0)
    row.who = Style.Text(row, "GameFontHighlight", C.text)
    row.who:SetPoint("BOTTOMLEFT", row, "LEFT", 40, 1)
    row.what = Style.Text(row, "GameFontHighlightSmall", C.dim)
    row.what:SetPoint("TOPLEFT", row, "LEFT", 40, -3)
    for _, fs in ipairs({ row.who, row.what }) do
      fs:SetJustifyH("LEFT")
      fs:SetWordWrap(false)
    end
    rows[i] = row
  end
end

function Night.Build(parent)
  view = CreateFrame("Frame", nil, parent)
  for i, key in ipairs(Tables.ORDER) do -- pictures, no buttons
    posters[i] = Poster.New(view, key, Tables.GameName(key), nil, function() end, key == "group" and "solitaire" or nil)
    posters[i]:EnableMouse(false)
  end
  buildCard()
  buildList()
  Night.card, Night.list, Night.rows = card, list, rows
  return view
end

function Night.Resize(w, h)
  view:SetSize(w, h)
  local cardH = min(230, max(200, floor(h * 0.5)))
  local each = floor((w - 2 * GAP) / 3)
  for i, poster in ipairs(posters) do
    poster:Resize(i == 3 and w - 2 * (each + GAP) or each, h - cardH - GAP)
    poster:ClearAllPoints()
    poster:SetPoint("TOPLEFT", (i - 1) * (each + GAP), 0)
  end
  local cardW = floor((w - GAP) * 0.54)
  card:SetSize(cardW, cardH)
  card.w = cardW - 2 * INSET
  for _, fs in ipairs({ card.caption, card.title, card.text }) do fs:SetWidth(card.w) end
  local listW = w - GAP - cardW
  list:SetSize(listW, cardH)
  list.none:SetWidth(listW - 2 * INSET)
  list.fits = max(1, floor((cardH - 36 - 8) / ROW_H))
  for _, row in ipairs(rows) do
    row:SetSize(listW - 2 * INSET, ROW_H)
    row.room = listW - 2 * INSET - 104
  end
end

local function game(T)
  local name = T.key and Tables.GameName(T.key)
  return T.state == "run" and "playing " .. name or T.state == "call" and name .. " starts" or name and "next: " .. name or "no game picked yet"
end

local function refreshCard(T)
  for i, face in ipairs(faces) do
    local seat = T and T.seats[i]
    face:SetShown(seat ~= nil)
    if seat then face:SetPlayer(seat.name) end
  end
  local playing = App().tables:Playing()
  card.game:SetShown(playing)
  card.open:SetSize(card.w - (playing and 104 or 0), BUTTON_H)
  card.open.label:SetText(T and "Open Game Night" or "Start a Game Night")
  if T then
    card.caption:SetText("YOU ARE IN  ·  ROUND " .. T.round)
    card.title:SetText(T.mine and "Your Game Night" or short(T.host) .. "'s Game Night")
    card.text:SetText(#T.seats .. " here, " .. game(T) .. "." .. (App().tables:Out() and " You are taking a break." or ""))
  else
    card.caption:SetText("TWO TO TEN PLAYERS")
    card.title:SetText("Play together")
    card.text:SetText("With your group, or with friends wherever they are. Come together first, then play one game after another: "
      .. "cards, Solitaire against each other, or 1 vs 1 in turns.")
  end
end

local function refreshList(T)
  local n = 0
  local function add(name, words, id, join, invited)
    if n >= min(ROWS, list.fits) then return end
    n = n + 1
    local row = rows[n]
    row.face:SetPlayer(name)
    row.who:SetText(ns.NightWindow.Named(name))
    row.what:SetText(words)
    row.who:SetWidth(row.room - (invited and 34 or 0))
    row.what:SetWidth(row.room - (invited and 34 or 0))
    row.join.night, row.no.night = id, id
    row.join:SetShown(join)
    row.no:SetShown(invited)
    row:Show()
  end
  for _, i in ipairs(App().invites.mine) do add(i.from, "Invites you: " .. App().InviteWords(i), i.id, T == nil, true) end
  for _, night in ipairs(App().tables:List()) do
    if night ~= T and not App().invites:Mine(night.id) then add(night.host, #night.seats .. " there, " .. game(night), night.id, not App().NightFull(night) and T == nil, false) end
  end
  for i = n + 1, ROWS do rows[i]:Hide() end
  list.none:SetShown(n == 0)
  list.none:SetText(T and "No other one." or "Nobody has started one yet. Those of your group and friends show up here, and whoever invites you.")
end

function Night.Refresh()
  if not App().tables or not App().invites then return end
  if not App().tables:Table() then App().AskFriends() end
  local T = App().tables:Table()
  refreshCard(T)
  refreshList(T)
end
