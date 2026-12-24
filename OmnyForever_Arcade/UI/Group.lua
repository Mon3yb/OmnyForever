-- Arcade: the Group panel of Solitaire in the Play view: games for two to five players at a table
-- (Core/Tables.lua). Without a table: the open ones of the group. At one: who sits there and who
-- is ready; the host adds Training Dummies, takes seats away and changes the options.
--   local group = Group.New(parent)
--   group:Resize(w, h), group:Refresh()
--   Group.Action()   what the big button says and does (as Play.Action)
local _, ns = ...

local Style, List, Setup, Tables = ns.Style, ns.List, ns.Setup, ns.Tables
local C = Style.COLOR
local floor, concat = math.floor, table.concat

local Group = {}
Group.__index = Group
ns.Group = Group

local ROW_H, HEAD_H, LINE_H, BUTTON_H = 24, 22, 30, 24

local chosen -- the id of the table picked in the list

local function T() return ns.App.tables end
local short = Style.Short
local function gameName(table) return Tables.GAMES[table.key].name end
local function plain(name) return short((name:gsub("[<>]", ""))) end

local function named(name)
  for _, member in ipairs(ns.App.Members()) do
    if ns.Session.SameName(member.name, name) then return Style.PlayerName(short(name), member.class) end
  end
  return plain(name)
end

-- The table a click on the big button means: the one picked, else the first with a seat left.
local function pick(list)
  local first
  for _, table in ipairs(list) do
    if table.id == chosen then return table end
    if not first and table.state == "open" and #table.seats < Tables.SEATS then first = table end
  end
  return first or list[1]
end

-- The big button ---------------------------------------------------------------------------------

-- "Open a table" and "Options": the step before, with the choice of the game on top.
local function setUp(label, text, go)
  ns.Play.SetUp({ table = true, label = label, text = text, go = go })
end

function Group.Open()
  setUp("Open the table", "Everybody in your group with Omny Arcade sees it. They read your options before they sit down.",
    function() ns.App.OpenTable(Setup.Next(ns.App.TableGame())) end)
end

function Group.Options()
  ns.App.ChooseTableGame(T():Table().key)
  setUp("Set it so", "Everybody at the table is asked again whether they play.", function() T():Change(Setup.Next(ns.App.TableGame())) end)
end

