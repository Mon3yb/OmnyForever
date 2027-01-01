-- PennyPincher: the rows under the Create Auction button of the game's Sell
-- tab: what is left after the Cut, what the vendor pays, the Margin, and below
-- them from which price on it is fine. It sits on a frame of ours that comes
-- and goes with the game's; nothing of the game's is moved.
local _, ns = ...

local Style, Text, Game = ns.Style, ns.Text, ns.Game

local Block = {}
ns.Block = Block

-- The game's columns in the Sell tab: labels end at 104, values start at 122;
-- the button starts at 85 (Blizzard_AuctionHouseSellFrame.xml).
local BUTTON_X, LABEL_RIGHT, VALUE_X, WIDTH = 85, 104, 122, 350
local GAP, ROOM = 8, 74 -- below the button; the room there when it cannot be read (goods that stack)
local GREY = { 0.63, 0.63, 0.63 }

-- block: { frame, result, from }, the side panel has the same.
function Block.Tooltip(block)
  local r = block.result
  if not r then return end
  GameTooltip:SetOwner(block.frame, "ANCHOR_BOTTOMRIGHT")
  GameTooltip:AddLine("PennyPincher", 1, 1, 1)
  GameTooltip:AddLine("Margin: what is left after the auction house's 5% cut, minus what a vendor pays.", 0.8, 0.8, 0.8, true)
  GameTooltip:AddLine("If it does not sell, the deposit is lost: " .. Text.Money(r.deposit), 0.8, 0.8, 0.8, true)
  for _, k in ipairs({ { "loss", "the vendor pays as much or more" }, { "thin", "the margin is too small for the deposit you risk" } }) do
    local c = Style.RATING[k[1]]
    GameTooltip:AddLine("|T" .. Text.ICONS[k[1]] .. ":14|t " .. k[2], c[1], c[2], c[3], true)
  end
  if block.from then GameTooltip:AddLine("Click to use the price that is fine.", 0.5, 0.8, 1, true) end
  GameTooltip:Show()
end

-- A Block for the sell frame `sell`: Block:Show(result, count, from, hint) or :Hide().
function Block.New(sell)
  local block = setmetatable({ sell = sell }, { __index = Block })
  local f = CreateFrame("Button", nil, AuctionHouseFrame)
  f:SetPoint("TOPLEFT", sell.PostButton, "BOTTOMLEFT", -BUTTON_X, -GAP)
  f:SetSize(WIDTH, ROOM)
  f:SetFrameLevel(400) -- above the sell frame's click area, below the game's dialogs (1000)
  f:SetScript("OnEnter", function() Block.Tooltip(block) end)
  f:SetScript("OnLeave", function() GameTooltip:Hide() end)
  f:SetScript("OnClick", function()
    if block.from then Game.SetPrice(sell, block.from) end
  end)
  block.frame, block.rows = f, {}
  for i = 1, 3 do
    local row = { label = Style.Text(f, "GameFontNormalSmall"), value = Style.Text(f, "GameFontHighlightSmall") }
    block.rows[i] = row
  end
  block.note = Style.Text(f, "GameFontHighlightSmall", GREY)
  block.line = Style.Text(f, "GameFontHighlightSmall")
  block.line:SetWidth(WIDTH - 16)
  block.line:SetJustifyH("LEFT")
  block.line:SetWordWrap(false)
  f:Hide()
  return block
end

-- The height free below the button: down to the sell frame's end, or to the
-- Buyout Mode box single items have there. All of it when it cannot be read.
local function room(sell)
  local top, bottom = Game.Number(sell.PostButton, "GetBottom"), Game.Number(sell, "GetBottom")
  local box = sell.BuyoutModeCheckButton
  if box and box:IsShown() then bottom = Game.Number(box, "GetTop") or bottom end
  if not top or not bottom then return ROOM end
  return top - GAP - bottom
end

-- r: a result of Margin.Of for `count`; from: the lowest good price, when r is
-- not good; hint: the text about the Usual Price, or nil.
function Block:Show(r, count, from, hint)
  local fix = Text.Fix(r, from)
  self.result, self.from = r, fix and from or nil
  local c = Style.RATING[r.rating]
  local shown, withLine, apart = Text.Fit(room(self.sell), fix ~= nil or hint ~= nil)
  local texts = Text.Rows(r, count)
  if shown == 1 then texts = { texts[3] } end
  for i, row in ipairs(self.rows) do
    local t = texts[i]
    row.label:ClearAllPoints()
    row.label:SetPoint("TOPRIGHT", self.frame, "TOPLEFT", LABEL_RIGHT, -(i - 1) * apart)
    row.value:ClearAllPoints()
    row.value:SetPoint("TOPLEFT", VALUE_X, -(i - 1) * apart)
    row.label:SetText(t and t[1] or "")
    row.value:SetText(t and t[2] or "")
  end
  local last = self.rows[#texts]
  for _, row in ipairs(self.rows) do row.value:SetTextColor(1, 1, 1) end
  last.value:SetTextColor(c[1], c[2], c[3])
  self.note:ClearAllPoints()
  self.note:SetPoint("LEFT", last.value, "RIGHT", 8, 0)
  self.note:SetText(texts[#texts][3] or "")
  local line = {}
  if fix then line[#line + 1] = "|T" .. Text.ICONS[r.rating] .. ":14|t " .. fix end
  if hint then line[#line + 1] = "|cffa0a0a0" .. hint .. "|r" end
  self.line:ClearAllPoints()
  self.line:SetPoint("TOPLEFT", 12, -#texts * apart)
  self.line:SetText(withLine and table.concat(line, "  ") or "")
  self.frame:SetHeight((#texts + (withLine and 1 or 0)) * apart)
  self.frame:Show()
end

function Block:Hide()
  self.result, self.from = nil, nil
  self.frame:Hide()
end
