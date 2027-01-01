-- YardSale: the Omny Forever Core's flat dark Style in YardSale's olive
-- (#A9B665, the colour of its TOC Title bracket), and the Marks' colours.
local _, ns = ...

ns.Style = OmnyForever.NewStyle({ accent = { 0.663, 0.714, 0.396 } })

ns.Style.MARK = { sell = { 1, 0.82, 0 }, keep = { 0.45, 0.8, 1 } }

ns.Style.LABEL = { sell = "SELL", keep = "KEEP", auto = "AUTO", boe = "BOE", worn = "WORN", set = "SET", safe = "SAFE", quest = "QUEST" }
ns.Style.MARK.auto = ns.Style.COLOR.accent
-- Kept without the player's Mark: one colour of its own, for every reason.
local KEPT = { 1, 0.62, 0.42 }
ns.Style.MARK.boe, ns.Style.MARK.worn, ns.Style.MARK.set, ns.Style.MARK.safe, ns.Style.MARK.quest = KEPT, KEPT, KEPT, KEPT, KEPT
-- The sign for a reason of Pick.Of to keep an item although its rarity may be on.
ns.Style.KEPT = { boe = "boe", worn = "worn", set = "set", setup = "set", protected = "safe", refundable = "safe", quest = "quest" }

-- The sign for an item (a key of LABEL, or nil): its Mark, and what Pick.Of says.
function ns.Style.SignOf(mark, why, stays)
  if why then return mark or "auto" end
  return mark ~= "keep" and ns.Style.KEPT[stays] or mark -- also when marked Sell: it stays
end

-- The text across an item's icon, drawn by PaintMark (a key of LABEL, or nil).
function ns.Style.MarkText(parent)
  local t = parent:CreateFontString(nil, "OVERLAY")
  if not pcall(t.SetFont, t, STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 10, "OUTLINE") then t:SetFontObject("NumberFontNormalSmall") end
  t:SetPoint("CENTER", parent, "CENTER", 0, 0)
  return t
end

function ns.Style.PaintMark(t, mark)
  local c = mark and ns.Style.MARK[mark]
  if c then
    t:SetText(ns.Style.LABEL[mark])
    t:SetTextColor(c[1], c[2], c[3])
  end
  t:SetShown(c ~= nil)
end
