-- Arcade: words that come, stand for a moment and go again over a table ("+12 cards", "Mrgl!", "Reshuffled"), and a
-- wash over a frame. They take no clicks and hold nobody up.
--   local s = Stamps.New(parent)        s.frame lies over all of parent; s:SetLevel(level)
--   s:Show{ text, size, color, x, y, for (seconds), after (seconds), to = { x, y } (it flies there), sub (a small word),
--           done (called when it has gone) }      x, y: its middle, from the top left corner
--   s:Flash(x, y, w, h, color)
--   s:Clear()
local _, ns = ...

local Style = ns.Style
local max, min = math.max, math.min

local Stamps = {}
Stamps.__index = Stamps
ns.Stamps = Stamps

local FLASH = 0.52

function Stamps.New(parent)
  local frame = CreateFrame("Frame", nil, parent)
  frame:SetAllPoints()
  return setmetatable({ frame = frame, free = {}, on = {}, washes = {} }, Stamps)
end

function Stamps:SetLevel(level) self.frame:SetFrameLevel(level) end

local function newWord(self)
  local f = CreateFrame("Frame", nil, self.frame)
  f:SetSize(10, 10)
  f.text = Style.Text(f, "GameFontNormalHuge", { 1, 1, 1 })
  f.text:SetPoint("CENTER")
  f.sub = Style.Text(f, "GameFontNormal", { 1, 1, 1 })
  f.sub:SetPoint("LEFT", f.text, "RIGHT", 6, -4)
  f.sub:SetFont(ns.SolitaireTable.Font(), 15, "OUTLINE")
  return f
end

local function put(f, x, y, scale, alpha)
  f:SetScale(scale)
  f:ClearAllPoints()
  f:SetPoint("CENTER", f:GetParent(), "TOPLEFT", x / scale, -y / scale)
  f:SetAlpha(alpha)
end

local function step(f, def, t)
  local share = t / def.span
  if def.to then -- it swells where it began, then goes there
    local way = max(0, (share - 0.45) / 0.55)
    way = way * way
    return put(f, def.x + (def.to[1] - def.x) * way, def.y + (def.to[2] - def.y) * way, share < 0.3 and 0.5 + share / 0.3 * 0.8 or 1.3 - 0.5 * way, min(1, share * 6))
  end
  local scale = t < 0.12 and 0.4 + t / 0.12 * 0.78 or t < 0.2 and 1.18 - (t - 0.12) / 0.08 * 0.18 or 1
  put(f, def.x, def.y, scale, min(1, t / 0.1, (def.span - t) / 0.3))
end

local function run(self, dt)
  for i = #self.on, 1, -1 do
    local f = self.on[i]
    local def = f.def
    f.t = f.t + dt
    if f.t >= def.span then
      table.remove(self.on, i)
      f:Hide()
      self.free[#self.free + 1] = f
      if def.done then def.done() end
    elseif f.t >= 0 then
      f:Show()
      step(f, def, f.t)
    end
  end
  for _, wash in ipairs(self.washes) do
    if wash.t then
      wash.t = wash.t + dt
      wash:SetAlpha(max(0, 0.75 * (wash.t < FLASH * 0.3 and wash.t / (FLASH * 0.3) or 1 - (wash.t / FLASH - 0.3) / 0.7)))
      if wash.t >= FLASH then
        wash.t = nil
        wash:Hide()
      else self.busy = true end
    end
  end
  if not self.on[1] and not self.busy then self.frame:SetScript("OnUpdate", nil) end
  self.busy = nil
end

local function start(self) self.frame:SetScript("OnUpdate", function(_, dt) run(self, dt) end) end

function Stamps:Show(def)
  local f = table.remove(self.free) or newWord(self)
  local color = def.color or { 1, 1, 1 }
  f.text:SetFont(ns.SolitaireTable.Font(), def.size or 22, "THICKOUTLINE")
  f.text:SetText(def.text)
  f.text:SetTextColor(color[1], color[2], color[3])
  f.sub:SetText(def.sub or "")
  def.span = def["for"] or 1.2
  f.def, f.t = def, -(def.after or 0)
  f:Hide()
  self.on[#self.on + 1] = f
  start(self)
end

function Stamps:Flash(x, y, w, h, color)
  local wash
  for _, one in ipairs(self.washes) do if not one.t then wash = one break end end
  if not wash then
    wash = Style.Rect(self.frame, { 1, 1, 1 }, "BACKGROUND")
    self.washes[#self.washes + 1] = wash
  end
  wash:SetVertexColor(color[1], color[2], color[3], 1)
  wash:ClearAllPoints()
  wash:SetPoint("TOPLEFT", x, -y)
  wash:SetSize(w, h)
  wash:SetAlpha(0)
  wash:Show()
  wash.t = 0
  start(self)
end

function Stamps:Clear()
  for i = #self.on, 1, -1 do
    local f = table.remove(self.on)
    f:Hide()
    self.free[#self.free + 1] = f
  end
  for _, wash in ipairs(self.washes) do
    wash.t = nil
    wash:Hide()
  end
end
