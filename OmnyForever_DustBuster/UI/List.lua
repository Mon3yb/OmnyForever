-- DustBuster: a scrolling list of rows of one height, with the Core's scroll
-- bar beside it. A row may take several lines (span): a Disenchant's odds
-- take two. Only what fits is drawn; the wheel or the bar scrolls by line.
local _, ns = ...

local Style = ns.Style

local List = {}
ns.List = List

local BAR_W = 4
List.BAR_ROOM = 12 -- what the rows leave free at the right

-- A list in `parent` with lines `lineH` high. kinds = { [kind] = { build =
-- function(frame) -> row, fill = function(row, item, width) } }: a row frame
-- is a child of the list. list:Set(items) with items { { kind, span (default
-- 1), ... }, ... }; list:Place(x, y, w, h) from the parent's top left.
function List.New(parent, lineH, kinds)
  local frame = CreateFrame("Frame", nil, parent)
  frame:SetClipsChildren(true)
  local list = { frame = frame, first = 0 }
  local pool, items, starts, total, width, height = {}, {}, {}, 0, 0, 0
  local draw
  local bar = Style.ScrollBar(parent, BAR_W, 10, function(n) list.first = n; draw() end)
  list.bar = bar

  local function row(kind, n)
    pool[kind] = pool[kind] or {}
    local r = pool[kind][n]
    if not r then
      r = kinds[kind].build(frame)
      pool[kind][n] = r
    end
    return r
  end

  function draw()
    local visible = math.max(1, math.floor(height / lineH))
    list.first = math.max(0, math.min(list.first, total - visible))
    local used = {}
    for i, item in ipairs(items) do
      local at, span = starts[i] - list.first, item.span or 1
      if at + span > 0 and at < visible then
        used[item.kind] = (used[item.kind] or 0) + 1
        local r = row(item.kind, used[item.kind])
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", 0, -at * lineH)
        r:SetSize(width - List.BAR_ROOM, span * lineH)
        r.item = item
        kinds[item.kind].fill(r, item, width - List.BAR_ROOM)
        r:Show()
      end
    end
    for kind, rows in pairs(pool) do
      for n = (used[kind] or 0) + 1, #rows do rows[n]:Hide() end
    end
    bar:SetView(list.first, visible, total, math.max(10, visible * lineH))
  end

  frame:EnableMouseWheel(true)
  frame:SetScript("OnMouseWheel", function(_, delta)
    list.first = list.first - delta * 2
    draw()
  end)

  function list:Set(new)
    items, starts, total = new, {}, 0
    for i, item in ipairs(items) do
      starts[i] = total
      total = total + (item.span or 1)
    end
    draw()
  end

  function list:Place(x, y, w, h)
    width, height = w, h
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    frame:SetSize(w - List.BAR_ROOM, h)
    bar:ClearAllPoints()
    bar:SetPoint("TOPLEFT", parent, "TOPLEFT", x + w - BAR_W, -y)
    draw()
  end

  return list
end
