-- Arcade: the title bar of a game night, the same on its own window and on every window a game of it is played in, so all
-- of them look like one: Play, Players, Tonight, and Leave. The windows stand at the same place (App.Stand).
--   local nb = NightBar.New(frame, bar, title, right, next)   bar: the window's title bar; title: its text, which gives way;
--                              right, next: the buttons Leave stands between; next follows right when it is not there
--   nb:Refresh(on, tab)        on: the window shows something of a night now; tab: "play", "players", "tonight"
--   nb:AskLeave()              the question before leaving, where one is needed; nb.box is its frame
--   NightBar.MyTurn()          the seconds I have left while a round waits for me, nil: it does not
local _, ns = ...

local Style, Art, Tables = ns.Style, ns.Art, ns.Tables
local C = Style.COLOR
local floor, max = math.floor, math.max

local Bar = {}
Bar.__index = Bar
ns.NightBar = Bar

local TABS = { { "play", "Play" }, { "players", "Players" }, { "tonight", "Tonight" } }
local GOLD = { 1, 0.878, 0.392 }
local BOX_W, SURE_FOR = 300, 4

local function App() return ns.App end

function Bar.MyTurn()
  local t = App().tables
  local m = t and t:Match()
  if not m or m.key ~= "murlocs" or not m.me or m.away or m.quit or m.over or t:Countdown() > 0 then return nil end
  return ns.MurlocCards.Due(m.st) == m.me and max(0, math.ceil(t:Left())) or nil
end

-- What the box says about leaving now.
local function terms()
  local t = App().tables
  local T, heir, lines = t:Table(), t:Heir(), {}
  if heir then lines[1] = Style.Short(heir) .. " will host. Everybody else stays." end
  if t:Playing() then lines[#lines + 1] = "A dummy plays on for you in this round." end
  if T and T.mine and not heir and lines[1] then lines[#lines + 1] = "Nobody else is here: that ends the night." end
  return table.concat(lines, "\n"), heir
end

local function newBox(self, frame)
  local box = CreateFrame("Frame", nil, frame)
  box:SetWidth(BOX_W)
  box:EnableMouse(true)
  Style.Fill(box, C.bg)
  Style.Border(box, C.accent)
  box.text = Style.Text(box, "GameFontHighlight", C.text)
  box.text:SetPoint("TOPLEFT", 12, -12)
  box.text:SetWidth(BOX_W - 24)
  box.text:SetJustifyH("LEFT")
  box.text:SetSpacing(3)
  box.leave = Style.PrimaryButton(box, "Leave", 134, 28, function()
    box:Hide()
    App().LeaveNight()
  end)
  box.stay = Style.Button(box, "Stay", 134, 28, function() box:Hide() end)
  box.leave:SetPoint("TOPLEFT", box.text, "BOTTOMLEFT", 0, -12)
  box.stay:SetPoint("LEFT", box.leave, "RIGHT", 8, 0)
  local all = CreateFrame("Button", nil, box) -- a line of text, no button to hit by mistake
  all.label = Style.Text(all, "GameFontHighlightSmall", C.dim)
  all.label:SetPoint("LEFT")
  all:SetHeight(18)
  all:SetPoint("TOPLEFT", box.leave, "BOTTOMLEFT", 0, -10)
  all:SetScript("OnClick", function()
    if not box.sure then
      box.sure = ns.Game.Now()
      return self:_box()
    end
    box:Hide()
    App().EndNight()
  end)
  all:SetScript("OnEnter", function() all.label:SetTextColor(C.low[1], C.low[2], C.low[3]) end)
  all:SetScript("OnLeave", function() all.label:SetTextColor(C.dim[1], C.dim[2], C.dim[3]) end)
  box.all = all
  box:Hide()
  return box
end

function Bar.New(frame, bar, title, right, next)
  local self = setmetatable({ frame = frame, bar = bar, title = title, right = right, next = next, tabs = {} }, Bar)
  self.name = Style.Text(bar, "GameFontNormal", C.accent)
  self.name:SetPoint("LEFT", 12, 0)
  self.name:SetText("Game Night")
  for i, def in ipairs(TABS) do
    local b = CreateFrame("Button", nil, bar)
    b.key, b.word = def[1], def[2]
    b.label = Style.Text(b, "GameFontHighlight", C.dim)
    b.label:SetPoint("CENTER")
    b.line = Style.Rect(b, C.accent, "ARTWORK")
    b.line:SetPoint("BOTTOMLEFT")
    b.line:SetPoint("BOTTOMRIGHT")
    b.line:SetHeight(2)
    Style.Highlight(b, 0.08)
    b:SetScript("OnClick", function() App().NightTab(b.key) end)
    self.tabs[i] = b
  end
  self.leave = Style.Button(bar, "Leave", 64, 22, function() self:AskLeave() end)
  self.leave.label:ClearAllPoints()
  self.leave.label:SetPoint("CENTER", 8, 0)
  local door = self.leave:CreateTexture(nil, "ARTWORK")
  Art.Set(door, "Act_door")
  door:SetSize(16, 16)
  door:SetPoint("LEFT", 5, 0)
  self.leave:SetPoint("RIGHT", right, "LEFT", -4, 0)
  self.box = newBox(self, frame)
  self.box:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", -6, -2)
  return self
end

function Bar:_box()
  local box, text, heir = self.box, terms()
  if box.sure and ns.Game.Now() - box.sure > SURE_FOR then box.sure = nil end
  box.text:SetText(text)
  box.all:SetShown(heir ~= nil)
  box.all.label:SetText(box.sure and "Sure? Click again to end it for all " .. #App().tables:Table().seats or "End the night for everybody")
  box.all:SetWidth(floor(box.all.label:GetStringWidth() or 160) + 4)
  box:SetHeight(12 + floor(box.text:GetStringHeight() or 14) + 12 + 28 + (heir and 38 or 12))
end

function Bar:AskLeave()
  if self.box:IsShown() then return self.box:Hide() end
  local text = terms()
  if text == "" then return App().LeaveNight() end
  self.box.sure = nil
  self.box:SetFrameLevel((self.frame:GetFrameLevel() or 0) + 950)
  self:_box()
  self.box:Show()
end

function Bar:Refresh(on, tab)
  local T = App().tables:Table()
  on = on and T ~= nil
  self.title:SetShown(not on)
  self.leave:SetShown(on)
  if self.next then
    self.next:ClearAllPoints()
    self.next:SetPoint("RIGHT", on and self.leave or self.right, "LEFT", -4, 0)
  end
  local small = (self.frame:GetWidth() or 800) < 700
  self.name:SetShown(on and not small)
  if not on or self.box:IsShown() and not App().tables:Heir() and not App().tables:Playing() then self.box:Hide() end
  if self.box:IsShown() then self:_box() end
  local x, turn = small and 8 or 12 + floor(self.name:GetStringWidth() or 80) + 12, tab ~= "play" and Bar.MyTurn()
  for _, b in ipairs(self.tabs) do
    b:SetShown(on)
    if on then
      local chosen, mine = b.key == tab, b.key == "play" and turn
      b.label:SetText(mine and "Your turn " .. turn or b.word .. (b.key == "players" and " " .. #T.seats or ""))
      local ink = mine and GOLD or chosen and C.text or C.dim
      b.label:SetTextColor(ink[1], ink[2], ink[3])
      b.line:SetShown(chosen)
      local width = floor(b.label:GetStringWidth() or 40) + 24
      b:SetSize(width, self.bar:GetHeight() or 30)
      b:ClearAllPoints()
      b:SetPoint("LEFT", x, 0)
      x = x + width
    end
  end
end
