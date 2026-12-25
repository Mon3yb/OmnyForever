-- Arcade: what lies over the cards of a Solitaire or Racing Demon table: a veil that keeps
-- the mouse from what is behind it, with a big word (countdown) or a card (question, rules,
-- result) on it, and the toast, a line at the bottom for a few seconds.
--
--   local o = Overlay.New(parent, onClose)   onClose: what the card's Close button does
--   o:Big(text, sub), o:Card(card), o:Hide(), o:IsShown()
--       card: { title, color, text, width, main, onMain, other, onOther, close (also a Close button) };
--       main without onMain is a dead button that says what is waited for; faces { names }: two of them stand beside the
--       title, more in a row below it; gain (App.GainOf): what it has brought, below the text
--   o:Rules(name, rules, onMain)             the card with a game's rules
--   o:Say(text, bad), o:Quiet(), o:Tick(now) the toast
--   o:SetLevel(level)                        frame level of the veil; the toast is 5 above
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR
local floor, max = math.floor, math.max

local Overlay = {}
Overlay.__index = Overlay
ns.Overlay = Overlay

local SAY_FOR = 4
local STOP = { 0.208, 0.235, 0.275 }

function Overlay.New(parent, onClose)
  local veil = CreateFrame("Frame", nil, parent)
  veil:SetAllPoints()
  veil:EnableMouse(true)
  veil.fill = Style.Fill(veil, { 0.04, 0.05, 0.09, 1 })
  veil.big = Style.Text(veil, "GameFontNormalHuge", C.accent)
  veil.big:SetPoint("CENTER", 0, 24)
  veil.big:SetFont(ns.SolitaireTable.Font(), 72, "")
  veil.sub = Style.Text(veil, "GameFontHighlight", C.text)
  veil.sub:SetPoint("CENTER", 0, -36)
  veil:Hide()
  local card = CreateFrame("Frame", nil, veil)
  card:SetPoint("CENTER", 0, 0)
  Style.Fill(card, C.bg)
  Style.Border(card, C.accent, "OVERLAY")
  card.title = Style.Text(card, "GameFontNormalHuge", C.text)
  card.title:SetPoint("TOP", 0, -18)
  card.body = Style.Text(card, "GameFontHighlight", C.text)
  card.body:SetPoint("TOP", 0, -52)
  card.body:SetSpacing(4)
  card.faces, card.gain = ns.Gain.Faces(card), ns.Gain.New(card)
  local function run(self) if self.go then self.go() end end
  card.main = Style.PrimaryButton(card, "", 140, 26, run)
  card.other = Style.Button(card, "", 120, 26, run)
  card.close = Style.Button(card, "Close", 90, 26, onClose)
  local toast = CreateFrame("Frame", nil, parent)
  toast:SetPoint("BOTTOM", 0, 12)
  toast:SetHeight(26)
  Style.Fill(toast, C.bg)
  toast.border = Style.Border(toast, C.accent)
  toast.text = Style.Text(toast, "GameFontHighlight", C.text)
  toast.text:SetPoint("CENTER")
  toast:Hide()
  return setmetatable({ veil = veil, card = card, toast = toast }, Overlay)
end

function Overlay:SetLevel(level)
  self.veil:SetFrameLevel(level)
  self.card:SetFrameLevel(level + 2)
  self.toast:SetFrameLevel(level + 5)
end

function Overlay:IsShown() return self.veil:IsShown() end
function Overlay:Hide() self.veil:Hide() end

local function show(self, alpha, big, sub)
  self.veil.fill:SetAlpha(alpha)
  self.veil.big:SetText(big or "")
  self.veil.sub:SetText(sub or "")
  self.veil:Show()
end

-- A big word over the empty table.
function Overlay:Big(text, sub)
  self.card:Hide()
  show(self, 0.88, text, sub)
end

local function place(button, label, go, x)
  button:SetShown(label ~= nil)
  if not label then return end
  button.label:SetText(label)
  button.go = go
  button:ClearAllPoints()
  button:SetPoint("BOTTOM", x, 16)
end

function Overlay:Card(def)
  local card, width, aside = self.card, def.width or 340, def.close and 48 or 0
  local names = def.faces or {}
  local pair, top = #names == 2, #names > 2 and 52 + ns.Gain.SMALL + 14 or 52
  if pair then card.faces:Pair(names[1], names[2]) elseif names[1] then card.faces:Row(names, 50) else card.faces:Hide() end
  card.title:SetText(def.title)
  card.title:SetTextColor(def.color[1], def.color[2], def.color[3])
  card.body:SetPoint("TOP", 0, -top)
  card.body:SetWidth(width - (pair and 144 or 48))
  card.body:SetJustifyH(width >= 480 and "LEFT" or "CENTER")
  card.body:SetText(def.text)
  place(card.main, def.main, def.onMain, def.other and -66 - aside or 0)
  local fill, ink = def.onMain and C.accent or STOP, def.onMain and { 0.063, 0.125, 0.173 } or C.dim
  card.main.fill:SetVertexColor(fill[1], fill[2], fill[3], 1)
  card.main.label:SetTextColor(ink[1], ink[2], ink[3])
  place(card.other, def.other, def.onOther, 76 - aside)
  card.close:SetShown(def.close == true)
  card.close:ClearAllPoints()
  card.close:SetPoint("BOTTOM", 143, 16)
  local height = top + max(16, floor(card.body:GetStringHeight() or 16))
  local more = card.gain:Set(def.gain, math.min(290, width - 48))
  if more > 0 then
    card.gain.frame:SetPoint("TOP", 0, -height - 14)
    height = height + 14 + more
  end
  card:SetSize(width, height + (def.main and 62 or 22))
  card:Show()
  show(self, 0.55)
end

function Overlay:Rules(name, rules, onMain)
  local lines = {}
  for i, rule in ipairs(rules) do lines[i] = "|cff8a94a1" .. i .. ".|r  " .. rule end
  self:Card({ title = name, color = C.accent, text = table.concat(lines, "\n"), width = 480, main = "Got it", onMain = onMain })
end

function Overlay:Say(text, bad)
  local color = bad and C.amber or C.accent
  self.toast.border(color[1], color[2], color[3], 1)
  self.toast.text:SetText(text)
  self.toast:SetWidth(floor(self.toast.text:GetStringWidth() or 200) + 24)
  self.toast:Show()
  self.sayUntil = ns.Game.Now() + SAY_FOR
end

function Overlay:Quiet()
  self.sayUntil = nil
  self.toast:Hide()
end

function Overlay:Tick(now)
  if self.sayUntil and now >= self.sayUntil then self:Quiet() end
end
