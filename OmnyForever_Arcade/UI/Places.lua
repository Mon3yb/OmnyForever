-- Arcade: what a round of the game night (Core/Tables.lua) shows beside the cards: the strip under the
-- title bar with the clock and everybody's place, count and state, and the result as a card for
-- UI/Overlay.lua. For the race and for Racing Demon; Crazy Murlocs has only its result here. Reads the tables, changes nothing.
--   local p = Places.New(parent)   Places.HEIGHT high
--   p:Resize(w, tables), p:Refresh(tables), p:Tick(tables) (the clock alone)
--   Places.Name(tables, seat)      a player as the strip writes it: "You", "Bob Stone", "Dummy 1"
--   Places.ColorOf(m, seat)        the colour of a player: the one of their murloc. Mine is always mine; of two others with the same
--                                  one the later gets the next that is free
--   Places.Count(m, x)             what a player of the Standings has, in short: "31 home"
--   Places.Result(tables, hide)    the card once the round is over
--   Places.Next(tables, hide)      what its large button does: label, click (nil: only to be waited for),
--                                  and a line of text
local _, ns = ...

local Style, Tables, Murloc = ns.Style, ns.Tables, ns.Murloc
local C = Style.COLOR
local floor, max, min = math.floor, math.max, math.min

local Places = { HEIGHT = 48 }
Places.__index = Places
ns.Places = Places

local CLOCK_W, PAD = 72, 8
local WIDE = 128 -- a cell from this width on tells more

local STATE = { s = "solved", d = "stopped", g = "gave up", t = "time up" }

function Places.Name(tables, seat)
  local m = tables:Match()
  if seat == m.me then return "You" end
  return Style.Short((m.names[seat]:gsub("[<>]", "")))
end

-- Settled once for a match, so nobody changes colour when a profile comes in late.
local colors = setmetatable({}, { __mode = "k" }) -- by match: { [seat] = id }
function Places.ColorIdOf(m, seat)
  local mine = colors[m]
  if mine then return mine[seat] end
  local taken, profile = {}, ns.App.profile
  mine = {}
  local function give(i, id)
    if id and not taken[id] then mine[i], taken[id] = id, true end
  end
  local function wish(i)
    local name = m.names[i]
    return (profile and not Tables.IsDummy(name) and profile:LookOf(name) or Murloc.For(name)).color
  end
  if m.me then give(m.me, wish(m.me)) end
  for dummies = 0, 1 do
    for i, name in ipairs(m.names) do if not mine[i] and Tables.IsDummy(name) == (dummies == 1) then give(i, wish(i)) end end
  end
  for i in ipairs(m.names) do
    for _, color in ipairs(Murloc.COLORS) do if not mine[i] then give(i, color.id) end end
  end
  colors[m] = mine
  return mine[seat]
end
function Places.ColorOf(m, seat) return Murloc.Color(Places.ColorIdOf(m, seat)).rgb end

local function newCell(f)
  local cell = { stripe = Style.Rect(f, C.accent, "ARTWORK") }
  cell.stripe:SetSize(2, Places.HEIGHT - 14)
  cell.name = Style.Text(f, "GameFontHighlight", C.text)
  cell.name:SetJustifyH("LEFT")
  cell.name:SetWordWrap(false)
  cell.count = Style.Text(f, "GameFontHighlightSmall", C.text)
  cell.count:SetJustifyH("LEFT")
  cell.count:SetWordWrap(false)
  cell.track, cell.bar = Style.Rect(f, { 0.188, 0.220, 0.282, 1 }, "BORDER"), Style.Rect(f, C.accent, "ARTWORK")
  return cell
end

function Places.New(parent)
  local f = CreateFrame("Frame", nil, parent)
  Style.Fill(f, { 0.075, 0.094, 0.153, 1 })
  local self = setmetatable({ frame = f, cells = {}, each = 1 }, Places)
  self.clock = Style.Text(f, "GameFontNormalLarge", C.text)
  self.clock:SetPoint("CENTER", f, "LEFT", floor(CLOCK_W / 2), 6)
  self.sub = Style.Text(f, "GameFontHighlightSmall", C.dim)
  self.sub:SetPoint("CENTER", f, "LEFT", floor(CLOCK_W / 2), -12)
  for i = 1, Tables.ROOM do self.cells[i] = newCell(f) end
  return self
