-- NeedyGreedy: one card of a Drop, as the Board and the History in the Module
-- Tab show it: item icon and name in quality colour (item tooltip on hover),
-- top right the time left or All Passed, below one line per Pick (its
-- roll-button art: dice, coin, cross, waiting mark): the Winner (starred) and
-- each player who rolled on a row of their own, name in class colour and the
-- Roll in one column for the whole card, then the others on one line. The
-- Winner's name stands top right only when the Picks do not name them, so it
-- is on the card once. The History's cards are compact (smaller icon and name), the
-- Board's too with its look's Compact cards. Card.Resize gives a card a new
-- width (the Board look's), f.bg is its fill (the Board look's opacity).
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local Card = {}
ns.Card = Card

-- LABEL_W: the Pick's icon, a gap and its name ("Waiting") before the players.
-- NAME_W: a player's name before the Roll column.
local PAD, PICK_ICON, LABEL_W, NAME_W = 8, 14, 70, 120
local LINE_H = 12 -- one text line, when the client cannot measure it
-- Per look: the icon's size, the item name's font, the space around the icon.
local LOOK = {
  board = { icon = 28, font = "GameFontNormal", inset = 6 },
  compact = { icon = 18, font = "GameFontNormalSmall", inset = 4 },
}

-- The Winner's star (the raid target star).
local STAR = "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_1:0|t"
local NEED_COLOR = { 0.4, 0.85, 0.45 }
local PICK_COLOR = { Need = NEED_COLOR, Greed = C.accent, Pass = C.dim, Waiting = C.faint, ["No Roll"] = C.faint }

-- Texts ---------------------------------------------------------------------------------

-- The item's name in its quality colour (the colour of its link); "?" when
-- the game hides it.
local function itemText(link, itemID)
  if type(link) ~= "string" then return ns.Drop.SECRET end
  local name = link:match("|h%[(.-)%]|h")
  if not name then return link end
  -- The link's own colour code: "|cffa335ee" or the newer "|cnIQ4:" quality
  -- tag; a link without one takes the colour of the item's quality.
  local color = link:match("^(|c[^|]-)|H")
  if not color then
    local quality = ns.Game.QualityColor(itemID)
    color = quality and ("|c" .. quality)
  end
  return color and (color .. name .. "|r") or name
end

-- A player as text: the name in class colour.
local function playerText(p) return Style.PlayerName(p.name, p.class) end

-- The Roll column of a player with a row of their own: the Roll in white, the
-- Winner starred (only the star for a Winner without a Roll).
local function rollText(p)
  local roll = p.roll and ("|cffffffff" .. tostring(p.roll) .. "|r")
  if not p.isWinner then return roll end
  return roll and (roll .. " " .. STAR) or STAR
end

