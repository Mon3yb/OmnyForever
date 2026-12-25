-- Arcade: what the Solitaire window shows of a race beside the cards: the rail under the
-- title bar (left mine, right the opponent's, cards home and below it cards turned up as
-- bars growing towards the clock) and the result in plain words. Reads the Session and
-- its run (Core/Race.lua), changes nothing.
--   local rail = Rail.New(parent)   Rail.HEIGHT high
--   rail:Resize(w), rail:Refresh(session)
--   Rail.Name(session)              the opponent
--   Rail.Result(session)            title, colour, text; once the race is over
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local Rail = { HEIGHT = 48 }
Rail.__index = Rail
ns.SolitaireRail = Rail

local PAD, MIDDLE = 12, 104
local ME = { 0.471, 0.875, 0.663 } -- mine mint, theirs violet
local DOWN = 21 -- cards face down in a new deal

local TWO_LINES, SHORT = 350, 260 -- a lane narrower than this has the count below the name; and in short words

local STATE = { done = "stopped", solved = "solved it", gaveup = "gave up", time = "time up" }

local function text(count, short)
  return count.home .. " home" .. (short and " · " .. count.down .. " down" or ", " .. count.down .. " face down")
end

function Rail.Name(session)
  if session.opponent == ns.Practice.BOT then return "Training Dummy" end
  return Style.Short(session.opponent)
end

function Rail.New(parent)
  local f = CreateFrame("Frame", nil, parent)
  Style.Fill(f, { 0.075, 0.094, 0.153, 1 })
  local self = setmetatable({ frame = f }, Rail)
  self.clock = Style.Text(f, "GameFontNormalLarge", C.text)
  self.clock:SetPoint("CENTER", 0, 6)
  self.sub = Style.Text(f, "GameFontHighlightSmall", C.dim)
  self.sub:SetPoint("CENTER", 0, -12)
  self.sub:SetText("left")
  self.lanes = {}
  for i, side in ipairs({ "LEFT", "RIGHT" }) do
    local color = i == 1 and ME or C.accent
    local lane = { side = side, bars = {} }
    lane.name = Style.Text(f, "GameFontHighlight", color)
    lane.count = Style.Text(f, "GameFontHighlightSmall", C.text)
    lane.name:SetJustifyH(side)
    lane.name:SetWordWrap(false)
    lane.face = ns.Avatar.New(f, 18)
    for j = 1, 2 do
      local bar = { track = Style.Rect(f, { 0.188, 0.220, 0.282, 1 }, "BORDER"), fill = Style.Rect(f, color, "ARTWORK") }
      if j == 2 then bar.fill:SetVertexColor(color[1], color[2], color[3], 0.55) end
      lane.bars[j] = bar
    end
    self.lanes[i] = lane
  end
  return self
end

function Rail:Resize(w)
  self.frame:SetSize(w, Rail.HEIGHT)
  local width = math.floor((w - MIDDLE) / 2) - PAD
  local below = width < TWO_LINES
  self.width, self.short = width, width < SHORT
  for i, lane in ipairs(self.lanes) do
    local sign = i == 1 and 1 or -1
    local outer, inner = "TOP" .. lane.side, "TOP" .. (i == 1 and "RIGHT" or "LEFT")
    lane.name:ClearAllPoints()
    lane.face:ClearAllPoints()
    lane.face:SetPoint(outer, sign * PAD, below and -1 or -5)
    lane.name:SetPoint(outer, sign * (PAD + 23), below and -4 or -7)
    lane.name:SetWidth((below and width or width - 180) - 23)
    lane.count:ClearAllPoints()
    if below then lane.count:SetPoint(outer, sign * PAD, -19)
    else lane.count:SetPoint(inner, self.frame, outer, sign * (PAD + width), -9) end
    for j, bar in ipairs(lane.bars) do
      local y, h = j == 1 and (below and -32 or -26) or (below and -41 or -38), j == 1 and (below and 7 or 9) or (below and 3 or 4)
      for _, t in pairs(bar) do
        t:ClearAllPoints()
        t:SetPoint(outer, sign * PAD, y)
        t:SetHeight(h)
      end
      bar.track:SetWidth(width)
    end
  end
  if self.session then self:Refresh(self.session) end
