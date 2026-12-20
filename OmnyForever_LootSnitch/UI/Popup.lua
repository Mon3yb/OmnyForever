-- LootSnitch: the Popup in the middle top of the screen. The Join Popup (the
-- group's Loot Rules, 8 s, a soft click) or the Change Popup (only what
-- changed; with the Alarm a red frame and the raid warning sound, 20 s).
-- The Sound setting off: no sound at all.
-- Dragged anywhere, its place is kept in LootSnitchDB; the x closes it.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local Popup = {}
ns.Popup = Popup

Popup.INFO_SECONDS = 8
Popup.ALARM_SECONDS = 20
local WIDTH, PAD = 280, 12

local frame, title, body, fill, border

local function build()
  frame = CreateFrame("Frame", "OmnyLootSnitchPopup", UIParent)
  frame:SetSize(WIDTH, 90)
  frame:SetFrameStrata("DIALOG")
  frame:SetClampedToScreen(true)
  frame:SetMovable(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:Hide()
  fill = Style.Fill(frame, C.bg)
  border = Style.Border(frame, C.line)
  title = Style.Text(frame, "GameFontNormalLarge", C.text)
  title:SetPoint("TOP", 0, -PAD)
  body = Style.Text(frame, "GameFontHighlight", C.text)
  body:SetPoint("TOP", title, "BOTTOM", 0, -8)
  body:SetWidth(WIDTH - 2 * PAD)
  body:SetJustifyH("CENTER")
  local close = Style.Button(frame, "x", 18, 18, function() frame:Hide() end)
  close:SetPoint("TOPRIGHT", -4, -4)
  frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
  frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local point, _, relPoint, x, y = self:GetPoint()
    ns.App.SavePlace(point, relPoint, x, y)
  end)
  frame:SetScript("OnUpdate", function(self, elapsed)
    if not self.remaining then return end
    self.remaining = self.remaining - elapsed
    if self.remaining <= 0 then
      self.remaining = nil
      self:Hide()
    end
  end)
end

-- Puts the Popup at its saved place (db = LootSnitchDB).
function Popup.Place(db)
  if not frame then build() end
  frame:ClearAllPoints()
  frame:SetPoint(db.point, UIParent, db.relPoint, db.x, db.y)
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
