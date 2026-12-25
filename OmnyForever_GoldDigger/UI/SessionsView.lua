-- GoldDigger: the page Sessions. On top the Farms as tiles with their usual
-- Rate, a click shows that Farm alone (more than fit: the last tile turns
-- the page). At the left the Sessions as a table, the running one on top; a
-- click on a column's name sorts by it, a second click turns the order
-- round, the wheel scrolls, a right-click on a row opens a menu of what can
-- be done with that Session. At the right the chosen Session: its Haul, its
-- Rate, what it is made of; its items as icons, its Places or its Sources
-- (Loot from); and what can be done with it. A button puts the items in
-- order by value or by rarity. On a larger page the table takes three fifths of the width, the loot the rest.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local SessionsView = {}
ns.SessionsView = SessionsView

local PAD, GAP = 16, 24
local TILES_Y, TILE_H, TILE_GAP, TILE_IN, TILE_MIN, PAGE_TILE_W = 10, 40, 5, 9, 84, 44
local LIST_Y, HEAD_H, LIVE_H, ROW_H = 60, 22, 28, 24
local BASE_LIST_W, BASE_DETAIL_W = 478, 304
local WHEEL = 2 -- rows one notch of the wheel scrolls
-- The columns: the farm takes what is left; the others from the right: where they end and how wide they are.
local COLUMNS = {
  { key = "rate", label = "Rate / h", right = 8, width = 72 },
  { key = "haul", label = "Haul", right = 88, width = 66 },
  { key = "time", label = "Time", right = 162, width = 52 },
  { key = "date", label = "Date", right = 222, width = 78 },
}
local FARM_RIGHT = 306
local VIEWS = { { key = "items", label = "Items" }, { key = "places", label = "Places" }, { key = "loot", label = "Loot from" } }
local PARTS = { { key = "money", label = "Coins" }, { key = "vendor", label = "Vendor price" }, { key = "auction", label = "Auction price" } }
local LINE_H, BUTTON_H = 17, 22
local ORDER_W = 56
local GRID_ROW = 50 -- the items: one row of icons with their worth

local frame, tiles, head, list, bar, liveRow, emptyText, detail
local rows, headers = {}, {}
local size = { w = OmnyForever.PAGE_W, h = OmnyForever.PAGE_H, top = 0 }
local listW, detailW = BASE_LIST_W, BASE_DETAIL_W
local farmKey -- the Farm chosen on top, nil: all of them
local firstTile = 1 -- the first Farm shown as a tile
local chosen -- the saved Session shown at the right; "live": the running one; nil: the running or the first
local goTo -- a Session to scroll to
local offset, pageRows = 0, 1
local view, lineOffset = "items", 0 -- what the right side lists (this load), and its lines scrolled away
local mob -- the NPC whose drops "Loot from" shows; nil: every Source
local function toLoot(npc) mob, lineOffset = npc, 0 end
-- What the last Refresh read, for drawing it again in another size (Reflow).
-- A new table each time: what was drawn from this one is still up to date.
local read = {}
local function once(key, make, ...)
  if read[key] == nil then read[key] = make(...) end
  return read[key]
end
-- Whether `part` does not show `of` yet, as it was read last; it is noted.
local function outdated(part, of)
  if part.read == read and part.of == of then return false end
  part.read, part.of = read, of
  return true
end

local function plural(n, noun) return n .. " " .. noun .. (n == 1 and "" or "s") end
local function groupTag(group) return group and "  " .. Style.Tinted(C.group, "group") or "" end

local function dateOf(s)
  return ns.Format.ShortDate(ns.Game.DateParts(s.startedAt or s.stoppedAt), (ns.Game.Today())) or "no date"
end