end

function Places:Resize(w, tables)
  self.frame:SetSize(w, Places.HEIGHT)
  self.w = w
  if tables:Match() then self:Refresh(tables) end
end

local function layout(self, n)
  if self.laid == n .. ":" .. self.w then return end
  self.laid = n .. ":" .. self.w
  self.each = floor((self.w - CLOCK_W - PAD) / n)
  local width = self.each - 2 * PAD
  for i, cell in ipairs(self.cells) do
    local x = CLOCK_W + (i - 1) * self.each
    for _, part in pairs(cell) do
      part:SetShown(i <= n)
      part:ClearAllPoints()
    end
    cell.stripe:SetPoint("TOPLEFT", x, -7)
    cell.name:SetPoint("TOPLEFT", x + PAD, -5)
    cell.name:SetWidth(width)
    cell.count:SetPoint("TOPLEFT", x + PAD, -20)
    cell.count:SetWidth(width)
    cell.track:SetPoint("TOPLEFT", x + PAD, -36)
    cell.track:SetSize(width, 5)
    cell.bar:SetPoint("TOPLEFT", x + PAD, -36)
    cell.bar:SetHeight(5)
  end
end

-- What a player has: the words, and how much of the bar.
local function count(m, x, wide)
  if m.key == "murlocs" then
    if x.gone then return "gone", 0 end
    return m.set.points > 0 and x.points .. (x.points == 1 and " point" or " points") or x.cards .. (x.cards == 1 and " card" or " cards"), 0
  end
  if m.key == "demon" then
    local points = x.points .. (wide and (x.points == 1 and " point" or " points") or " pts")
    return x.gone and "gone" or points .. (wide and ", demon " or " · ") .. x.demon, (m.set.cards - x.demon) / m.set.cards
  end
  local home = x.home .. " home"
  if x.gone then return "gone", x.home / 52 end
  if x.how then return wide and STATE[x.how] .. " · " .. home or x.how == "s" and "solved" or home, x.home / 52 end
  return home .. (wide and ", " .. x.down .. " down" or ""), x.home / 52
end

function Places.Count(m, x) return (count(m, x, false)) end

