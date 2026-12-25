-- Arcade: the panel to the right of the posters, the same in the views Challenge and
-- Solo: a caption, the title with a short line, "Rules" in the corner, whatever the view puts into
-- the body, and at the same place always one big button that says what a click does, with a
-- line below and room for a second, smaller one above.
--   local p = Panel.New(parent)          p.frame, p.body, p.button, p.second, p.note
--   p:Resize(w, h)                       p.inner: the body's width, p.room: its height
--   p:Head(caption, title, blurb, rules) rules: the text of a game (Setup.lua) for "Rules", nil: none
--   p:Act(label, text, look, click)      the big button: look "go", "stop" or "off" (a dead one)
--   p:Second(label, click)               the small one above it, nil: none
--   p:Beside(label, click)               one to the right of the big button ("Cancel"), nil: none
--   p:Lines(list)                        the body as lines, nil: the view shows its own:
--       { head = "RIGHT NOW" }, { text = "...", color } (wrapped),
--       { left, right, color (of the right one), chosen, click }
--   Panel.Width(width)                   how wide a panel is in a view of that width
--   Panel.Rules(text)                    the name and the rules of a game
--   Panel.RulesButton(parent, of)        "Rules" alone, for another place
local _, ns = ...

local Style, List, Games, Setup = ns.Style, ns.List, ns.Games, ns.Setup
local C = Style.COLOR
local floor, max = math.floor, math.max

local Panel = {}
Panel.__index = Panel
ns.Panel = Panel

Panel.GAP = 16 -- between the posters and the panel
local SHARE, MIN = 0.36, 286
local INSET, BUTTON_H, SECOND_H = 14, 36, 24
local BODY_BOTTOM = 88 -- the big button and the note under it
local ROW_H, HEAD_H = 21, 21
local INK, STOP = { 0.063, 0.125, 0.173 }, { 0.208, 0.235, 0.275 }

function Panel.Width(width) return max(MIN, floor((width - Panel.GAP) * SHARE)) end

-- Class Duel has no rules window; its short version for the panel.
local CARD_RULES = {
  "Both pick a class, then one card each Round, in secret. Then both cards are revealed.",
  "Attack beats Control, Control beats Block, Block beats Attack. A Focus is weak to Attacks.",
  "Who falls first loses. After Round 15 more health wins.",
}
local ALONE = {
  klondike = function() return "Klondike", ns.Solitaire.RULES end,
  spider = function() return "Spider", ns.Spider.RULES end,
  daily = function() return "Daily Solitaire", ns.Daily.RULES end,
  ["side:tictactoe"] = function() return Games.Get("tictactoe").name, Games.SIDE_WORDS.tictactoe.RULES end, -- a series without end
}

function Panel.Rules(text)
  if ALONE[text] then return ALONE[text]() end
  local key, set = Setup.Read(text)
  local forAll = ns.Tables.GAMES[key]
  if forAll then return forAll.name, forAll.Rules(set) end
  return Games.Get(text).name, Games.Get(text).RULES or CARD_RULES
end

-- "Rules" to hover: of() gives the text of the game. The caller places it.
function Panel.RulesButton(parent, of)
  local rules = CreateFrame("Button", nil, parent)
  rules:SetSize(40, 18)
  local label = Style.Text(rules, "GameFontHighlightSmall", C.dim)
  label:SetPoint("RIGHT", -4, 0)
  label:SetText("Rules")
  rules:SetScript("OnEnter", function(button)
    label:SetTextColor(C.accent[1], C.accent[2], C.accent[3])
    local name, lines = Panel.Rules(of())
    GameTooltip:SetOwner(button, "ANCHOR_BOTTOMRIGHT")
    GameTooltip:SetText(name, C.accent[1], C.accent[2], C.accent[3])
    for _, line in ipairs(lines) do GameTooltip:AddLine(line, C.text[1], C.text[2], C.text[3], true) end
    GameTooltip:Show()
  end)
  rules:SetScript("OnLeave", function()
    label:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
    GameTooltip:Hide()
  end)
  return rules
end