-- What the mouse over a saved Session shows: a title and lines.
function SessionsView.Tooltip(s)
  local r = ns.App.Reading(s)
  local lines = {
    type(s.character) == "string" and s.character or "?",
    "Started " .. (ns.Game.DateText(s.startedAt or s.stoppedAt) or "no date"),
    "Time " .. ns.Format.Duration(r.time) .. (r.runs > 0 and ", " .. plural(r.runs, "run") or ""),
    "Haul " .. Style.Money(r.haul),
    "Rate " .. Style.Money(ns.Farm.PerHour(r.haul, r.time)) .. " / h",
  }
  if r.guess then lines[#lines + 1] = string.format("The farm is guessed from its loot; it was started in %s.", r.guess.from) end
  local repriced = ns.Game.DateText(s.repricedAt)
  if repriced then lines[#lines + 1] = "Repriced " .. repriced end
  return r.name, lines
end

-- The Farms ------------------------------------------------------------------------------

local function tileAt(i)
  local tile = tiles.list[i]
  if not tile then
    tile = Style.Area(tiles, function(self)
      if self.page then firstTile = self.page
      else farmKey, offset, chosen = self.key, 0, nil; toLoot(nil) end
      ns.Game.HideTooltip()
      ns.Tab.Refresh()
    end, true)
    tile:SetHeight(TILE_H)
    tile.name = Style.Line(tile, "GameFontHighlightSmall", C.text, TILE_IN, 8)
    tile.sub = Style.Line(tile, "GameFontHighlightSmall", C.dim, TILE_IN, 22)
    Style.Tip(tile, function(self) return self.tipTitle, self.tipLines end)
    tiles.list[i] = tile
  end
  return tile
end

-- The two texts of a tile and the width it needs for them.
local function writeTile(tile, name, sub)
  for part, text in pairs({ [tile.name] = name, [tile.sub] = sub }) do
    part:SetWidth(0) -- as wide as its text, to be measured
    part:SetText(text)
  end
  local text = math.max(tile.name:GetStringWidth() or 0, tile.sub:GetStringWidth() or 0)
  tile.needs = math.max(TILE_MIN, math.ceil(text) + 2 * TILE_IN + 2)
end

local function fillTile(tile, farm)
  if not outdated(tile, farm) then return end
  tile.key, tile.page = farm.key, nil
  writeTile(tile, farm.place, Style.Short(farm.rate) .. " / h" .. groupTag(farm.group))
  tile.tipTitle = farm.place .. (farm.group and ", in a group" or "")
  local lines = { plural(farm.sessions, "Session") .. ", " .. Style.Short(farm.haul) .. " in " .. ns.Format.Duration(farm.time) }
  if farm.runs > 0 then
    lines[#lines + 1] = string.format("A run takes %s and brings %s.", ns.Format.Duration(farm.runTime), Style.Short(farm.runHaul))
  end
  if farm.luck > 0 then
    lines[#lines + 1] = string.format("The rate leaves out %s of luck: single items worth %dg and more.", Style.Short(farm.luck), ns.App.Luck())
  end
  tile.tipLines = lines
end

-- "All farms".
local function fillAll(tile, book)
  if not outdated(tile, "all") then return end
  local saved, haul, time = ns.App.Saved(), 0, 0
  for _, s in ipairs(saved) do haul, time = haul + book.of[s].haul, time + book.of[s].time end
  tile.key, tile.page = nil, nil
  writeTile(tile, "All farms", plural(#saved, "Session"))
  tile.tipTitle, tile.tipLines = "All farms", { Style.Short(haul) .. " in " .. ns.Format.Duration(time) }
end

-- The tile that turns the page: to the Farm `last` + 1, or back to the first.
local function fillPager(tile, last, count)
  outdated(tile, "pager")
  local left = count - last
  tile.key, tile.page = nil, left > 0 and last + 1 or 1
  writeTile(tile, left > 0 and "+" .. left or "<<", left > 0 and "more" or "first")
  tile.needs = PAGE_TILE_W
  tile.tipTitle, tile.tipLines = left > 0 and plural(left, "more farm") or "Back to the first farms", {}
end

local function refreshTiles(book)
  local w, farms = size.w - 2 * PAD, {}
  for _, f in ipairs(book.farms) do -- a few minutes somewhere are no Farm to compare
    if f.time >= ns.Farm.MIN_LEG then farms[#farms + 1] = f end
  end
  if firstTile > #farms then firstTile = 1 end
  local shown = { tileAt(1) }
  fillAll(shown[1], book)
  local x, last = shown[1].needs + TILE_GAP, firstTile - 1
  for i = firstTile, #farms do
    local tile = tileAt(#shown + 1)
    fillTile(tile, farms[i])
    local width = tile.needs
    local pager = (i < #farms or firstTile > 1) and PAGE_TILE_W + TILE_GAP or 0
    if x + width + pager > w and #shown > 1 then break end
    shown[#shown + 1], last = tile, i
    x = x + width + TILE_GAP
  end
  if last < #farms or firstTile > 1 then
    shown[#shown + 1] = tileAt(#shown + 1)
    fillPager(shown[#shown], last, #farms)
  end
  -- The tiles share what is left of the row, but none gets much wider than its text.
  local used = -TILE_GAP
  for _, tile in ipairs(shown) do used = used + tile.needs + TILE_GAP end
  local add = math.max(0, math.min(28, math.floor((w - used) / #shown)))
  local at = 0
  for _, tile in ipairs(shown) do
    local width = tile.needs + add
    tile:ClearAllPoints()
    tile:SetPoint("TOPLEFT", at, 0)
    tile:SetWidth(width)
    tile.name:SetWidth(width - 2 * TILE_IN + 2)
    tile.sub:SetWidth(width - 2 * TILE_IN + 2)
    tile:SetChosen(not tile.page and tile.key == farmKey)
    tile:Show()
    at = at + width + TILE_GAP
  end
  for i = #shown + 1, #tiles.list do tiles.list[i]:Hide() end
end

-- The table --------------------------------------------------------------------------------

local function onWheel(_, delta)
  offset = offset + (delta > 0 and -WHEEL or WHEEL) -- kept inside by refreshList
  ns.Game.HideTooltip()
  ns.Tab.Refresh()
end

local openMenu -- defined below, with what its entries do

local function choose(row)
  chosen = row.session or "live"
  toLoot(nil)
  ns.Tab.Refresh()
end

local function newRow(height)
  local row = Style.Area(list, choose)
  row:SetScript("OnMouseUp", function(self, button)
    if button ~= "RightButton" then return end
    local s = self.session or ns.App.Session()
    if not s then return end
    choose(self) -- the right side and what the menu opens are of the same Session
    openMenu(self, s)
  end)
  row:SetHeight(height)
  row.stripe = Style.Rect(row, C.accent, "OVERLAY")
  row.stripe:SetPoint("TOPLEFT")
  row.stripe:SetPoint("BOTTOMLEFT")
  row.stripe:SetWidth(3)
  local line = Style.Rect(row, { C.line[1], C.line[2], C.line[3], 0.6 }, "BORDER")
  line:SetPoint("BOTTOMLEFT")
  line:SetPoint("BOTTOMRIGHT")
  line:SetHeight(1)
  row.y, row.texts = math.floor((height - 10) / 2), {}
  row.farm = Style.Line(row, "GameFontHighlightSmall", C.text, 9, row.y)
  for _, col in ipairs(COLUMNS) do
    local color = (col.key == "haul" or col.key == "rate") and C.text or C.dim
    local text = Style.Line(row, "GameFontHighlightSmall", color, 0, row.y, col.width, "RIGHT")
    text:ClearAllPoints()
    text:SetPoint("TOPRIGHT", -col.right, -row.y) -- goes with the row's right edge
    row.texts[col.key] = text
  end
  row:EnableMouseWheel(true)
  row:SetScript("OnMouseWheel", onWheel)
  return row
end

local function layoutRow(row)
  if row.laidOut == listW then return end
  row.laidOut = listW
  row:SetWidth(listW)
  row.farm:SetWidth(listW - FARM_RIGHT - 9)
end

local function fillRow(row, name, date, r, isChosen)
  row.farm:SetText(name)
  row.texts.date:SetText(date)
  row.texts.time:SetText(ns.Format.Duration(r.time))
  row.texts.haul:SetText(Style.Short(r.haul))
  row.texts.rate:SetText(Style.Short(ns.Farm.PerHour(r.haul, r.time)))
  row:SetChosen(isChosen)
  row.stripe:SetShown(isChosen)
  row:Show()
end

local function rowAt(i)
  if not rows[i] then rows[i] = newRow(ROW_H) end
  return rows[i]
end

local STATES = { away = { "away", C.away }, paused = { "paused", C.dim }, running = { "running", C.accent } }
local function stateOf(s)
  return STATES[s.state == "running" and type(s.awayAt) == "number" and "away" or s.state] or STATES.running
end

-- The saved Sessions of the chosen Farm in the chosen order.
local function filtered(book)
  local out = {}
  for _, s in ipairs(ns.App.Sorted()) do
    if not farmKey or book.of[s].keys[farmKey] then out[#out + 1] = s end
  end
  return out
end

local function refreshHead()
  local by, reversed = ns.App.Sort()
  for key, h in pairs(headers) do
    local down = not reversed
    if key == "farm" then down = reversed end -- A on top points up
    h.label:SetText(h.text .. (key == by and (down and " v" or " ^") or ""))
    Style.Paint(h.label, key == by and C.accent or C.dim)
  end
end

-- Fills the table; returns the Session to show at the right and whether it is the running one.
local function refreshList(book)
  local live = not farmKey and ns.App.Session() or nil
  local sessions = once("sessions", filtered, book)
  if chosen == "live" and not ns.App.Session() then -- just stopped: it is the newest saved one now
    chosen = ns.App.Newest()
    goTo = chosen
  end
  local found = chosen == "live" and live ~= nil
  for _, s in ipairs(sessions) do found = found or s == chosen end
  if not found then chosen = live and "live" or sessions[1] end

  local y = HEAD_H
  liveRow:SetShown(live ~= nil)
  if live then
    layoutRow(liveRow)
    if outdated(liveRow, live) then
      local state, r = stateOf(live), once("live", ns.App.LiveReading)
      fillRow(liveRow, (r.onTheWay and "On the way" or r.name) .. "  " .. Style.Tinted(state[2], state[1]), "now", r, chosen == "live")
      liveRow.stripe:SetVertexColor(state[2][1], state[2][2], state[2][3], 1)
      liveRow.stripe:Show()
    end
    y = y + LIVE_H
  end
  local h = size.h - size.top - LIST_Y - PAD - y
  pageRows = math.max(1, math.floor(h / ROW_H))
  for i, s in ipairs(goTo and sessions or {}) do
    if s == goTo and (i <= offset or i > offset + pageRows) then offset = i - math.ceil(pageRows / 2) end
  end
  goTo = nil
  offset = math.max(0, math.min(offset, #sessions - pageRows))
  local n = math.min(#sessions - offset, pageRows)
  for i = 1, n do
    local row, s = rowAt(i), sessions[offset + i]
    layoutRow(row)
    if outdated(row, s) then
      local r = book.of[s]
      row.session = s
      fillRow(row, r.name .. groupTag(r.group) .. (r.guess and "  " .. Style.Tinted(C.gold, "guessed") or ""), dateOf(s), r, s == chosen)
      row:ClearAllPoints()
      row:SetPoint("TOPLEFT", 0, -y - (i - 1) * ROW_H)
    end
    row:Show()
  end
  for i = n + 1, #rows do rows[i]:Hide() end
  bar:ClearAllPoints()
  bar:SetPoint("TOPLEFT", listW + 5, -y)
  bar:SetView(offset, pageRows, #sessions, pageRows * ROW_H)
  emptyText:SetShown(#sessions == 0)
  Style.Place(emptyText, 9, y + 8)
  if chosen == "live" then return live, true end
  return chosen, false
end

local function buildList()
  list = CreateFrame("Frame", nil, frame)
  list:EnableMouseWheel(true)
  list:SetScript("OnMouseWheel", onWheel)
  head = CreateFrame("Frame", nil, list)
  head:SetPoint("TOPLEFT")
  head:SetHeight(HEAD_H)
  local line = Style.Rect(head, C.accent)
  line:SetPoint("BOTTOMLEFT")
  line:SetPoint("BOTTOMRIGHT")
  line:SetHeight(1)
  local function header(key, text, justify)
    local b = CreateFrame("Button", nil, head)
    b:SetHeight(HEAD_H - 1)
    Style.Highlight(b, 0.08)
    b.text, b.label = text, Style.Text(b, "GameFontHighlightSmall", C.dim)
    b.label:SetPoint(justify, justify == "LEFT" and 9 or 0, 0)
    b:SetScript("OnClick", function()
      offset = 0 -- the new order from its top
      ns.App.SortBy(key)
    end)
    headers[key] = b
  end
  header("farm", "Farm", "LEFT")
  headers.farm:SetPoint("TOPLEFT")
  for _, col in ipairs(COLUMNS) do
    header(col.key, col.label, "RIGHT")
    headers[col.key]:SetPoint("TOPRIGHT", -col.right, 0)
    headers[col.key]:SetWidth(col.width)
  end
  liveRow = newRow(LIVE_H)
  liveRow:SetPoint("TOPLEFT", 0, -HEAD_H)
  Style.Fill(liveRow, { C.accent[1], C.accent[2], C.accent[3], 0.07 })
  bar = Style.ScrollBar(list, 3, 100, function(n)
    offset = n
    ns.Game.HideTooltip()
    ns.Tab.Refresh()
  end)
  emptyText = Style.Text(list, "GameFontHighlightSmall", C.dim)
  emptyText:SetText("No saved Sessions yet. Stop a Session and it is listed here.")
end

local function layoutList()
  list:ClearAllPoints()
  list:SetPoint("TOPLEFT", PAD, -size.top - LIST_Y)
  list:SetSize(listW, size.h - size.top - LIST_Y - PAD)
  head:SetWidth(listW)
  headers.farm:SetWidth(listW - FARM_RIGHT)
end

-- What the right side lists -----------------------------------------------------------------

-- The legs of a Session of several dungeons or places, the boxes opened and
-- the way between; nothing for a Session of one.
local function legLines(r)
  local out = {}
  if #r.legs < 2 then return out end
  for _, leg in ipairs(r.legs) do
    out[#out + 1] = { name = leg.place .. groupTag(leg.group ~= r.group and leg.group), mid = ns.Format.Duration(leg.time),
      value = Style.Short(leg.haul), tipTitle = leg.place,
      tipLines = { Style.Short(ns.Farm.PerHour(leg.haul, leg.time)) .. " / h", leg.runs > 0 and plural(leg.runs, "run") or nil } }
  end
  if r.boxes then out[#out + 1] = { name = plural(r.boxes.count, "bag") .. " opened", value = Style.Short(r.boxes.value) } end
  if r.way >= 60 or r.wayHaul >= 1 then
    out[#out + 1] = { name = "On the way", mid = ns.Format.Duration(r.way), value = r.wayHaul >= 1 and Style.Short(r.wayHaul) or nil, faint = true }
  end
  return out
end

-- At most `fits` of `entries`: what is left out is told by the last one's tooltip.
local function shortened(entries, fits)
  if #entries <= fits then return entries end
  local out, rest = {}, {}
  for i, e in ipairs(entries) do
    if i < fits then out[i] = e else rest[#rest + 1] = e.name .. "  " .. (e.value or e.mid or "") end
  end
  out[#out + 1] = { name = "+" .. #rest .. " more", faint = true, tipTitle = "And", tipLines = rest }
  return out
end

-- The worth of a Place or Source; "?" for what is not valued yet.
local function worthText(copper, unvalued)
  if not unvalued then return Style.Short(copper) end
  return copper > 0 and Style.Short(copper) .. " + ?" or "?"
end

local NOT_RECORDED = { { name = "Not recorded before GoldDigger 0.14.0.", faint = true } }

local function placeLines(s)
  if not ns.Breakdown.Recorded(s) then return NOT_RECORDED end
  local b, out = ns.Breakdown.Places(s, ns.Game.Now()), {}
  for _, p in ipairs(b.rows) do
    local name = p.subzone or p.zone or "?"
    out[#out + 1] = { name = name, mid = ns.Format.Duration(p.seconds), value = worthText(p.haul, p.unvalued), tipTitle = name,
      tipLines = { p.zone or "", p.rate and Style.Short(p.rate) .. " / h" or "Too short for a rate" } }
  end
  if b.onTheWay then
    out[#out + 1] = { name = "On the way, " .. plural(b.onTheWay.places, "place"), mid = ns.Format.Duration(b.onTheWay.seconds),
      value = Style.Short(b.onTheWay.haul), faint = true }
  end
  return out
end

local KINDS = { mob = "Killed and looted", gather = "Skinned or gathered", object = "Node or chest", container = "Opened from the bags",
  fishing = "Fished", hidden = "In the instance", share = "The group's coins", roll = "Won by a roll", other = "From no known source" }

-- Why an NPC has no name (Core/Names.lua).
local NO_NAME = "The game hides names in instances. GoldDigger asks again outside."

local function lootLines(s)
  if not ns.Breakdown.Recorded(s) then return NOT_RECORDED end
  local out = {}
  for _, r in ipairs(ns.Breakdown.LootFrom(s, ns.App.NameOf)) do
    local label = ns.Breakdown.Label(r)
    local tip = { (KINDS[r.kind] or KINDS.other) .. (r.group and ", in a group" or "") }
    if r.each then tip[#tip + 1] = Style.Money(r.each) .. " each" end
    if not r.name and r.id and (r.kind == "mob" or r.kind == "gather") then tip[#tip + 1] = NO_NAME end
    out[#out + 1] = { name = label .. (r.kind == "gather" and Style.Tinted(C.dim, " (skinned)") or ""),
      mid = r.looted > 0 and r.looted .. "x" or nil, value = worthText(r.value, r.unvalued), tipTitle = label,
      tipLines = tip,
      click = r.kind == "mob" and r.id and function() toLoot(r.id) end or nil }
  end
  if #out == 0 then out[1] = { name = "No loot yet.", faint = true } end
  return out
end

-- The lines of one part (Core/Drops.lua) of a mob's drops.
local function dropLines(out, part)
  for _, item in ipairs(part.items) do
    local name = ns.Format.LinkName(item.link) or "Item " .. item.id
    out[#out + 1] = { name = name, mid = item.per100 and tostring(item.count) or nil, faint = item.unsure,
      value = item.per100 and ns.Drops.RateText(item) or tostring(item.count), tipTitle = item.link and { link = item.link,
        lines = item.on and { string.format("On %d of %d corpses", item.on, item.of) } or nil } or name }
  end
  if #part.items == 0 then out[#out + 1] = { name = "No items.", faint = true } end
end

-- What the mob's corpses held in all Sessions, seen from the Session `s`.
local function mobLines(s)
  local d = ns.App.Drops(mob, s)
  local label, sure = ns.App.NameOf("mob", mob)
  for _, r in ipairs(sure and {} or ns.Breakdown.LootFrom(s, ns.App.NameOf)) do
    if r.kind == "mob" and r.id == mob then label = ns.Breakdown.Label(r) end
  end
  label = label or ns.Breakdown.Label({ kind = "mob", id = mob })
  local out = { { name = Style.Tinted(C.accent, "< Loot from"), click = function() toLoot(nil) end } }
  local function head(name, part, note)
    out[#out + 1] = { name = name, value = plural(part.corpses, "corpse"), tipTitle = name }
    out[#out + 1] = { name = note .. (part.here > 0 and " (" .. part.here .. " in this one)" or ""), faint = true, wide = true }
  end
  if d.alone then
    head(label, d.alone, "looted alone, in all Sessions")
    if not d.alone.rated then out[#out + 1] = { name = "Too few corpses for a rate", faint = true, wide = true } end
    dropLines(out, d.alone)
    if d.alone.rated and d.alone.money > 0 then
      out[#out + 1] = { name = "Coins", value = Style.Short(d.alone.money / d.alone.corpses), tipTitle = "Coins per corpse" }
    end
  end
  if d.group then
    head(d.alone and "In a group" or label, d.group, d.alone and "what you got, in all Sessions" or "what you got in a group, in all Sessions")
    dropLines(out, d.group)
  end
  return out
end

local SOURCES = { auction = "auction price", vendor = "vendor price" }
local USED = { disenchanted = "DE", opened = "opened" }

local function itemCells(s)
  local out = {}
  for i, e in ipairs(ns.Session.ItemRows(s, ns.App.ItemSort())) do
    local line
    if USED[e.source] then
      line = (e.source == "opened" and "Opened" or "Disenchanted") .. ": what came out of it counts instead"
        .. (e.was and string.format(" (it was worth %s)", Style.Money(e.was)) or "")
    elseif e.source == "ignored" then line = "Ignored"
    elseif e.value then
      line = Style.Money(e.value) .. (e.count > 1 and string.format(" (%d at %s)", e.count, Style.Money(e.value / e.count)) or "")
        .. ", " .. (SOURCES[e.source] or "?") .. (e.source == "vendor" and ns.App.Exception(e.id) == "vendor" and " (always)" or "")
    else
      line = "Not valued yet: the client does not know it."
    end
    out[i] = { id = e.id, link = e.link, count = e.count, value = e.value, tag = USED[e.source] or e.source == "ignored" and "ignored" or nil,
      dim = e.source == "ignored", lines = { line } }
  end
  return out
end

-- The chosen Session ------------------------------------------------------------------------

-- A line of the right side: a name, something dim in the middle, a value at the right.
local function lineAt(i)
  local line = detail.lines[i]
  if not line then
    line = CreateFrame("Button", nil, detail)
    line:SetHeight(LINE_H)
    line.wash = Style.Rect(line, { C.accent[1], C.accent[2], C.accent[3], 0.08 }, "HIGHLIGHT") -- under the mouse: it can be clicked
    line.wash:SetAllPoints()
    line:SetScript("OnClick", function(self)
      if not self.click then return end
      self.click()
      ns.Game.HideTooltip()
      ns.Tab.Refresh()
    end)
    line.name = Style.Line(line, "GameFontHighlightSmall", C.text, 0, 3)
    line.mid = Style.Line(line, "GameFontHighlightSmall", C.dim, 0, 3, 60, "RIGHT")
    line.value = Style.Line(line, "GameFontHighlightSmall", C.text, 0, 3, 76, "RIGHT")
    for text, right in pairs({ [line.mid] = 78, [line.value] = 0 }) do
      text:ClearAllPoints()
      text:SetPoint("TOPRIGHT", -right, -3)
    end
    Style.Tip(line, function(self) return self.tipTitle, self.tipLines end)
    line:EnableMouseWheel(true)
    line:SetScript("OnMouseWheel", function(_, delta) detail.Wheel(delta) end)
    detail.lines[i] = line
  end
  return line
end

-- Draws `entries` ({ name, mid, value, faint, wide, click, tipTitle, tipLines }) from `y`
-- on within `h` px, scrolled by lineOffset when it `scrolls`. Returns their height.
local function drawLines(entries, y, h, scrolls)
  local fits = math.max(1, math.floor(h / LINE_H))
  if scrolls then lineOffset = math.max(0, math.min(lineOffset, #entries - fits)) end
  local from = scrolls and lineOffset or 0
  local n = math.min(#entries - from, fits)
  for i = 1, n do
    local line, e = lineAt(i), entries[from + i]
    line:ClearAllPoints()
    line:SetPoint("TOPLEFT", 0, -y - (i - 1) * LINE_H)
    line:SetWidth(detailW)
    line.name:SetWidth(e.wide and detailW or detailW - 140)
    if outdated(line, e) then
      line.name:SetText(e.name)
      Style.Paint(line.name, e.faint and C.dim or C.text)
      line.mid:SetText(e.mid or "")
      line.value:SetText(e.value or "")
      line.tipTitle, line.tipLines, line.click = e.tipTitle, e.tipLines, e.click
      line.wash:SetShown(e.click ~= nil)
    end
    line:Show()
  end
  for i = n + 1, #detail.lines do detail.lines[i]:Hide() end
  if scrolls then
    detail.bar:ClearAllPoints()
    detail.bar:SetPoint("TOPLEFT", detailW + 5, -y)
    detail.bar:SetView(lineOffset, fits, #entries, h)
  else
    detail.bar:Hide()
  end
  return n * LINE_H
end

-- Name, date, guess, Haul and Rate, what the Haul is made of; returns where the list starts.
local function refreshFacts(s, r, isLive, book)
  local w = detailW
  detail.name:SetWidth(w)
  detail.name:SetText((r.onTheWay and "On the way in " or "") .. r.name .. groupTag(r.group))
  detail.sub:SetWidth(w)
  detail.sub:SetText((isLive and "Running since " or "") .. dateOf(s) .. ", " .. ns.Format.Duration(r.time)
    .. (r.runs > 0 and ", " .. plural(r.runs, "run") or "") .. (type(s.character) == "string" and ", " .. s.character or ""))
  local y = 40
  detail.guess:SetShown(r.guess ~= nil)
  if r.guess then
    detail.guess:ClearAllPoints()
    detail.guess:SetPoint("TOPLEFT", 0, -y)
    detail.guess:SetWidth(w)
    detail.guess.text:SetWidth(w - 112)
    detail.guess.text:SetText(string.format("Guessed: started in %s, but %d of its %d items drop here.", r.guess.from, r.guess.hits, r.guess.of))
    y = y + 44
  end
  local rate, usual = ns.Farm.PerHour(r.haul, r.time), r.usual
  Style.Place(detail.haul, 0, y, w - 120)
  detail.haul:SetText(Style.Short(r.haul))
  Style.Place(detail.rate, w, y + 9, 118, "RIGHT")
  detail.rate:SetText(Style.Short(rate) .. Style.Tinted(C.dim, " / h"))
  y = y + 28
  if not isLive and #r.legs == 1 then
    local farm = book.byKey[ns.Farm.Key(r.legs[1].place, r.group)]
    usual = farm and farm.sessions > 1 and farm.rate or nil
  end
  detail.usual:SetShown(usual ~= nil)
  if usual then
    Style.Place(detail.usual, 0, y, w)
    detail.usual:SetText(Style.Change(rate - usual) .. " against the usual " .. Style.Short(usual) .. " / h here")
    y = y + 15
  end
  y = y + 5
  detail.split:ClearAllPoints()
  detail.split:SetPoint("TOPLEFT", 0, -y)
  detail.split:SetBarWidth(w)
  local split = once("split", ns.Session.Split, s)
  detail.split:SetSplit(split)
  y = y + 13
  for i, part in ipairs(PARTS) do
    local x, p = math.floor((i - 1) * w / #PARTS), detail.parts[part.key]
    p.square:ClearAllPoints()
    p.square:SetPoint("TOPLEFT", x, -y - 1)
    Style.Place(p.label, x + 13, y)
    Style.Place(p.value, x + 13, y + 13)
    p.value:SetText(Style.Short(split[part.key]))
  end
  return y + 32
end

local function refreshButtons(s, r, isLive)
  local shown = isLive and { detail.pause, detail.stop } or #r.legs == 1 and { detail.fix, detail.reprice, detail.delete }
    or { detail.reprice, detail.delete }
  for _, b in ipairs({ detail.pause, detail.stop, detail.fix, detail.reprice, detail.delete }) do b:Hide() end
  local width = (detailW - (#shown - 1) * 6) / #shown
  for i, b in ipairs(shown) do
    b:ClearAllPoints()
    b:SetPoint("BOTTOMLEFT", (i - 1) * (width + 6), 0)
    b:SetWidth(width)
    b:Show()
  end
  detail.pause.label:SetText(s.state == "paused" and "Resume" or "Pause")
end

local function refreshDetail(s, isLive, book)
  detail:SetShown(s ~= nil)
  detail.session = s
  if not s then return end
  local r = isLive and once("live", ns.App.LiveReading) or book.of[s]
  local y = refreshFacts(s, r, isLive, book)
  for i, v in ipairs(VIEWS) do
    local b = detail.views[v.key]
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", (i - 1) * 76, -y)
    b:SetActive(v.key == view)
  end
  detail.order:SetShown(view == "items" and #s.items > 1)
  detail.order:ClearAllPoints()
  detail.order:SetPoint("TOPLEFT", detailW - ORDER_W, -y - 1)
  detail.order.label:SetText("By " .. ns.App.ItemSort())
  y = y + 24
  local bottom = size.h - size.top - LIST_Y - PAD - BUTTON_H - 8
  local cells = view == "items" and once("cells", itemCells, s) or {}
  detail.grid.frame:SetShown(#cells > 0)
  detail.none:SetShown(view == "items" and #cells == 0)
  if view == "items" then
    local used = drawLines(shortened(once("legs", legLines, r), math.floor((bottom - y - GRID_ROW - 4) / LINE_H)), y, bottom - y, false)
    if used > 0 then y = y + used + 4 end
    detail.grid.frame:ClearAllPoints()
    detail.grid.frame:SetPoint("TOPLEFT", 0, -y)
    detail.grid:Set(cells, detailW, bottom - y, s)
    Style.Place(detail.none, 0, y + 2)
  else
    drawLines(once("lines", view == "places" and placeLines or mob and mobLines or lootLines, s), y, bottom - y, true)
  end
  refreshButtons(s, r, isLive)
end

local function askDelete(s)
  ns.Tab.Ask("Delete this saved Session?", string.format("%s: %s, %s, Time %s, Haul %s", ns.App.Reading(s).name,
    type(s.character) == "string" and s.character or "?", ns.Game.DateText(s.startedAt or s.stoppedAt) or "no date",
    ns.Format.Duration(ns.Session.RunningTime(s, ns.Game.Now())), Style.Money(ns.Session.Haul(s))),
    "Delete", function() ns.App.Delete(s) end)
end

-- The menu of the Session `s` at its row. It goes by the Session: the row may
-- show another one by the time an entry is clicked, and what was stopped,
-- started or deleted meanwhile is left alone.
function openMenu(owner, s)
  if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
  ns.Game.HideTooltip()
  local function isLive() return ns.App.Session() == s end
  local function isSaved()
    for _, saved in ipairs(ns.App.Saved()) do
      if saved == s then return true end
    end
    return false
  end
  MenuUtil.CreateContextMenu(owner, function(_, root)
    local function entry(text, holds, act)
      root:CreateButton(text, function() if holds() then act(s) end end)
    end
    if isLive() then
      root:CreateTitle(ns.App.LiveReading().name .. ", now")
      if s.state == "paused" then entry("Resume", isLive, ns.App.Resume) else entry("Pause", isLive, ns.App.Pause) end
      entry("Stop", isLive, ns.App.Stop)
    elseif isSaved() then
      local r = ns.App.Reading(s)
      root:CreateTitle(r.name .. ", " .. dateOf(s))
      if #r.legs == 1 then entry("Change farm", isSaved, ns.FarmPicker.Open) end
      entry("Reprice", isSaved, ns.App.Reprice)
      entry("Delete", isSaved, askDelete)
    end
  end)
end

local function buildDetail()
  detail = CreateFrame("Frame", nil, frame)
  local line = Style.Rect(detail, C.line)
  line:SetPoint("TOPLEFT", -13, 0)
  line:SetPoint("BOTTOMLEFT", -13, 0)
  line:SetWidth(1)
  detail.name = Style.Line(detail, 14, C.text, 0, 2)
  detail.sub = Style.Line(detail, "GameFontHighlightSmall", C.dim, 0, 21)
  detail.haul = Style.Line(detail, 24, C.text, 0, 0)
  detail.rate = Style.Line(detail, "GameFontHighlight", C.text, 0, 0)
  detail.usual = Style.Line(detail, "GameFontHighlightSmall", C.dim, 0, 0)
  detail.guess = CreateFrame("Frame", nil, detail)
  detail.guess:SetHeight(38)
  Style.Fill(detail.guess, C.panel)
  detail.guess.text = Style.Text(detail.guess, "GameFontHighlightSmall", C.dim)
  detail.guess.text:SetPoint("LEFT", 8, 0)
  detail.guess.text:SetJustifyH("LEFT")
  detail.guess.yes = Style.Button(detail.guess, "That is right", 84, 20, function()
    local leg = ns.App.Reading(detail.session).legs[1]
    ns.App.FixFarm(detail.session, leg.place, leg.group)
  end)
  detail.guess.yes:SetPoint("RIGHT", -8, 0)
  detail.split = ns.SplitBar.New(detail, detailW, 6)
  detail.parts = {}
  for _, part in ipairs(PARTS) do
    local square = Style.Rect(detail, C[part.key])
    square:SetSize(8, 8)
    local label = Style.Line(detail, "GameFontHighlightSmall", C.dim, 0, 0)
    label:SetText(part.label)
    detail.parts[part.key] = { square = square, label = label, value = Style.Line(detail, "GameFontHighlightSmall", C.text, 0, 0) }
  end
  detail.views = {}
  for _, v in ipairs(VIEWS) do
    local b = Style.ViewButton(detail, v.label, 74, 19)
    b:SetScript("OnClick", function()
      view = v.key
      toLoot(nil)
      ns.Tab.Refresh()
    end)
    detail.views[v.key] = b
  end
  -- The order of the items: named on the button, a click changes it.
  detail.order = Style.Button(detail, "", ORDER_W, 16, function()
    detail.grid.offset = 0 -- the new order from its top
    ns.Game.HideTooltip()
    ns.App.SwitchItemSort()
  end)
  Style.Paint(detail.order.label, C.dim)
  Style.Tip(detail.order, function()
    if ns.App.ItemSort() == "rarity" then return "Sorted by rarity", { "The most valuable first within a rarity. Click to sort by value." } end
    return "Sorted by value", { "Click to sort by rarity." }
  end)
  detail.lines = {}
  detail.bar = Style.ScrollBar(detail, 3, 100, function(n)
    lineOffset = n
    ns.Game.HideTooltip()
    ns.Tab.Refresh()
  end)
  function detail.Wheel(delta)
    if view == "items" then return end
    lineOffset = lineOffset + (delta > 0 and -WHEEL or WHEEL)
    ns.Game.HideTooltip()
    ns.Tab.Refresh()
  end
  detail:EnableMouseWheel(true)
  detail:SetScript("OnMouseWheel", function(_, delta) detail.Wheel(delta) end)
  detail.grid = ns.ItemGrid.New(detail, 34, 43, GRID_ROW)
  detail.none = Style.Text(detail, "GameFontHighlightSmall", C.dim)
  detail.none:SetText("No items looted.")
  detail.pause = Style.Button(detail, "Pause", 100, BUTTON_H, function() ns.App.TogglePause() end)
  detail.stop = Style.Button(detail, "Stop", 100, BUTTON_H, function() ns.App.Stop() end)
  detail.fix = Style.Button(detail, "Change farm", 100, BUTTON_H, function() ns.FarmPicker.Open(detail.session) end)
  detail.reprice = Style.Button(detail, "Reprice", 100, BUTTON_H, function() ns.App.Reprice(detail.session) end)
  detail.delete = Style.Button(detail, "Delete", 100, BUTTON_H, function() askDelete(detail.session) end)
  Style.Tip(detail.fix, function() return "Change farm", { "Say what you farmed here, alone or in a group." } end)
  Style.Tip(detail.reprice, function()
    local when = ns.Game.DateText(detail.session.repricedAt)
    return "Reprice", { "Value its items again at today's prices.", when and "Last done " .. when or nil }
  end)
end

-- The page -------------------------------------------------------------------------------------

local function draw()
  local book = read.book
  refreshTiles(book)
  refreshHead()
  local s, isLive = refreshList(book)
  refreshDetail(s, isLive, book)
end

function SessionsView.Refresh()
  read = { book = ns.App.Book() }
  if farmKey and not read.book.byKey[farmKey] then farmKey = nil end -- its last Session is gone
  draw()
end

SessionsView.Reflow = draw

-- Opens the page on the saved Session `s`.
function SessionsView.Open(s)
  chosen, goTo, farmKey = s, s, nil
  toLoot(nil)
  ns.Tab.Show("sessions")
end

-- The page is come to anew: all Farms, on the running Session when there is one.
function SessionsView.Forget()
  chosen, farmKey, offset = nil, nil, 0
  toLoot(nil)
end

function SessionsView.Layout(w, h, top)
  size.w, size.h, size.top = w, h, top
  listW = BASE_LIST_W + math.floor(math.max(0, w - 2 * PAD - BASE_LIST_W - GAP - BASE_DETAIL_W) * 0.6)
  detailW = w - 2 * PAD - listW - GAP
  tiles:ClearAllPoints()
  tiles:SetPoint("TOPLEFT", PAD, -top - TILES_Y)
  tiles:SetSize(w - 2 * PAD, TILE_H)
  layoutList()
  detail:ClearAllPoints()
  detail:SetPoint("TOPLEFT", PAD + listW + GAP, -top - LIST_Y)
  detail:SetSize(detailW, h - top - LIST_Y - PAD)
end

-- How it is laid out (for the tests).
function SessionsView.Measure()
  return { listW = listW, detailW = detailW, rows = pageRows, offset = offset }
end

function SessionsView.Build(parent)
  frame, rows, headers = parent, {}, {}
  tiles = CreateFrame("Frame", nil, frame)
  tiles.list = {}
  buildList()
  buildDetail()
  frame.parts = { tiles = tiles, rows = rows, headers = headers, live = liveRow, detail = detail, list = list, bar = bar, empty = emptyText }
end