end

local function fill(self, bar, share)
  bar.fill:SetShown(share > 0)
  bar.fill:SetWidth(math.max(1, math.floor(self.width * math.min(1, share) + 0.5)))
end

function Rail:Refresh(session)
  self.session = session
  local race = session.race
  local counts = race and { race.mine, race.theirs } or {}
  for i, lane in ipairs(self.lanes) do
    local count = counts[i] or { home = 0, down = DOWN }
    local state = STATE[count.ended]
    lane.name:SetText(i == 1 and "You" or Rail.Name(session))
    lane.face:SetPlayer(i == 1 and ns.App.me or session.opponent)
    lane.count:SetText((state and state .. " · " or "") .. text(count, self.short))
    fill(self, lane.bars[1], count.home / 52)
    fill(self, lane.bars[2], (DOWN - count.down) / DOWN)
  end
  self:Tick(session)
end

-- The clock alone (called several times a second).
function Rail:Tick(session)
  local race = session.race
  local left = race and math.ceil(race:Left()) or ns.Race.LIMIT
  if race and session.phase ~= "race" then left = math.ceil(race.limit - (race.mine.time or 0)) end
  if left == self.left then return end
  self.left = left
  local color = left < 60 and C.low or C.text
  self.clock:SetText(ns.SolitaireWindow.Clock(left))
  self.clock:SetTextColor(color[1], color[2], color[3])
end

-- The result ------------------------------------------------------------------------------------

local CALLED_OFF = {
  surrender = "given up before the start.", closed = "given up before the start.", left = "a player left the game.",
  desync = "you did not have the same deal.", cheat = "the moves sent did not solve the deal.",
  noresponse = "no word from the other player for a minute.",
  unconfirmed = "the result could not be confirmed.", late = "the answer to the Challenge came too late.",
}

-- Why it ended, from how each of us did (their Finals, Core/Race.lua), so it always fits the counts shown.
local function reason(mine, theirs, them)
  local function clock(secs) return ns.SolitaireWindow.Clock(secs) end
  local function both(ended) return mine.ended == ended and theirs.ended == ended end
  if both("gaveup") then return "You both gave up." end
  if theirs.ended == "gaveup" then return them .. " gave up." end
  if mine.ended == "gaveup" then return "You gave up." end
  if both("solved") then
    if mine.time == theirs.time then return "Both solved it in " .. clock(mine.time) .. "." end
    return string.format("You solved it in %s, %s in %s.", clock(mine.time), them, clock(theirs.time))
  end
  if mine.ended == "solved" then return "You solved it in " .. clock(mine.time) .. "." end
  if theirs.ended == "solved" then return them .. " solved it in " .. clock(theirs.time) .. "." end
  if theirs.ended == "beaten" then return them .. " passed your count." end
  if mine.ended == "beaten" then return "You passed the count of " .. them .. "." end
  local why = both("done") and "You both stopped." or both("time") and "Time is up."
    or mine.ended == "done" and "You stopped, and " .. them .. " ran out of time."
    or them .. " stopped, and you ran out of time."
  if mine.home == theirs.home and mine.down == theirs.down then why = why .. " The same count for both." end
  return why
end

function Rail.Result(session)
  local s, race = session, session.race
  local look = ns.Duel.RESULT[s.result] or ns.Duel.RESULT.calledoff
  local title, color = look[1], C[look[2]]
  local them = Rail.Name(s)
  if s.result == "calledoff" or not race then
    return title, color, "Called off: " .. (CALLED_OFF[s.endReason] or tostring(s.endReason) .. ".")
  end
  local mine, theirs = race.mine, race.theirs
  local lines = { reason(mine, theirs, them), "You: " .. text(mine), them .. ": " .. text(theirs) }
  return title, color, table.concat(lines, "\n")
end