-- The players without a Roll (Pass, Waiting, no Roll yet), comma separated.
local function restText(players)
  local parts = {}
  for _, p in ipairs(players) do parts[#parts + 1] = playerText(p) end
  return table.concat(parts, Style.Colored(",", C.faint) .. " ")
end

-- Top right of a card: the time left while it runs, All Passed, or the Winner
-- when the Picks below do not name them.
local function stateText(card)
  local d = card.drop
  if ns.Drop.WinnerNamed(d) then return "" end
  if d.winner then return STAR .. " " .. Style.PlayerName(d.winner.name, d.winner.class) end
  if d.allPassed then return Style.Colored("All Passed", C.dim) end
  if card.timeLeft then return Style.Colored(card.timeLeft .. " s", C.dim) end
  return ""
end

-- Frame ---------------------------------------------------------------------------------

local function textHeight(fs)
  local h = fs:GetStringHeight()
  return (type(h) == "number" and h > 0) and h or LINE_H
end

-- One row of a player who rolled: the name, and the Roll in its own column so
-- all Rolls of a card stand one under another.
local function cardRow(f, i)
  if f.rows[i] then return f.rows[i] end
  local row = {}
  row.name = Style.Text(f, "GameFontHighlightSmall", C.text)
  row.name:SetWidth(NAME_W - 4)
  row.name:SetJustifyH("LEFT")
  row.name:SetWordWrap(false)
  row.roll = Style.Text(f, "GameFontHighlightSmall", C.text)
  row.roll:SetJustifyH("LEFT")
  f.rows[i] = row
  return row
end

-- One Pick of a card: its icon and label, and the players without a Roll (wraps).
local function cardLine(f, i)
  if f.lines[i] then return f.lines[i] end
  local line = {}
  line.icon = f:CreateTexture(nil, "ARTWORK")
  line.icon:SetSize(PICK_ICON, PICK_ICON)
  line.label = Style.Text(f, "GameFontNormalSmall")
  line.label:SetWidth(LABEL_W - PICK_ICON - 4)
  line.label:SetJustifyH("LEFT")
  line.names = Style.Text(f, "GameFontHighlightSmall", C.text)
  line.names:SetWidth(f.width - 2 * PAD - LABEL_W)
  line.names:SetJustifyH("LEFT")
  line.names:SetWordWrap(true)
  f.lines[i] = line
  return line
end

-- A card frame `width` wide in parent; compact for the History.
function Card.New(parent, width, compact)
  local look = compact and LOOK.compact or LOOK.board
  local f = CreateFrame("Frame", nil, parent)
  f:SetWidth(width)
  f.width, f.look = width, look
  f.bg = Style.Fill(f, C.panel)
  Style.Border(f, C.line)
  f.iconFrame = Style.Icon(f, look.icon)
  f.iconFrame:SetPoint("TOPLEFT", look.inset, -look.inset)
  f.state = Style.Text(f, "GameFontHighlightSmall", C.text)
  f.state:SetPoint("TOPRIGHT", -PAD, -(look.inset + 2))
  f.state:SetJustifyH("RIGHT")
  -- The name's width follows the state text (Card.Fill), so a long Winner
  -- never runs over it; this is the most it can have.
  local nameWidth = width - look.inset - look.icon - 2 * PAD
  f.nameMax = nameWidth
  f.name = Style.Text(f, look.font, C.text)
  f.name:SetPoint("LEFT", f.iconFrame, "RIGHT", PAD, 0)
  f.name:SetWidth(nameWidth)
  f.name:SetJustifyH("LEFT")
  f.name:SetWordWrap(false)
  -- The item's tooltip over its icon and name.
  f.item = CreateFrame("Button", nil, f)
  f.item:SetPoint("TOPLEFT", f.iconFrame, "TOPLEFT")
  f.item:SetSize(look.icon + PAD + nameWidth, look.icon)
  f.item:SetScript("OnEnter", function(self) ns.Game.ShowItemTooltip(self, self.link) end)
  f.item:SetScript("OnLeave", ns.Game.HideItemTooltip)
  f.lines, f.rows = {}, {}
  f.empty = Style.Text(f, "GameFontHighlightSmall", C.faint)
  f.empty:SetText("No Picks yet")
  return f
end

-- Gives card frame f the width `width` (its name, the item's tooltip area
-- and the players' lines follow; the next Card.Fill lays it out).
function Card.Resize(f, width)
  if f.width == width then return end
  local look = f.look
  f.width = width
  f:SetWidth(width)
  f.nameMax = width - look.inset - look.icon - 2 * PAD
  f.name:SetWidth(math.max(f.nameMax - (f.stateWidth or 0), 20))
  f.item:SetSize(look.icon + PAD + f.nameMax, look.icon)
  for _, line in ipairs(f.lines) do line.names:SetWidth(width - 2 * PAD - LABEL_W) end
end

-- Fills card frame f with card { drop (ns.Drop.Read's), timeLeft (seconds or
-- nil) }; returns its height.
function Card.Fill(f, card)
  local d, look = card.drop, f.look
  f.iconFrame.icon:SetTexture(ns.Game.ItemIcon(d.itemID))
  f.name:SetText(itemText(d.itemLink, d.itemID))
  f.item.link = d.itemLink
  f.state:SetText(stateText(card))
  local stateW = f.state:GetStringWidth()
  stateW = (type(stateW) == "number" and stateW > 0) and stateW + PAD or 0
  f.stateWidth = stateW
  f.name:SetWidth(math.max(f.nameMax - stateW, 20))
  local y = -(2 * look.inset + look.icon)
  local nRows = 0
  f.winnerName = nil -- the text that names the Winner in the Picks (Board.WinnerSpot)
  for i, group in ipairs(d.groups) do
    local line = cardLine(f, i)
    local color = PICK_COLOR[group.pick] or C.faint
    local top = y
    line.label:SetText(group.pick)
    line.label:SetTextColor(color[1], color[2], color[3])
    line.icon:ClearAllPoints()
    line.icon:SetPoint("TOPLEFT", PAD, y + 1)
    line.icon:SetShown(ns.Game.PickIcon(line.icon, group.pick))
    line.label:ClearAllPoints()
    line.label:SetPoint("TOPLEFT", PAD + PICK_ICON + 4, y)
    line.label:Show()
    -- One row for the Winner and each player who rolled (the group is sorted:
    -- the Winner, then the highest Roll), then one wrapping line for the others.
    local rest = {}
    for _, p in ipairs(group.players) do
      if p.roll or p.isWinner then
        nRows = nRows + 1
        local row = cardRow(f, nRows)
        row.name:SetText(playerText(p))
        if p.isWinner then f.winnerName = row.name end
        row.name:ClearAllPoints()
        row.name:SetPoint("TOPLEFT", PAD + LABEL_W, y)
        row.roll:SetText(rollText(p))
        row.roll:ClearAllPoints()
        row.roll:SetPoint("TOPLEFT", PAD + LABEL_W + NAME_W, y)
        row.name:Show()
        row.roll:Show()
        y = y - textHeight(row.name) - 1
      else
        rest[#rest + 1] = p
      end
    end
    line.names:SetShown(rest[1] ~= nil)
    line.wrapHeight = nil
    if rest[1] then
      line.names:SetText(restText(rest))
      line.names:ClearAllPoints()
      line.names:SetPoint("TOPLEFT", PAD + LABEL_W, y)
      line.wrapHeight = textHeight(line.names)
      y = y - line.wrapHeight
    end
    y = math.min(y, top - PICK_ICON) - 3
  end
  for i = #d.groups + 1, #f.lines do
    f.lines[i].icon:Hide()
    f.lines[i].label:Hide()
    f.lines[i].names:Hide()
  end
  for i = nRows + 1, #f.rows do
    f.rows[i].name:Hide()
    f.rows[i].roll:Hide()
  end
  f.empty:SetShown(#d.groups == 0)
  if #d.groups == 0 then
    f.empty:ClearAllPoints()
    f.empty:SetPoint("TOPLEFT", PAD, y)
    y = y - LINE_H - 3
  end
  local height = -y + 4
  f:SetHeight(height)
  return height
end

-- Only the names without rolls wrap. A width change that leaves their
-- heights alone needs no new item lookup, player formatting or row layout.
function Card.WrapChanged(f, card)
  for i = 1, #card.drop.groups do
    local line = f.lines[i]
    if line.wrapHeight and line.wrapHeight ~= textHeight(line.names) then return true end
  end
  return false
end
