-- Arcade: "Who plays?" in the Module Tab: the Training Dummy, then the group's
-- members (ready ones first) with what they are up to, and a box for any other
-- name. A click chooses; the big button of the Play view says what comes of it.
local _, ns = ...

local Style, List = ns.Style, ns.List
local C = Style.COLOR

local Opponents = {}
ns.Opponents = Opponents

local ROW_H, HEAD_H, BOX_H = 24, 22, 24

-- What a status looks like, and where it stands in the list.
local STATUS = {
  ready = { "Ready", C.hp, 1 }, busy = { "Playing", C.amber, 2 }, asking = { "Asking...", C.dim, 2 },
  dnd = { "Do not disturb", C.dim, 2 }, version = { "Other version", C.low, 2 }, none = { "No Omny Arcade", C.faint, 3 },
}
Opponents.STATUS = STATUS

local DUMMY, OUTSIDER = {}, {} -- the rows that are no group members
local entries, statusOf = {}, {}

local function rank(entry)
  return entry == DUMMY and -1 or entry == OUTSIDER and 0 or STATUS[statusOf[entry]][3]
end
local function before(a, b)
  local ra, rb = rank(a), rank(b)
  if ra ~= rb then return ra < rb end
  return ra > 0 and a.name < b.name
end

-- Fills entries: the Dummy, a chosen player from outside the group, the group.
local function gather(outside)
  local members, now = ns.App.Members(), ns.Game.Now()
  local n = outside and 2 or 1
  entries[1], entries[2] = DUMMY, outside and OUTSIDER or nil
  for member in pairs(statusOf) do statusOf[member] = nil end
  for i, member in ipairs(members) do
    entries[n + i] = member
    statusOf[member] = ns.App.lobby:Status(member.name, now)
  end
  for i = #entries, n + #members + 1, -1 do entries[i] = nil end
  table.sort(entries, before)
  return #members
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
    row:SetScript("OnClick", function(self)
      local entry = entries[self.index]
      if entry == DUMMY then ns.App.ChooseOpponent(nil)
      elseif entry and entry ~= OUTSIDER then ns.App.ChooseOpponent(entry.name) end
    end)
  end, function(row, i)
    local entry = entries[i]
    if entry == DUMMY then
      row.left:SetText("Training Dummy")
      row:SetRight("Always ready", C.dim)
      row:SetChosen(chosen == nil)
    elseif entry == OUTSIDER then
      row.left:SetText(chosen)
      row:SetRight("Not in your group", C.dim)
      row:SetChosen(true)
    else
      local status = STATUS[statusOf[entry]]
      row.left:SetText(Style.PlayerName(Style.Short(entry.name), entry.class))
      row:SetRight(status[1], status[2])
      row:SetChosen(entry == chosenMember)
    end
  end)
  list.frame:SetPoint("TOPLEFT", 0, -HEAD_H)
  local alone = Style.Text(list.frame, "GameFontDisableSmall", C.faint)
  alone:SetJustifyH("LEFT")
  alone:SetText("Join a party or raid to see players here.")

  local box = CreateFrame("EditBox", nil, frame)
  box:SetHeight(BOX_H)
  box:SetPoint("BOTTOMLEFT")
  box:SetPoint("BOTTOMRIGHT")
  box:SetAutoFocus(false)
  box:SetFontObject(GameFontHighlightSmall)
  box:SetTextInsets(8, 8, 0, 0)
  box:SetMaxLetters(48)
  Style.Fill(box, C.bg)
  Style.Border(box, C.line)
  local placeholder = Style.Text(box, "GameFontDisableSmall", C.faint)
  placeholder:SetPoint("LEFT", 8, 0)
  placeholder:SetText("Somebody else: name, then Enter")
  box:SetScript("OnTextChanged", function(self) placeholder:SetShown((self:GetText() or "") == "") end)
  box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  box:SetScript("OnEnterPressed", function(self)
    if ns.App.ChooseOpponent(self:GetText()) then
      self:SetText("")
      list.first = 0
      list:Refresh(list.count)
    end
    self:ClearFocus()
  end)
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
