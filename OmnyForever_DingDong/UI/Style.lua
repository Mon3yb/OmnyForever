-- DingDong: the Omny Forever Core's flat dark Style in DingDong's azure
-- (#4FA3FF, the colour of its TOC Title bracket), with the colours the
-- Conditions grid and the zone picker need, and the Alarm's red.
local _, ns = ...

ns.Style = OmnyForever.NewStyle({
  accent = { 0.310, 0.639, 1.000 },
  accentSoft = { 0.612, 0.796, 1.000 },
  onAccent = { 0.024, 0.094, 0.173 },
  picked = { 0.090, 0.165, 0.251 },
  ignored = { 0.294, 0.322, 0.361 },
  negated = { 0.706, 0.278, 0.165 },
  input = { 0.063, 0.075, 0.094 },
  popupLine = { 0.227, 0.255, 0.298 },
  bad = { 1.000, 0.361, 0.302 }, -- a Condition without a value
  alarm = { 1.000, 0.230, 0.230 },
  alarmBg = { 0.190, 0.016, 0.024, 0.95 },
})

-- An icon of Book.ICONS as a texture path.
function ns.IconPath(name) return "Interface\\Icons\\" .. name end
