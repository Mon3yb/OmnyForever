-- GoldDigger: "What did you farm?", a popup over the tab that puts a saved
-- Session right: the likely places as buttons, a name of one's own, alone
-- or in a group.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local FarmPicker = {}
ns.FarmPicker = FarmPicker

local W, H, IN, MOST = 420, 268, 18, 9
local popup
local session, name, group
local readAs -- the place the Session is read as

local function choice(parent, width, onClick)
  local b = Style.Area(parent, onClick, true)
  b:SetSize(width, 24)
  b.label = Style.Text(b, "GameFontHighlightSmall", C.text)
  b.label:SetPoint("CENTER")
  b.label:SetWidth(width - 8)
  b.label:SetWordWrap(false)
  return b
end

local function refresh()
  for _, b in ipairs(popup.places) do b:SetChosen(b.place ~= nil and b.place == name) end
  popup.alone:SetChosen(group == false)
  popup.grouped:SetChosen(group == true)
end

local function buildOwn(box)
  local own = CreateFrame("EditBox", nil, box)
  own:SetSize(W - 2 * IN, 24)
  own:SetPoint("TOPLEFT", IN, -154)
  own:SetAutoFocus(false)
  own:SetFontObject(GameFontHighlightSmall)
  own:SetTextInsets(8, 8, 0, 0)
  own:SetMaxLetters(32)
  Style.Fill(own, C.bg)
  Style.Border(own, C.line)
  own.hint = Style.Text(own, "GameFontHighlightSmall", C.faint)
  own.hint:SetPoint("LEFT", 8, 0)
  own.hint:SetText("Or a name of your own")
  own:SetScript("OnTextChanged", function(self, byHand)
    local text = self:GetText() or ""
    self.hint:SetShown(text == "")
    if text:match("%S") then name = text
    elseif byHand then name = readAs -- erased again
    else return end
    refresh()
  end)
  own:SetScript("OnEscapePressed", function() popup:Hide() end)
  own:SetScript("OnEnterPressed", function() FarmPicker.Done() end)
  return own
end

function FarmPicker.Build(page)
  popup = CreateFrame("Frame", nil, page)
  popup:SetAllPoints()
  popup:SetFrameLevel((page:GetFrameLevel() or 0) + 20)
  popup:EnableMouse(true)
  popup:EnableMouseWheel(true)
  popup:SetScript("OnMouseWheel", function() end)
  Style.Fill(popup, { 0, 0, 0, 0.55 })
  local box = CreateFrame("Frame", nil, popup)
  box:SetSize(W, H)
  box:SetPoint("CENTER", 0, 10)
  Style.Fill(box, C.panel)
  Style.Border(box, C.accent)
  Style.Line(box, 15, C.text, IN, 16):SetText("What did you farm?")
  popup.note = Style.Line(box, "GameFontHighlightSmall", C.dim, IN, 38, W - 2 * IN)
  popup.places = {}
  local width = (W - 2 * IN - 12) / 3
  for i = 1, MOST do
    local b = choice(box, width, function(self)
      name = self.place
      popup.own:SetText("")
      popup.own:ClearFocus()
      refresh()
    end)
    b:SetPoint("TOPLEFT", IN + (i - 1) % 3 * (width + 6), -60 - math.floor((i - 1) / 3) * 30)
    popup.places[i] = b
  end
  popup.own = buildOwn(box)
  popup.alone = choice(box, 90, function() group = false; refresh() end)
  popup.alone:SetPoint("TOPLEFT", IN, -190)
  popup.alone.label:SetText("Alone")
  popup.grouped = choice(box, 90, function() group = true; refresh() end)
  popup.grouped:SetPoint("LEFT", popup.alone, "RIGHT", 6, 0)
  popup.grouped.label:SetText("In a group")
  popup.done = Style.PrimaryButton(box, "Done", 110, 24, function() FarmPicker.Done() end)
  popup.done:SetPoint("BOTTOMRIGHT", -IN, 14)
  popup.cancel = Style.Button(box, "Cancel", 90, 24, function() popup:Hide() end)
  popup.cancel:SetPoint("RIGHT", popup.done, "LEFT", -6, 0)
  popup.back = Style.Button(box, "As recorded", 100, 24, function()
    popup:Hide()
    ns.App.FixFarm(session)
  end)
  popup.back:SetPoint("BOTTOMLEFT", IN, 14)
  Style.Tip(popup.back, function() return "As recorded", { "Takes your choice back: read from the loot again." } end)
  popup:SetScript("OnHide", function() popup.own:ClearFocus() end)
  popup:Hide()
  page.farmPicker = popup
end

function FarmPicker.Done()
  popup:Hide()
  ns.App.FixFarm(session, name, group)
end

-- Asks what the saved Session `s` farmed.
function FarmPicker.Open(s)
  local r = ns.App.Reading(s)
  session, readAs, group = s, r.legs[1].place, r.legs[1].group
  name = readAs
  popup.note:SetText(string.format("%s, %s, %s%s", ns.Game.DateText(s.startedAt or s.stoppedAt) or "no date",
    ns.Format.Duration(r.time), Style.Short(r.haul), type(s.zone) == "string" and ", started in " .. s.zone or ""))
  local places = ns.Farm.Choices(s, ns.App.Book(), MOST)
  for i, b in ipairs(popup.places) do
    b.place = places[i]
    b.label:SetText(places[i] or "")
    b:SetShown(places[i] ~= nil)
  end
  popup.own:SetText("")
  popup.back:SetShown(r.fixed == true)
  refresh()
  popup:Show()
end

function FarmPicker.Hide() popup:Hide() end