function Places:Refresh(tables)
  local m = tables:Match()
  layout(self, #m.names)
  for _, x in ipairs(tables:Standings()) do
    local cell, color = self.cells[x.seat], Places.ColorOf(m, x.seat)
    local text, share = count(m, x, self.each >= WIDE)
    cell.name:SetText(x.place .. ". " .. Places.Name(tables, x.seat))
    cell.count:SetText(text)
    local ink = x.gone and C.faint or color
    cell.name:SetTextColor(ink[1], ink[2], ink[3])
    cell.stripe:SetVertexColor(color[1], color[2], color[3], x.gone and 0.3 or 1)
    cell.bar:SetVertexColor(color[1], color[2], color[3], x.gone and 0.3 or 0.8)
    cell.bar:SetWidth(max(1, floor((self.each - 2 * PAD) * min(1, share))))
    cell.bar:SetShown(share > 0)
  end
  self:Tick(tables)
end

function Places:Tick(tables)
  local m = tables:Match()
  local left = m.over and self.left or math.ceil(tables:Left())
  local sub = m.over and "over" or m.call and "last call" or "left"
  if left == self.left and sub == self.said then return end
  self.left, self.said = left, sub
  local color = (left or 0) < 60 and not m.over and C.low or C.text
  self.clock:SetText(ns.SolitaireWindow.Clock(left or 0))
  self.clock:SetTextColor(color[1], color[2], color[3])
  self.sub:SetText(sub)
end

-- The result ----------------------------------------------------------------------------------------

local function why(tables, m)
  if m.key ~= "demon" then return nil end
  local over = m.mid.over
  local seat = tonumber(over:match("^e(%d)$"))
  if seat then return (seat == m.me and "Your demon" or "The demon of " .. Places.Name(tables, seat)) .. " is empty." end
  return over == "t" and "Time is up." or over == "s" and "Nobody could play for a minute." or "Nobody else is left."
end

local function line(tables, m, x)
  local text = x.place .. ".  " .. Style.Colored(Places.Name(tables, x.seat), Places.ColorOf(m, x.seat)) .. ": "
  if x.gone then return text .. "left the round" end
  if m.key == "demon" then
    return text .. x.points .. (x.points == 1 and " point (" or " points (") .. x.cards .. " in the middle, " .. x.demon .. " left in the demon)"
  end
  if m.key == "murlocs" then
    if m.set.points > 0 then return text .. x.points .. (x.points == 1 and " point" or " points") end
    return text .. (x.cards == 0 and "no cards left" or x.cards .. (x.cards == 1 and " card" or " cards") .. ", worth " .. x.left)
  end
  if x.how == "s" then return text .. "solved it in " .. ns.SolitaireWindow.Clock(x.time) end
  return text .. x.home .. " home, " .. x.down .. " face down" .. (x.how == "g" and ", gave up" or "")
end

-- The rounds won tonight, once there were several.
local function tally(tables)
  local sum, parts = 0, {}
  for name, wins in pairs(tables.s.tally) do
    sum = sum + wins
    parts[#parts + 1] = (name == tables.me and "You" or Style.Short((name:gsub("[<>]", "")))) .. " " .. wins
  end
  table.sort(parts)
  return sum > 1 and "Rounds won tonight: " .. table.concat(parts, ", ") or nil
end

function Places.Next(tables, hide)
  local T, m = tables:Table(), tables:Match()
  if not T or not m or T.id ~= m.table then return "Close", hide end
  if not m.over then return "Close", hide, "The others are still playing." end
  if T.state == "run" then return "One moment..." end
  if T.state == "call" then return "Next one follows", nil, tables:Out() and "You are taking a break." or nil end
  if T.mine and Tables.CanStart(T) then
    local n = select(2, tables:Lineup(T))
    return "Play again with " .. n, function() tables:Start() end
  end
  local function on()
    hide()
    ns.App.OpenNight("play")
  end
  if T.mine then return "Go on", on, "Nobody else is there for another round." end
  return "Go on", on, tables:Out() and "You are taking a break." or Style.Short(T.host) .. " picks the next game."
end

function Places.Result(tables, hide)
  local m, T = tables:Match(), tables:Table()
  local list, lines, first, mine, names = tables:Standings(), {}, 0, nil, {}
  lines[1] = why(tables, m)
  for _, x in ipairs(list) do
    lines[#lines + 1] = line(tables, m, x)
    names[#names + 1] = m.names[x.seat]
    if x.place == 1 then first = first + 1 end
    if x.seat == m.me then mine = x.place end
  end
  local cards = Tables.GameOf(m.key).Cards
  if cards then lines[#lines + 1] = Style.Colored(cards(m) .. (cards(m) == 1 and " card played" or " cards played"), C.dim) end
  lines[#lines + 1] = tally(tables)
  local title = first > 1 and "DRAW" or "VICTORY"
  if not mine then title = first > 1 and "DRAW" or Places.Name(tables, list[1].seat):upper() .. " WINS" -- I only watched
  elseif mine ~= 1 then title = "PLACE " .. mine .. " OF " .. #list end
  local card = { title = title, color = mine ~= 1 and C.amber or first > 1 and C.dim or C.hp, width = 440,
    faces = names, gain = ns.App.GainOf(m.id) }
  local text
  card.main, card.onMain, text = Places.Next(tables, hide)
  if T and T.id == m.table then
    if T.mine and card.main ~= "Go on" then
      card.other, card.onOther = "Another game", function()
        hide()
        ns.App.OpenNight("play")
      end
    end
    lines[#lines + 1] = text
  end
  card.text = table.concat(lines, "\n")
  return card
end