local function waitingFor(table)
  local names = {}
  for _, seat in ipairs(table.seats) do if seat.num == "-" then names[#names + 1] = short(seat.name) end end
  return names
end

function Group.Action()
  local t = T()
  local table, m = t:Table(), t:Match()
  if m and not m.over then return "Show the game", "You gave up. The others play on.", "go", ns.App.ShowTable end
  if not table then
    local list = t:List()
    local first = pick(list)
    if not first then return "Open a table", "For two to five in your group, or alone with Training Dummies.", "go", Group.Open end
    local label = "Sit down with " .. short(first.host)
    if first.state ~= "open" then return label, "They are playing. You can sit down after the round.", "off" end
    if #first.seats >= Tables.SEATS then return label, "All " .. Tables.SEATS .. " seats are taken.", "off" end
    return label, ns.App.GameWords(first.game) .. ".", "go", function() ns.App.SitDown(first.id) end
  end
  if table.mine then
    local ready, missing = Tables.Ready(table), waitingFor(table)
    if ready < 2 then return "Start", "It takes two. Wait for your group, or add a Training Dummy.", "off" end
    return "Start with " .. ready, missing[1] and "Without " .. concat(missing, ", ") .. ", who " .. (missing[2] and "have" or "has") .. " not agreed yet." or "Everybody is ready.",
      "go", function() t:Start() end
  end
  if table.state ~= "open" then return "One moment...", "The round is running.", "off" end
  if t:Agreed() then return "You are in", short(table.host) .. " starts the round.", "off" end
  return "I am in", table.round > 1 and "Another round? Look at the options above first." or "", "go", function() ns.App.SitDown(table.id) end
end

-- Building ------------------------------------------------------------------------------------------

function Group.New(parent)
  local frame = CreateFrame("Frame", nil, parent)
  local self = setmetatable({ frame = frame, shown = {} }, Group)
  self.head = Style.Heading(frame, "")
  self.head:SetPoint("TOPLEFT", 0, -3)
  self.line = Style.Text(frame, "GameFontHighlightSmall", C.dim)
  self.line:SetPoint("TOPLEFT", 0, -HEAD_H + 2)
  self.line:SetJustifyH("LEFT")
  self.line:SetJustifyV("TOP")
  self.about = Style.Text(frame, "GameFontHighlightSmall", C.dim)
  self.about:SetPoint("TOPLEFT", 0, -HEAD_H)
  self.about:SetJustifyH("LEFT")
  self.about:SetSpacing(3)
  self.about:SetText("Nobody has a table open.\n\n"
    .. "Open one and everybody in your group with Omny Arcade can sit down, five at most. You start the round when enough are ready. "
    .. "Free seats can be taken by Training Dummies.\n\n"
    .. "Solitaire Race: the same deal for all.\nRacing Demon: own decks, shared piles in the middle.")

  self.tables = List.New(frame, ROW_H, function(row, n)
    List.Choice(row, n)
    row:SetScript("OnClick", function(button)
      local table = self.shown[button.index]
      chosen = table and table.id
      ns.Tab.Refresh()
    end)
  end, function(row, i)
    local table = self.shown[i]
    row.left:SetText(named(table.host) .. "  " .. Style.Colored(gameName(table), C.dim))
    if table.state == "open" then row:SetRight(#table.seats .. " of " .. Tables.SEATS, C.hp) else row:SetRight("Playing", C.amber) end
    row:SetChosen(table == self.picked)
  end)
  self.tables.frame:SetPoint("TOPLEFT", 0, -HEAD_H)

  self.seats = {}
  for i = 1, Tables.SEATS do
    local row = CreateFrame("Frame", nil, frame)
    if i % 2 == 0 then Style.Fill(row, { 1, 1, 1, 0.02 }) end
    row:SetPoint("TOPLEFT", 0, -HEAD_H - LINE_H - (i - 1) * ROW_H)
    row.left = Style.Text(row, "GameFontHighlightSmall", C.text)
    row.left:SetPoint("LEFT", 9, 0)
    row.left:SetWordWrap(false)
    row.left:SetJustifyH("LEFT")
    row.right = Style.Text(row, "GameFontHighlightSmall", C.dim)
    row.right:SetPoint("RIGHT", -30, 0)
    row.remove = Style.Button(row, "x", 18, 18, function() T():Remove(row.name) end)
    row.remove:SetPoint("RIGHT", -4, 0)
    self.seats[i] = row
  end

  self.open = Style.Button(frame, "Open a table of my own", 10, BUTTON_H, Group.Open)
  self.open:SetPoint("BOTTOMLEFT")
  self.dummy = Style.Button(frame, "+ Dummy", 10, BUTTON_H, function() T():AddDummy() end)
  self.options = Style.Button(frame, "Options", 10, BUTTON_H, Group.Options)
  self.leave = Style.Button(frame, "", 10, BUTTON_H, function() T():Leave() end)
  return self
end

function Group:Resize(w, h)
  self.w = w
  self.frame:SetSize(w, h)
  self.line:SetWidth(w)
  self.about:SetWidth(w)
  self.tables:Resize(w, h - HEAD_H - BUTTON_H - 6)
  for _, row in ipairs(self.seats) do
    row:SetSize(w, ROW_H)
    row.left:SetWidth(w - 110)
  end
  self.open:SetSize(w, BUTTON_H)
  self.laid = nil
end

local STATE = { host = { "Host", C.accent }, ready = { "Ready", C.hp }, not_yet = { "Not yet", C.amber }, dummy = { "Always ready", C.dim } }

local function refreshSeats(self, table)
  for i, row in ipairs(self.seats) do
    local seat = table and table.seats[i]
    row:SetShown(table ~= nil)
    if table then
      row.name = seat and seat.name
      local state = seat and STATE[seat.name == table.host and "host" or Tables.IsDummy(seat.name) and "dummy" or seat.num == "-" and "not_yet" or "ready"]
      local me = seat and ns.Session.SameName(seat.name, T().me)
      row.left:SetText(not seat and Style.Colored("Free seat", C.faint) or me and "You" or Tables.IsDummy(seat.name) and "Training " .. plain(seat.name) or named(seat.name))
      row.right:SetText(state and state[1] or "")
      local color = state and state[2] or C.dim
      row.right:SetTextColor(color[1], color[2], color[3])
      row.remove:SetShown(seat ~= nil and table.mine == true and not me and table.state == "open")
    end
  end
end

-- The buttons below: as many as there are now, side by side.
local function layButtons(self, ...)
  local key = tostring((select("#", ...)))
  if self.laid == key then return end
  self.laid = key
  local n = select("#", ...)
  local each = n > 0 and floor((self.w - 4 * (n - 1)) / n) or 0
  for _, b in ipairs({ self.dummy, self.options, self.leave }) do b:Hide() end
  for i = 1, n do
    local b = select(i, ...)
    b:SetSize(each, BUTTON_H)
    b:ClearAllPoints()
    b:SetPoint("BOTTOMLEFT", (i - 1) * (each + 4), 0)
    b:Show()
  end
end

function Group:Refresh()
  local table = T():Table()
  self.shown = table and {} or T():List()
  self.picked = not table and pick(self.shown) or nil
  local any = #self.shown > 0
  self.head:SetText((table and gameName(table) or any and "Tables in your group" or "How it works"):upper())
  self.line:SetShown(table ~= nil)
  if table then
    local words = Setup.Words(table.game)
    self.line:SetText(words and Style.Colored(words:sub(1, 1):upper() .. words:sub(2) .. ".", C.amber) or "With the usual options.")
  end
  self.about:SetShown(not table and not any)
  self.tables.frame:SetShown(any)
  self.tables:Refresh(#self.shown)
  self.open:SetShown(any)
  refreshSeats(self, table)
  self.leave.label:SetText(table and table.mine and "Close the table" or "Leave")
  if not table or T():Playing() then layButtons(self) -- a round is given up in its window, which asks
  elseif table.mine and table.state == "open" then layButtons(self, self.dummy, self.options, self.leave)
  else layButtons(self, self.leave) end
end
