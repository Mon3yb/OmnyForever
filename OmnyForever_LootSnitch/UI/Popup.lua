-- LootSnitch: the Popup in the middle top of the screen. The Join Popup (the
-- group's Loot Rules, 8 s, a soft click) or the Change Popup (only what
-- changed; with the Alarm a red frame and the raid warning sound, 20 s).
-- The Sound setting off: no sound at all. A notice, not a question: strata
-- HIGH. Dragged by its title bar or moved with the Hub's Move… and Edit
-- layout; its place is kept in LootSnitchDB.popup. The x closes it.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local Popup = {}
ns.Popup = Popup

Popup.INFO_SECONDS = 8
Popup.ALARM_SECONDS = 20
local WIDTH, PAD, TITLE_H = 280, 12, 34

local frame, title, body, fill, border

-- The Popup's anchor for the Hub's Move… and Edit layout; restore puts it at
-- its saved place, else the top of the screen.
local restore = OmnyForever.RegisterWindowAnchor("LootSnitch", "popup", "Loot rules popup", C.accent,
  function() return LootSnitchDB end, function() return frame end, WIDTH, 90, "TOP", -160)

local function savePlace()
  if type(LootSnitchDB) ~= "table" then return end
  local point, _, relPoint, x, y = frame:GetPoint(1)
  LootSnitchDB.popup = { point = point, relPoint = relPoint, x = x, y = y }
end

-- The title bar: the heading's strip, the only place to drag the Popup by.
local function titleBar()
  local bar = CreateFrame("Frame", nil, frame)
  bar:SetPoint("TOPLEFT"); bar:SetPoint("TOPRIGHT"); bar:SetHeight(TITLE_H)
  bar:EnableMouse(true)
  bar:RegisterForDrag("LeftButton")
  bar:SetScript("OnDragStart", function() frame:StartMoving() end)
  bar:SetScript("OnDragStop", function()
    frame:StopMovingOrSizing()
    frame:SetUserPlaced(false) -- LootSnitchDB keeps the place, not the layout cache
    savePlace()
  end)
  return bar
end

local function build()
  frame = CreateFrame("Frame", "OmnyLootSnitchPopup", UIParent)
  frame:SetSize(WIDTH, 90)
  frame:SetFrameStrata("HIGH")
  frame:SetClampedToScreen(true)
  frame:SetMovable(true)
  frame:EnableMouse(true)
  frame:Hide()
  fill = Style.Fill(frame, C.bg)
  border = Style.Border(frame, C.line)
  local bar = titleBar()
  title = Style.Text(frame, "GameFontNormalLarge", C.text)
  title:SetPoint("TOP", 0, -PAD)
  body = Style.Text(frame, "GameFontHighlight", C.text)
  body:SetPoint("TOP", title, "BOTTOM", 0, -8)
  body:SetWidth(WIDTH - 2 * PAD)
  body:SetJustifyH("CENTER")
  local close = Style.CloseButton(frame, function() frame:Hide() end)
  close:SetPoint("TOPRIGHT", 0, 0)
  close:SetFrameLevel((bar:GetFrameLevel() or 0) + 1)
  frame:SetScript("OnUpdate", function(self, elapsed)
    if not self.remaining then return end
    self.remaining = self.remaining - elapsed
    if self.remaining <= 0 then
      self.remaining = nil
      self:Hide()
    end
  end)
end

-- Puts the Popup at its saved place (LootSnitchDB.popup), else the default.
function Popup.Place()
  if not frame then build() end
  restore()
end

-- Shows the Popup: `alarm` makes it the red Change Popup with the raid
-- warning sound; `quiet` leaves out every sound (the Sound setting off).
function Popup.Show(alarm, heading, text, quiet)
  if not frame then build() end
  if alarm then
    title:SetText("|cffff3333" .. heading .. "|r")
    fill:SetVertexColor(C.alarmBg[1], C.alarmBg[2], C.alarmBg[3], C.alarmBg[4])
    border(C.alarm[1], C.alarm[2], C.alarm[3])
    frame.remaining = Popup.ALARM_SECONDS
  else
    title:SetText(heading)
    fill:SetVertexColor(C.bg[1], C.bg[2], C.bg[3], C.bg[4])
    border(C.accent[1], C.accent[2], C.accent[3])
    frame.remaining = Popup.INFO_SECONDS
  end
  if not quiet then ns.Game.PlaySound(alarm) end
  body:SetText(text)
  frame:SetHeight((title:GetStringHeight() or 16) + (body:GetStringHeight() or 14) + 2 * PAD + 10)
  frame:Show()
end

function Popup.IsShown()
  return frame ~= nil and frame:IsShown()
end
