-- Omny Forever: the widths of the Hub's tab buttons (pure). Each tab is its
-- label plus a margin. While they fit, the margin is roomy (28, a tab at
-- least 84 wide); with many Modules every tab gets the same smaller margin
-- so the row fits the Hub, down to MIN_PAD (beyond that the row overflows
-- rather than cut a label).
local _, ns = ...

local Tabs = {}
ns.Tabs = Tabs

Tabs.PAD, Tabs.MIN_WIDTH, Tabs.MIN_PAD = 28, 84, 10

-- labels = the label widths in tab order; room = the row's width for the
-- tabs; gap = the space between two tabs. Returns the tab widths.
function Tabs.Widths(labels, room, gap)
  local widths, total, labelsTotal = {}, 0, 0
  for i, w in ipairs(labels) do
    widths[i] = math.max(Tabs.MIN_WIDTH, w + Tabs.PAD)
    total = total + widths[i]
    labelsTotal = labelsTotal + w
  end
  local gaps = gap * math.max(0, #labels - 1)
  if total + gaps <= room then return widths end
  local pad = math.floor((room - gaps - labelsTotal) / #labels)
  pad = math.max(Tabs.MIN_PAD, math.min(Tabs.PAD, pad))
  for i, w in ipairs(labels) do widths[i] = w + pad end
  return widths
end
