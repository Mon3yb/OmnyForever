-- NeedyGreedy: the logged-in character ("You") and another player side by
-- side over their Shared Drops (Core/Together.lua). It takes the place of the
-- Stats' table (UI/StatsView.lua opens it with a click on a row) until Back.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local CompareView = {}
ns.CompareView = CompareView

local ROW_H, ROWS_TOP = 18, 56
-- The columns: the label, then You and the other player right-aligned, then the ties.
local YOU_X, OTHER_X, NUMBER_W, NOTE_X = 170, 270, 90, 380
local LABELS = { "Higher Roll (same Pick)", "Got the Drop", "Ø Roll in those" }

local view

local function text(font, color, x, y, justify, width)
  local fs = Style.Text(view, font, color)
  fs:SetPoint("TOPLEFT", x, -y)
  fs:SetJustifyH(justify or "LEFT")
  fs:SetWordWrap(false)
  if width then fs:SetWidth(width) end
  return fs
end

-- "1 day", "6 days".
local function counted(n, one, many)
  return n .. " " .. (n == 1 and one or many)
end

-- Builds the view, hidden, into a frame of `parent`, `top` below its top edge
-- and as wide as it; back(): a click on Back. Returns that frame.
function CompareView.Build(parent, top, back)
  view = CreateFrame("Frame", nil, parent)
  view:SetPoint("TOPLEFT", 0, -top)
  view:SetPoint("BOTTOMRIGHT")
  view.back = Style.Button(view, "< Back", 60, 20, back)
  view.back:SetPoint("TOPLEFT", 0, 0)
  view.title = Style.Text(view, "GameFontNormal", C.text)
  view.title:SetPoint("LEFT", view.back, "RIGHT", 12, 0)
  view.together = Style.Text(view, "GameFontHighlightSmall", C.dim)
  view.together:SetPoint("TOPRIGHT", -4, -4)
  view.you = text("GameFontNormalSmall", C.dim, YOU_X, ROWS_TOP - 20, "RIGHT", NUMBER_W)
  view.you:SetText("You")
  view.other = text("GameFontNormalSmall", C.dim, OTHER_X, ROWS_TOP - 20, "RIGHT", NUMBER_W)
  local rule = Style.Rect(view, C.line, "BORDER")
  rule:SetPoint("TOPLEFT", 0, -(ROWS_TOP - 4))
  rule:SetPoint("TOPRIGHT", 0, -(ROWS_TOP - 4))
  rule:SetHeight(1)
  view.rows = {}
  for i, label in ipairs(LABELS) do
    local y = ROWS_TOP + (i - 1) * ROW_H
    text("GameFontHighlightSmall", C.dim, 4, y):SetText(label)
    view.rows[i] = {
      you = text("GameFontHighlightSmall", C.text, YOU_X, y, "RIGHT", NUMBER_W),
      other = text("GameFontHighlightSmall", C.text, OTHER_X, y, "RIGHT", NUMBER_W),
    }
  end
  view.ties = text("GameFontHighlightSmall", C.dim, NOTE_X, ROWS_TOP)
  view.need = text("GameFontHighlightSmall", C.dim, 4, ROWS_TOP + #LABELS * ROW_H + 8)
  view:Hide()
  return view
end

-- Shows c (Together.Compare's) for the player `name` of `class`; the numbers
-- grey while there are few Rolls for the same Pick.
function CompareView.Fill(c, name, class)
  local Stats = ns.Stats
  local first = name:match("^%S+") or name
  view.title:SetText("You and " .. Style.PlayerName(name, class))
  view.other:SetText(Style.PlayerName(first, class))
  view.together:SetText(counted(c.days, "day", "days") .. " · " .. counted(c.kills, "kill", "kills") .. " · "
    .. counted(c.shared, "Shared Drop", "Shared Drops"))
  local few = Stats.IsFewRolls(c.samePick)
  local function number(v) return few and Style.Colored(tostring(v), C.faint) or tostring(v) end
  local function row(i, you, other)
    view.rows[i].you:SetText(number(you))
    view.rows[i].other:SetText(number(other))
  end
  row(1, c.you.higher, c.other.higher)
  row(2, c.you.wins, c.other.wins)
  row(3, Stats.RollText(c.you.averageRoll), Stats.RollText(c.other.averageRoll))
  view.ties:SetText(number(counted(c.ties, "tie", "ties")))
  local need = "Both rolled Need: " .. counted(c.bothNeed, "time", "times")
  if Stats.IsFewRolls(c.bothNeed) then
    need = need .. " (too few to compare)"
  else
    need = need .. ", you won " .. c.you.needWins .. ", " .. first .. " won " .. c.other.needWins
  end
  view.need:SetText(need)
end
