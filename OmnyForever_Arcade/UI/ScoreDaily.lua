-- Arcade: the page of the Daily in the Scores view: the days on the left, the results of the chosen
-- one, and everybody's dailies all in all. What others did shows only once I have solved that day's.
local _, ns = ...

local Style, List, Others, ScoreTable = ns.Style, ns.List, ns.Others, ns.ScoreTable
local C = Style.COLOR
local Par, Clock = ScoreTable.Par, ScoreTable.Clock

local DailyPage = {}
ns.ScoreDaily = DailyPage

local DAYS_W = 150

local frame, boxes, days, results, all, hidden, play
local chosen -- the number of a day that is not today, nil: today
local today, mine = 1, {} -- its number; my results by number

local function parOf(number) return (select(2, ns.Deals.Daily(number))) end

local function column(head, key, share, up, write, color)
  return { title = head, share = share, up = up, get = function(item) return item[key] end, text = function(item) return write(item[key]) end, color = color }
end
local DAY = {
  { title = "", share = 6, text = function(item) return item.place .. "." end, color = function() return C.dim end },
  ScoreTable.NameColumn(26), column("Moves", "moves", 11, true, tostring),
  column("To par", "diff", 11, true, Par, function(item) return item.diff <= 0 and C.hp or C.dim end), column("Time", "secs", 11, true, Clock),
}
local ALL = {
  ScoreTable.NameColumn(28), column("Solved", "solved", 11, false, tostring), column("Average", "average", 12, true, function(n) return Par(n, true) end),
  column("Best", "best", 9, true, Par), column("Best time", "secs", 14, true, Clock), ScoreTable.HeardColumn(13),
}

function DailyPage.Build(parent)
  frame = CreateFrame("Frame", nil, parent)
  local title, line = ScoreTable.Title(frame)
  title:SetText("Daily Solitaire")
  line:SetText("One deal a day, the same for everyone. Par is a good solution, fewer moves are better. The last " .. ns.Book.KEEP .. " days.")
  boxes = ScoreTable.Boxes.New(frame)
  boxes.frame:SetPoint("TOPLEFT", 0, -ScoreTable.TOP)
  local daysHead = Style.Heading(frame, "Day")
  daysHead:SetTextColor(C.accent[1], C.accent[2], C.accent[3])
  daysHead:SetPoint("TOPLEFT", 0, -ScoreTable.BODY)
  days = List.New(frame, ScoreTable.ROW_H, function(row, n)
    List.Choice(row, n)
    row:SetScript("OnClick", function(self)
      chosen = self.index > 1 and today - self.index + 1 or nil
      ns.Scores.Refresh()
    end)
  end, function(row, i)
    local number = today - i + 1
    local r = mine[number]
    row.left:SetText(i == 1 and "Today, #" .. number or i == 2 and "Yesterday, #" .. number or "Daily #" .. number)
    row:SetRight(r and Par(r.moves - parOf(number)) or "-", r and C.text or C.faint)
    row:SetChosen(number == (chosen or today))
  end)
  days.frame:SetPoint("TOPLEFT", 0, -ScoreTable.BODY - ScoreTable.TITLE_H)
  local function player(item) ns.Scores.ShowPlayer(item.name) end
  results = ScoreTable.Part(frame, "", player)
  results.table:SetColumns(DAY, 3)
  all = ScoreTable.Part(frame, "All in all", player)
  all.table:SetColumns(ALL, 2)
  hidden = Style.Text(frame, "GameFontHighlightSmall", C.dim)
  hidden:SetPoint("TOPLEFT", results.table.frame, "TOPLEFT", 0, -6)
  hidden:SetJustifyH("LEFT")
  hidden:SetSpacing(4)
  play = Style.Button(frame, "Play today's deal", 130, 24, function() ns.SolitaireWindow.Show("daily") end)
  play:SetPoint("TOPLEFT", hidden, "BOTTOMLEFT", 0, -8)
  return frame
end

local function refreshDay(number, everybody)
  local par = parOf(number)
  results.head:SetText(((number == today and "Today, daily #" or "Daily #") .. number .. "  ·  par " .. par):upper())
  local list, others = Others.DailyRows(everybody, number)
  local rows = {}
  for i, r in ipairs(list) do
    local item = ScoreTable.Item(r.player)
    item.place, item.moves, item.secs, item.diff = r.place, r.moves, r.secs, r.moves - par
    rows[i] = item
  end
  results.table.frame:SetShown(#rows > 0)
  results.table:Show(rows)
  hidden:SetShown(#rows == 0)
  play:SetShown(#rows == 0 and number == today)
  hidden:SetText((number == today and "Solve today's deal, and you see here how the others did."
    or "You did not solve this one, so the results of the others stay hidden.")
    .. (others == 0 and "" or others == 1 and "\nOne other player has solved it." or "\n" .. others .. " other players have solved it."))
end

function DailyPage.Refresh(_, everybody)
  local scores = everybody[1].scores
  today, mine = ns.Play.Today(), scores.dailies
  if chosen and (chosen >= today or chosen <= today - ns.Book.KEEP) then chosen = nil end
  local t = scores.daily
  boxes:Show({ { t and tostring(t.solved) or "-", "Solved" }, { t and Par((t.moves - t.par) / t.solved, true) or "-", "Average to par" },
    { t and Par(t.best) or "-", "Best to par" }, { t and Clock(t.secs) or "-", "Best time" } })
  days:Refresh(math.min(today, ns.Book.KEEP))
  refreshDay(chosen or today, everybody)

  local totals = {}
  for _, player in ipairs(everybody) do
    local d = player.scores and (player.scores.daily or Others.DailyTotals(player.scores.dailies))
    if d then
      local item = ScoreTable.Item(player)
      item.solved, item.average, item.best, item.secs = d.solved, (d.moves - d.par) / d.solved, d.best, d.secs
      totals[#totals + 1] = item
    end
  end
  all:SetShown(#totals > 0)
  all.table:Show(totals)
end

function DailyPage.Resize(width, height)
  frame:SetSize(width, height)
  boxes:Resize(width)
  local x, room = DAYS_W + 2 * ScoreTable.GAP, height - ScoreTable.BODY
  days:Resize(DAYS_W, room - ScoreTable.TITLE_H)
  ScoreTable.Pair(results, all, x, ScoreTable.BODY, width - x, room, width >= ScoreTable.WIDE, 0.48)
  hidden:SetWidth(results.table.width)
end
