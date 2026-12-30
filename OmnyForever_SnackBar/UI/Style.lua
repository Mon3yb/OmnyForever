-- SnackBar: the Omny Forever Core's flat dark Style in SnackBar's teal
-- (#2EC4B6, the colour of its TOC Title bracket), with the colours of a Buff
-- that runs out soon and of a Snack that is running low.
local _, ns = ...

ns.Style = OmnyForever.NewStyle({
  accent = { 0.180, 0.769, 0.714 },
  accentSoft = { 0.39, 0.86, 0.80 },
  input = { 0.063, 0.075, 0.094 },
  popupLine = { 0.227, 0.255, 0.298 },
  ignored = { 0.294, 0.322, 0.361 },
  negated = { 0.706, 0.278, 0.165 },
  onAccent = { 0.035, 0.106, 0.102 },
  picked = { 0.060, 0.165, 0.157 },
  warn = { 1.000, 0.616, 0.220 }, -- a Buff in its last minutes, a low count
  chip = { 0.122, 0.141, 0.173, 1 }, -- a Place in the Conditions editor
  changed = { 0.110, 0.360, 0.335, 1 }, -- the border of its "Zones..." button
  bad = { 0.902, 0.298, 0.298 }, -- a Condition without values
  empty = { 0.902, 0.298, 0.298 }, -- no Snack left in the bags
  ask = { 0.400, 0.650, 1.000 }, -- a class in the group can give the Buff instead
})