function Panel.New(parent)
  local f = CreateFrame("Frame", nil, parent)
  f:SetPoint("BOTTOMRIGHT")
  Style.Fill(f, C.panel)
  Style.Border(f, C.line)
  local self = setmetatable({ frame = f, rows = {} }, Panel)
  self.caption = Style.Text(f, "GameFontNormalSmall", C.accent)
  self.caption:SetPoint("TOPLEFT", INSET, -14)
  self.title = Style.Text(f, "GameFontHighlightLarge", C.text)
  self.title:SetPoint("TOPLEFT", INSET, -30)
  self.title:SetJustifyH("LEFT")
  self.title:SetWordWrap(false)
  self.blurb = Style.Text(f, "GameFontHighlightSmall", C.dim)
  self.blurb:SetPoint("TOPLEFT", INSET, -54)
  self.blurb:SetJustifyH("LEFT")
  self.blurb:SetJustifyV("TOP")
  self.rules = Panel.RulesButton(f, function() return self.rulesOf end)
  self.rules:SetPoint("TOPRIGHT", -INSET + 4, -10)
  self.body = CreateFrame("Frame", nil, f)

  local function run(b) if b.click then b.click() end end
  self.button = Style.PrimaryButton(f, "", 10, BUTTON_H, run)
  self.button:SetPoint("BOTTOMLEFT", INSET, 44)
  self.beside = Style.Button(f, "", 64, BUTTON_H, run)
  self.beside:SetPoint("BOTTOMRIGHT", -INSET, 44)
  self.beside:Hide()
  self.second = Style.Button(f, "", 10, SECOND_H, run)
  self.second:SetPoint("BOTTOMLEFT", INSET, 44 + BUTTON_H + 6)
  self.second:Hide()
  self.note = Style.Text(f, "GameFontHighlightSmall", C.dim)
  self.note:SetPoint("TOPLEFT", f, "BOTTOMLEFT", INSET, 38)
  self.note:SetJustifyH("LEFT")
  return self
end

function Panel:Resize(w, h)
  self.w, self.h, self.inner = w, h, w - 2 * INSET
  self.frame:SetSize(w, h)
  self.title:SetWidth(self.inner)
  self.blurb:SetWidth(self.inner)
  self.note:SetWidth(self.inner)
  self.second:SetSize(self.inner, SECOND_H)
  self.button:SetSize(self.inner - (self.beside:IsShown() and 68 or 0), BUTTON_H)
  self:_place()
end

-- The body starts below the head, a line of blurb or two.
function Panel:_place()
  local top = 66 + floor(self.blurb:GetStringHeight() or 12)
  if (self.blurb:GetText() or "") == "" then top = 60 end
  if top == self.top and self.room == self.h - top - BODY_BOTTOM then return end
  self.top, self.room = top, self.h - top - BODY_BOTTOM
  self.body:ClearAllPoints()
  self.body:SetPoint("TOPLEFT", INSET, -top)
  self.body:SetSize(self.inner, self.room)
end

function Panel:Head(caption, title, blurb, rules)
  self.caption:SetText(caption)
  self.title:SetText(title)
  self.blurb:SetText(blurb or "")
  self.rulesOf = rules
  self.rules:SetShown(rules ~= nil)
  self:_place()
end

function Panel:Act(label, text, look, click)
  local b = self.button
  b.click = click
  b.label:SetText(label)
  self.note:SetText(text or "")
  if b.look == look then return end
  b.look = look
  if b.SetEnabled then b:SetEnabled(look ~= "off") end
  local fill, ink = look == "go" and C.accent or STOP, look == "go" and INK or look == "off" and C.dim or C.text
  b.fill:SetVertexColor(fill[1], fill[2], fill[3], 1)
  b.label:SetTextColor(ink[1], ink[2], ink[3])
end

function Panel:Second(label, click)
  self.second:SetShown(label ~= nil)
  self.second.label:SetText(label or "")
  self.second.click = click
end

function Panel:Beside(label, click)
  self.beside:SetShown(label ~= nil)
  self.beside.label:SetText(label or "")
  self.beside.click = click
  self.button:SetSize(self.inner - (label and 68 or 0), BUTTON_H)
end

-- The body as lines ---------------------------------------------------------------------------------

local function newRow(self)
  local row = CreateFrame("Button", nil, self.body)
  List.Choice(row, 1)
  row.words = Style.Text(row, "GameFontHighlightSmall", C.dim)
  row.words:SetPoint("TOPLEFT", 0, -2)
  row.words:SetJustifyH("LEFT")
  row.words:SetSpacing(3)
  row.head = Style.Text(row, "GameFontNormalSmall", C.dim)
  row.head:SetPoint("BOTTOMLEFT", 0, 4)
  row:SetScript("OnClick", function(b) if b.click then b.click() end end)
  self.rows[#self.rows + 1] = row
  return row
end

function Panel:Lines(list)
  local y = 0
  for i, item in ipairs(list or {}) do
    local row = self.rows[i] or newRow(self)
    row.click = item.click
    row:EnableMouse(item.click ~= nil)
    row.words:SetShown(item.text ~= nil)
    row.head:SetText(item.head or "")
    row.left:SetText(item.left or "")
    row:SetRight(item.right or "", item.color or C.dim)
    row:SetChosen(item.chosen == true)
    local h = item.head and HEAD_H + (y > 0 and 6 or 0) or ROW_H
    if item.text then
      local ink = item.color or C.dim
      row.words:SetWidth(self.inner)
      row.words:SetText(item.text)
      row.words:SetTextColor(ink[1], ink[2], ink[3])
      h = floor(row.words:GetStringHeight() or 12) + 9
    end
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", 0, -y)
    row:SetSize(self.inner, h)
    row:SetShown(y + h <= self.room + 4) -- what does not fit any more is left out
    y = y + h
  end
  for i = #(list or {}) + 1, #self.rows do self.rows[i]:Hide() end
end
