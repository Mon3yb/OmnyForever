-- Arcade: the tab Players of the game night's window (UI/NightWindow.lua). Left who is here, with what the host may do
-- about it, and who may come; right everybody one could invite (App.People): the group, friends, recent players, on
-- request the guild, and whoever is typed into the box. The host invites, everybody else only looks.
--   NightPlayers.Build(parent) -> its frame;  NightPlayers.Resize(w, h, small);  NightPlayers.Refresh(T);  NightPlayers.Clear()
local _, ns = ...

local Style, Tables, Parts = ns.Style, ns.Tables, ns.NightParts
local C = Style.COLOR
local floor = math.floor

local Players = {}
ns.NightPlayers = Players

local INSET, GAP, ROW_H, FACE = 12, 10, 42, 28
local HEAD_Y, LIST_Y = 14, 38

local view, here, there
local folded = { recent = true, guild = true }

local function App() return ns.App end
local function same(a, b) return ns.Session.SameName(a, b) end
local named, first, ink = Parts.Named, Parts.First, Parts.Ink
local function refresh() ns.NightWindow.Refresh() end

-- A face with a name and what there is to say about it; buttons stand to its right.
local function person(row)
  row.face = ns.Avatar.New(row, FACE)
  row.face:SetPoint("LEFT", 0, 0)
  row.who = Parts.Line(row, "GameFontHighlight")
  row.who:SetPoint("BOTTOMLEFT", row, "LEFT", FACE + 8, 1)
  row.word = Parts.Line(row)
  row.word:SetPoint("TOPLEFT", row, "LEFT", FACE + 8, -3)
  local rule = Style.Rect(row, C.line, "BORDER")
  rule:SetHeight(1)
  rule:SetPoint("BOTTOMLEFT")
  rule:SetPoint("BOTTOMRIGHT")
  row:SetScript("OnEnter", function(self) if self.item then ns.Avatar.Tooltip(self, self.item.name, self.item.class) end end)
  row:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function showPerson(row, item, room)
  row.face:SetPlayer(item.name, item.class)
  room = room - FACE - 14
  ns.Avatar.Fit(row.who, named(item.name, false, item.class), named(item.name, true, item.class), room)
  row.who:SetWidth(room)
  row.word:SetWidth(room)
  row.word:SetText(item.word)
end

-- Who is here ----------------------------------------------------------------------------------------------------------

local function addDummy()
  App().tables:AddDummy()
  refresh()
end

local HERE = {
  person = {
    build = function(row)
      person(row)
      row.kick = Style.Button(row, "x", 24, 22, function()
        local name = row.item.name
        if Tables.IsDummy(name) or Parts.Sure("kick " .. name) then App().tables:Remove(name) end
        refresh()
      end)
      row.kick:SetPoint("RIGHT", 0, 0)
      row.host = Style.Button(row, "Make host", 72, 22, function()
        if Parts.Sure("host " .. row.item.name) then App().tables:MakeHost(row.item.name) end
        refresh()
      end)
      row.host:SetPoint("RIGHT", row.kick, "LEFT", -4, 0)
    end,
    show = function(row, item, width)
      local dummy, kick = Tables.IsDummy(item.name), Parts.IsSure("kick " .. item.name)
      row.kick:SetShown(item.may)
      row.kick:SetSize(kick and 48 or 24, 22)
      row.kick.label:SetText(kick and "Sure?" or "x")
      row.host:SetShown(item.may and not dummy)
      row.host.label:SetText(Parts.IsSure("host " .. item.name) and "Sure?" or "Make host")
      showPerson(row, item, width - (not item.may and 0 or dummy and 28 or 104) - (kick and 24 or 0))
    end,
  },
  dummy = {
    build = function(row)
      row.button = Style.Button(row, "Add a dummy", 10, 24, addDummy)
      row.button:SetPoint("TOPLEFT", 0, -10)
    end,
    show = function(row, _, width) row.button:SetSize(width, 24) end,
  },
  access = {
    build = function(row)
      row.name = Style.Text(row, "GameFontHighlightSmall", C.dim)
      row.name:SetPoint("TOPLEFT", 0, -10)
      row.name:SetText("Who may come")
      row.choices = {}
      for i, def in ipairs({ { "g", "Group and friends" }, { "i", "Only invited" } }) do
        local b = Style.Button(row, def[2], 10, 24, function()
          App().SetNightAccess(def[1])
          refresh()
        end)
        b.key = def[1]
        b.on = Style.Rect(b, { C.accent[1], C.accent[2], C.accent[3], 0.28 }, "ARTWORK")
        b.on:SetAllPoints()
        row.choices[i] = b
      end
    end,
    show = function(row, item, width)
      local each = floor((width - 4) / 2)
      for i, b in ipairs(row.choices) do
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", (i - 1) * (each + 4), -26)
        b:SetSize(each, 24)
        b.on:SetShown(b.key == item.access)
        ink(b.label, b.key == item.access and C.text or C.dim)
      end
    end,
  },
}

