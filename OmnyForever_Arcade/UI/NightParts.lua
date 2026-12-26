-- Arcade: what the window of the game night (UI/NightWindow.lua) and its tab Players (UI/NightPlayers.lua) are made of.
--   Parts.Named(name, brief, class)   a player as this window writes the name: "You", in class colour, "Dummy 1"
--   Parts.First(name), Parts.ClassColor(name, class)
--   Parts.List(names)                 "Bob, Cid and You", with their colours
--   Parts.Doing(T, seat, plays)       what somebody in the night does, and its colour; plays: Tables:Lineup
--   Parts.Sure(what)                  true on the second click within some seconds; Parts.IsSure(what): whether one was made
--   Parts.Panel(parent), Parts.Line(parent, template, color)   a panel; a line of text that ends where its room does
--   local stack = Parts.Stack(parent, kinds)   rows of different heights below each other, scrolled when they do not fit
--       kinds: { [kind] = { build(row), show(row, item, width) } };  stack.frame is placed by the caller
--       stack:Resize(w, h), stack:Set({ { kind, h, ... } }), stack:Find(kind, test(item)) -> the row
local _, ns = ...

local Style, Tables, Duels = ns.Style, ns.Tables, ns.Duels
local C = Style.COLOR
local floor, max, min = math.floor, math.max, math.min

local Parts = {}
ns.NightParts = Parts

local BAR_W, BAR_GAP = 3, 5
local SURE_FOR = 4
Parts.GOLD = { 1, 0.808, 0.447 }

local function App() return ns.App end
local function same(a, b) return ns.Session.SameName(a, b) end

function Parts.First(name) return Style.Short(name):match("^%S+") or name end

local function classOf(name, class)
  if class then return class end
  if same(name, App().me) then return ns.Game.Class() end
  for _, member in ipairs(App().Members()) do if same(member.name, name) then return member.class end end
end

function Parts.Named(name, brief, class)
  if same(name, App().me) then return "You" end
  if Tables.IsDummy(name) then return (name:gsub("[<>]", "")) end
  return Style.PlayerName(brief and Parts.First(name) or Style.Short(name), classOf(name, class))
end

function Parts.ClassColor(name, class)
  local hex = ns.Game.ClassColor(classOf(name, class))
  return hex and { tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255, tonumber(hex:sub(7, 8), 16) / 255 } or C.dim
end

function Parts.List(names)
  local out = ""
  for i, name in ipairs(names) do
    local word = Parts.Named(name, true)
    out = out .. (i == 1 and "" or i == #names and " and " or ", ") .. (i > 1 and word == "You" and "you" or word)
  end
  return out
end

-- What somebody does ----------------------------------------------------------------------------------------------

Parts.OUT = { x = "Taking a break", c = "In combat", a = "Away", d = "In a Challenge" }

function Parts.Doing(T, seat, plays)
  local m = App().tables:Match()
  if seat.left then return "Has left", C.faint end
  if T.state == "run" and m and m.table == T.id and m.round == T.round and not m.over then
    for n, name in ipairs(m.names) do
      if same(name, seat.name) then
        if not m.pairs then return "Playing", C.hp end
        for k, p in ipairs(Duels.List(m)) do if (p[1] == n or p[2] == n) and m.res[k] == "-" then return "Playing", C.hp end end
        return m.who == "s" and "Waiting" or "Done", C.dim
      end
    end
  end
  if Parts.OUT[seat.num] then return Parts.OUT[seat.num], C.amber end
  if T.state == "run" then return "Plays the next round", C.dim end
  if plays and not plays[seat.name] then return "Looks on this time", C.dim end
  return "Here", C.hp
end

-- A second click --------------------------------------------------------------------------------------------------

local sure, sureAt
function Parts.IsSure(what) return sure == what and ns.Game.Now() - sureAt < SURE_FOR end
function Parts.Sure(what)
  if Parts.IsSure(what) then
    sure = nil
    return true
  end
  sure, sureAt = what, ns.Game.Now()
  return false
end

-- Frames ------------------------------------------------------------------------------------------------------------

function Parts.Panel(parent)
  local f = CreateFrame("Frame", nil, parent)
  Style.Fill(f, C.panel)
  Style.Border(f, C.line)
  return f
end

function Parts.Ink(fs, c) fs:SetTextColor(c[1], c[2], c[3]) end
function Parts.Tint(tex, c) tex:SetVertexColor(c[1], c[2], c[3], c[4] or 1) end

function Parts.Line(parent, template, color)
  local fs = Style.Text(parent, template or "GameFontHighlightSmall", color or C.text)
  fs:SetJustifyH("LEFT")
  fs:SetWordWrap(false)
  return fs
end

function Parts.Stack(parent, kinds)
  local frame = CreateFrame("Frame", nil, parent)
  local stack = { frame = frame, first = 0, items = {}, w = 1, h = 1, pools = {} }
  for kind in pairs(kinds) do stack.pools[kind] = {} end
  local bar = Style.ScrollBar(frame, BAR_W, 10, function(n)
    stack.first = n
    stack:Set(stack.items)
  end)
  bar:SetPoint("TOPRIGHT")

  function stack:Resize(w, h)
    self.w, self.h = w, h
    frame:SetSize(w, h)
  end

  -- How many rows are above the last ones that fit together.
  local function furthest(items, room)
    local i = #items
    while i > 0 and room >= items[i].h do
      room = room - items[i].h
      i = i - 1
    end
    return min(i, max(0, #items - 1))
  end

  local function rowOf(kind, n)
    local pool = stack.pools[kind]
    if not pool[n] then
      pool[n] = CreateFrame("Button", nil, frame)
      kinds[kind].build(pool[n])
    end
    return pool[n]
  end

  function stack:Set(items)
    self.items = items
    local last = furthest(items, self.h)
    self.first = max(0, min(self.first, last))
    local width = last > 0 and self.w - BAR_W - BAR_GAP or self.w
    local used, y, shown = {}, 0, 0
    for i = self.first + 1, #items do
      local item = items[i]
      if y + item.h > self.h and shown > 0 then break end
      used[item.kind] = (used[item.kind] or 0) + 1
      local row = rowOf(item.kind, used[item.kind])
      row:SetPoint("TOPLEFT", 0, -y)
      row:SetSize(width, item.h)
      row.item = item
      kinds[item.kind].show(row, item, width)
      row:Show()
      y, shown = y + item.h, shown + 1
    end
    for kind, pool in pairs(self.pools) do for n = (used[kind] or 0) + 1, #pool do
      pool[n].item = nil
      pool[n]:Hide()
    end end
    bar:SetView(self.first, #items - last, #items, max(1, floor(self.h)))
  end

  function stack:Find(kind, test)
    for _, row in ipairs(self.pools[kind]) do if row.item and test(row.item) then return row end end
  end

  frame:EnableMouseWheel(true)
  frame:SetScript("OnMouseWheel", function(_, delta)
    stack.first = stack.first - delta
    stack:Set(stack.items)
  end)
  return stack
end
