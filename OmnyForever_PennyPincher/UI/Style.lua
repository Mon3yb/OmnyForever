-- PennyPincher: the Omny Forever Core's flat dark Style in PennyPincher's
-- copper (#D08770, the colour of its TOC Title bracket), and the colours of
-- the ratings.
local _, ns = ...

ns.Style = OmnyForever.NewStyle({ accent = { 0.816, 0.529, 0.439 } })

ns.Style.RATING = { loss = { 1, 0.45, 0.38 }, thin = { 1, 0.75, 0.28 }, good = { 0.45, 0.84, 0.6 } }