local function refreshHere(T)
  local items, plays = {}, App().tables:Lineup(T)
  for _, seat in ipairs(T.seats) do
    if not seat.left then
      local word, color = Parts.Doing(T, seat, T.key and plays)
      items[#items + 1] = { kind = "person", h = ROW_H, name = seat.name, may = T.mine and T.state ~= "call" and not same(seat.name, App().me),
        word = (same(seat.name, T.host) and "Host  ·  " or "") .. Style.Colored(word, color) }
    end
  end
  here.count:SetText(#items .. ", room for " .. Tables.SEATS)
  if T.mine then
    if #T.seats < Tables.SEATS and T.state ~= "call" then items[#items + 1] = { kind = "dummy", h = 40 } end
    items[#items + 1] = { kind = "access", h = 56, access = T.access }
  end
  here.stack:Set(items)
end

-- Who could be ------------------------------------------------------------------------------------------------------------

local STATUS = { ready = { "Has Omny Arcade", C.text, 3 }, busy = { "Playing something else", C.amber, 3 }, dnd = { "Do not disturb", C.dim, 4 },
  asking = { "Asking...", C.dim, 5 }, version = { "Another Arcade version", C.low, 6 } }
local SENT = { sent = { "Inviting...", C.dim }, there = { "Invited, no answer yet", C.amber }, no = { "Said no", C.low }, dnd = { "Do not disturb", C.dim },
  quiet = { "No reply yet", C.dim } }
local PARTS = { { "group", "Your group" }, { "friend", "Friends" }, { "recent", "Recent players" }, { "guild", "Guild" } }
local LABEL = { invite = "Invite", again = "Again", undo = "Cancel" }

-- The word below a name, its colour, its place in the part, and what the button does: "invite", "again", "undo", nil:
-- there is none.
local function describe(p, T, nights)
  for _, night in ipairs(nights) do
    if night ~= T and Tables.SeatOf(night, p.name) then return "In " .. first(night.host) .. "'s game night", C.accent, 2 end
  end
  local free = T.mine and not App().NightFull(T) and "invite" or nil
  local sent = T.mine and App().invites:To(p.name)
  if sent then
    local def = SENT[sent.state]
    local offline = (sent.state == "sent" or sent.state == "quiet") and ns.Comm.line:State(p.name) == "offline"
    local waits = sent.state == "sent" or sent.state == "there"
    return offline and "Offline, hears of it later" or def[1], offline and C.dim or def[2], 2, waits and "undo" or free and "again"
  end
  if p.unreachable then return ns.Names.Words().unreachable, C.faint, 8 end
  if App().CanInvite(p.version) == false then return "Has " .. p.version .. ", needs " .. App().INVITES_NEED, C.low, 6 end
  if p.online == false then return "Offline", C.faint, 7 end
  local def = STATUS[p.status]
  if def then return def[1], def[2], def[3], p.status ~= "version" and free or nil end
  if p.typed and not ns.Names.Whisperable(p.name) and (not ns.Names.realms or App().Unreachable(p.name)) then return ns.Names.Words().half, C.dim, 1 end
  return p.version and "Had Omny Arcade" or p.status == "silent" and "No answer" or p.from == "group" and "No Omny Arcade seen" or "Not known if they have it", C.faint, p.version and 4 or 5, free
end

local function searched() return ((there.box:GetText() or ""):match("^%s*(.-)%s*$")):lower() end

local function gather(T)
  local items, nights, search, known = {}, App().tables:List(), searched(), false
  local typed = App().ProperName(search)
  local whole = ns.Names.LooksWhole(search)
  for _, part in ipairs(PARTS) do
    local list, free = {}, {}
    for _, p in ipairs(App().People()) do
      known = known or p.name:lower() == typed:lower()
      if p.from == part[1] and not Tables.SeatOf(T, p.name) and (search == "" or (whole and p.name or Style.Short(p.name)):lower():find(search, 1, true)) then
        local e = { kind = "person", h = ROW_H, name = p.name, class = p.class, at = #list }
        e.word, e.color, e.rank, e.act = describe(p, T, nights)
        if e.act == "invite" and p.status ~= "dnd" then free[#free + 1] = p.name end
        list[#list + 1] = e
      end
    end
    table.sort(list, function(a, b)
      if a.rank ~= b.rank then return a.rank < b.rank end
      return a.at < b.at
    end)
    if list[1] then
      local folds = part[1] == "recent" or part[1] == "guild"
      local shut = folds and folded[part[1]] and search == ""
      items[#items + 1] = { kind = "head", h = 30, text = part[2] .. (folds and "  ·  " .. #list or ""), key = folds and part[1] or nil, shut = shut,
        all = part[1] == "group" and #free > 1 and free or nil }
      if not shut then for _, e in ipairs(list) do items[#items + 1] = e end end
    end
  end
  if search ~= "" and not known and (whole or not items[1]) and ns.Protocol.IsName(typed) and not same(typed, App().me) and not Tables.SeatOf(T, typed) and T.mine then
    local e = { kind = "person", h = ROW_H, name = typed }
    e.word, e.color, e.rank, e.act = describe({ name = typed, typed = true, status = App().lobby:StatusOf(typed, ns.Game.Now()), version = App().lobby:Known(typed) }, T, nights)
    table.insert(items, 1, e)
  end
  return items
end

-- Enter in the box invites: the only one who is left in the list, or the name as it is typed.
local function typedIn(text)
  local T, only, n = App().tables:Table(), nil, 0
  for _, e in ipairs(T and gather(T) or {}) do if e.act == "invite" or e.act == "again" then only, n = e, n + 1 end end
  return text:match("%S") ~= nil and App().Invite(n == 1 and only.name or text)
end

local THERE = {
  head = {
    build = function(row)
      row.text = Style.Text(row, "GameFontHighlightSmall", C.dim)
      row.text:SetPoint("BOTTOMLEFT", 0, 7)
      row.all = Style.Button(row, "", 82, 22, function()
        for _, name in ipairs(row.item.all or {}) do if not App().NightFull(App().tables:Table()) then App().Invite(name) end end
        refresh()
      end)
      row.all:SetPoint("BOTTOMRIGHT", 0, 3)
      row:SetScript("OnClick", function(self)
        local key = self.item and self.item.key
        if not key or searched() ~= "" then return end
        folded[key] = not folded[key]
        refresh()
      end)
    end,
    show = function(row, item)
      row.text:SetText((item.key and (item.shut and "+  " or "-  ") or "") .. item.text)
      row:EnableMouse(item.key ~= nil)
      row.all:SetShown(item.all ~= nil)
      row.all.label:SetText("Invite all " .. (item.all and #item.all or 0))
    end,
  },
  person = {
    build = function(row)
      person(row)
      row.act = Style.Button(row, "", 58, 22, function()
        local e = row.item
        if e.act == "undo" then App().Uninvite(e.name)
        elseif e.act and App().Invite(e.name) and searched() ~= "" then there.box:SetText("") end
        refresh()
      end)
      row.act:SetPoint("RIGHT", 0, 0)
    end,
    show = function(row, item, width)
      row.act:SetShown(item.act ~= nil)
      row.act.label:SetText(LABEL[item.act] or "")
      showPerson(row, item, width - (item.act and 64 or 0))
      ink(row.word, item.color)
    end,
  },
}

local function newSide(kinds, title)
  local f = Parts.Panel(view)
  local side = { frame = f, stack = Parts.Stack(f, kinds) }
  side.stack.frame:SetPoint("TOPLEFT", INSET, -LIST_Y)
  side.title = Style.Text(f, "GameFontHighlightSmall", C.dim)
  side.title:SetPoint("TOPLEFT", INSET, -HEAD_Y)
  side.title:SetText(title)
  return side
end

function Players.Build(parent)
  view = CreateFrame("Frame", nil, parent)
  here, there = newSide(HERE, "At the table"), newSide(THERE, "Invite")
  here.count = Style.Text(here.frame, "GameFontHighlightSmall", C.dim)
  here.count:SetPoint("TOPRIGHT", -INSET, -HEAD_Y)
  there.box = ns.Opponents.Box(there.frame, "Search or type a full name", typedIn)
  there.box:SetPoint("TOPRIGHT", -INSET, -8)
  there.none = Style.Text(there.frame, "GameFontHighlightSmall", C.dim)
  there.none:SetPoint("TOPLEFT", INSET, -LIST_Y - 10)
  there.none:SetJustifyH("LEFT")
  there.none:SetSpacing(3)
  Players.here, Players.there = here, there
  return view
end

function Players.Resize(w, h, small)
  view:SetSize(w, h)
  local leftW = floor((w - GAP) * (small and 0.46 or 0.445))
  local rightW = w - GAP - leftW
  here.frame:SetPoint("TOPLEFT")
  here.frame:SetSize(leftW, h)
  here.stack:Resize(leftW - 2 * INSET, h - LIST_Y - 8)
  there.frame:SetPoint("TOPRIGHT")
  there.frame:SetSize(rightW, h)
  there.stack:Resize(rightW - 2 * INSET, h - LIST_Y - 8)
  there.none:SetWidth(rightW - 2 * INSET)
  there.box:SetWidth(floor((rightW - 2 * INSET) * (small and 0.76 or 0.6)))
end

function Players.Refresh(T)
  refreshHere(T)
  there.title:SetText(T.mine and "Invite" or first(T.host) .. " invites the players")
  there.box:SetShown(T.mine)
  local items = gather(T)
  there.none:SetShown(#items == 0)
  there.none:SetText(searched() ~= "" and "Nobody by that name here. " .. ns.Names.Words().typeWhole
    or "Nobody here yet. Your group, friends who are online and those you have played with show up here.")
  there.stack:Set(items)
end

function Players.Clear() if there then there.box:SetText("") end end
