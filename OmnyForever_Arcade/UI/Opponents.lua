-- Arcade: "Who plays?" in the view Challenge of the Module Tab: the group's members (ready
-- ones first) with what they are up to, and a box for any other name. A click chooses; the
-- big button says what comes of it.
local _, ns = ...

local Style, List, Avatar = ns.Style, ns.List, ns.Avatar
local C = Style.COLOR

local Opponents = {}
ns.Opponents = Opponents

local ROW_H, HEAD_H, BOX_H = 24, 22, 24
local LEVEL_AT = 100 -- px from the right edge: beside the longest status

-- What a status looks like, and where it stands in the list.
local STATUS = {
  ready = { "Ready", C.hp, 1 }, busy = { "Playing", C.amber, 2 }, asking = { "Asking...", C.dim, 2 },
  dnd = { "Do not disturb", C.dim, 2 }, version = { "Other version", C.low, 2 }, none = { "No Omny Arcade", C.faint, 3 },
}
Opponents.STATUS = STATUS

local function first(name) return name:match("^%S+") or name end

local OUTSIDER = {} -- the row of a chosen player who is no group member
local entries, statusOf = {}, {}

local function rank(entry)
  return entry == OUTSIDER and 0 or STATUS[statusOf[entry]][3]
end
local function before(a, b)
  local ra, rb = rank(a), rank(b)
  if ra ~= rb then return ra < rb end
  return ra > 0 and a.name < b.name
end

-- Fills entries: a chosen player from outside the group, the group.
local function gather(outside)
  local members, now = ns.App.Members(), ns.Game.Now()
  local n = outside and 1 or 0
  entries[1] = outside and OUTSIDER or nil
  for member in pairs(statusOf) do statusOf[member] = nil end
  for i, member in ipairs(members) do
    entries[n + i] = member
    statusOf[member] = ns.App.lobby:Status(member.name, now)
  end
  for i = #entries, n + #members + 1, -1 do entries[i] = nil end
  table.sort(entries, before)
  return #members
end

-- A box for a name; onName(text) with Enter, true when it was one. The caller places it and gives it a width.
function Opponents.Box(parent, hint, onName)
  local box = CreateFrame("EditBox", nil, parent)
  box:SetHeight(BOX_H)
  box:SetAutoFocus(false)
  box:SetFontObject(GameFontHighlightSmall)
  box:SetTextInsets(8, 8, 0, 0)
  box:SetMaxLetters(48)
  Style.Fill(box, C.bg)
  Style.Border(box, C.line)
  local placeholder = Style.Text(box, "GameFontDisableSmall", C.faint)
  placeholder:SetPoint("LEFT", 8, 0)
  placeholder:SetText(hint)
  box:SetScript("OnTextChanged", function(self) placeholder:SetShown((self:GetText() or "") == "") end)
  box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  box:SetScript("OnEnterPressed", function(self)
    if onName(self:GetText() or "") then self:SetText("") end
    self:ClearFocus()
  end)
  return box
end

function Opponents.New(parent)
  local frame = CreateFrame("Frame", nil, parent)
  local chosen, chosenMember -- App.Opponent()

  local head = Style.Heading(frame, "Who plays?")
  head:SetPoint("TOPLEFT", 0, -3)
  local ask = Style.Button(frame, "Refresh", 58, 16, function() ns.App.AskGroup() ns.Tab.Refresh() end)
  ask:SetPoint("TOPRIGHT")

  local list = List.New(frame, ROW_H, function(row, n)
    List.Choice(row, n)
    row.face = Avatar.New(row, 18)
    row.face:SetPoint("LEFT", 9, 0)
    row.level = Style.Text(row, "GameFontHighlightSmall", C.dim)
    row.level:SetPoint("RIGHT", -LEVEL_AT, 0)
    row.left:ClearAllPoints()
    row.left:SetPoint("LEFT", 34, 0)
    row.left:SetPoint("RIGHT", -LEVEL_AT - 26, 0)
    row:SetScript("OnClick", function(self)
      local entry = entries[self.index]
      if entry and entry ~= OUTSIDER then ns.App.ChooseOpponent(entry.name) end
    end)
  end, function(row, i)
    local entry = entries[i]
    local who = Avatar.Of(entry == OUTSIDER and chosen or entry.name, entry.class)
    local room = (row.width or 0) - 34 - LEVEL_AT - 26
    row.face:Set(who)
    row.level:SetText(who.level and (who.guess and "~" or "") .. who.level or "")
    if entry == OUTSIDER then
      Avatar.Fit(row.left, chosen, first(chosen), room)
      row:SetRight("Not in your group", C.dim)
      row:SetChosen(true)
    else
      local status = STATUS[statusOf[entry]]
      local name = Style.Short(entry.name)
      Avatar.Fit(row.left, Style.PlayerName(name, entry.class), Style.PlayerName(first(name), entry.class), room)
      row:SetRight(status[1], status[2])
      row:SetChosen(entry == chosenMember)
    end
  end)
  list.frame:SetPoint("TOPLEFT", 0, -HEAD_H)
  local alone = Style.Text(list.frame, "GameFontDisableSmall", C.faint)
  alone:SetJustifyH("LEFT")
  alone:SetText("Join a party or raid to see players here.")

  local box = Opponents.Box(frame, "Somebody else: name, then Enter", function(name)
    if not ns.App.ChooseOpponent(name) then return false end
    list.first = 0
    list:Refresh(list.count)
    return true
  end)
  box:SetPoint("BOTTOMLEFT")
  box:SetPoint("BOTTOMRIGHT")
  frame.box, frame.list = box, list

  function frame:Refresh()
    chosen, chosenMember = ns.App.Opponent()
    local outside = chosen ~= nil and chosenMember == nil
    local members = gather(outside)
    list:Refresh(#entries)
    alone:SetShown(members == 0 and list.fits > #entries)
    if self.aloneBelow ~= #entries then
      self.aloneBelow = #entries
      alone:ClearAllPoints()
      alone:SetPoint("TOPLEFT", 9, -#entries * ROW_H - 7)
    end
  end

  function frame:Resize(width, height)
    self:SetSize(width, height)
    list:Resize(width, height - HEAD_H - BOX_H - 5)
    alone:SetWidth(width - 18)
  end
  return frame
end
