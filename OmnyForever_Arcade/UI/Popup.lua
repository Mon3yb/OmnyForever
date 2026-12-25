-- Arcade: the Challenge popup (260x112, higher when options are set): who it is, "Bob challenges you to Shove Off",
-- Accept / Decline and the time left to answer. Movable, position per
-- account in OmnyArcadeDB.popup; top centre by default. Only one at a time.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local Popup = {}
ns.Popup = Popup

local W, H = 260, 112
local frame, face, title, text, seconds, timer
OmnyForever.RegisterWindowAnchor("Arcade", "popup", "Challenge", C.accent,
  function() return OmnyArcadeDB end, function() return frame end, W, H, "TOP", -160)

local function S() return ns.App.session end

local function savePosition(point, relPoint, x, y)
  if type(OmnyArcadeDB) == "table" then OmnyArcadeDB.popup = { point = point, relPoint = relPoint, x = x, y = y } end
end

local function build()
  frame = CreateFrame("Frame", "OmnyArcadeChallengePopup", UIParent)
  frame:SetSize(W, H)
  frame:SetFrameStrata("DIALOG")
  frame:EnableMouse(true)
  Style.Fill(frame, C.bg)
  Style.Border(frame, C.accent)
  frame:Hide()
  local bar = Style.TitleBar(frame, "Arcade - Challenge", 20)
  Style.Movable(frame, bar, savePosition)
  seconds = Style.Text(bar, "GameFontHighlightSmall", C.dim)
  seconds:SetPoint("RIGHT", -8, 0)
  face = ns.Avatar.New(frame, 36)
  face:SetPoint("TOPLEFT", 11, -30)
  text = Style.Text(frame, "GameFontHighlightSmall", C.text)
  text:SetPoint("TOPLEFT", 60, -30)
  text:SetWidth(W - 70)
  text:SetJustifyH("LEFT")
  title = Style.Text(frame, "GameFontHighlightSmall", C.amber)
  title:SetPoint("TOPLEFT", text, "BOTTOMLEFT", 0, -4)
  local accept = Style.Button(frame, "Accept", 112, 24, function() ns.App.AcceptChallenge() end)
  accept:SetPoint("BOTTOMLEFT", 12, 10)
  local wash = Style.Rect(accept, { C.accent[1], C.accent[2], C.accent[3], 0.35 }, "BORDER")
  wash:SetAllPoints()
  local decline = Style.Button(frame, "Decline", 112, 24, function() S():DeclineChallenge() end)
  decline:SetPoint("BOTTOMRIGHT", -12, 10)
  timer = Style.Bar(frame, W - 2, 2)
  timer:SetPoint("BOTTOMLEFT", 1, 1)
  timer:SetColor(C.accent)
  local elapsed = 0
  frame:SetScript("OnUpdate", function(_, dt)
    elapsed = elapsed + dt
    if elapsed < 0.2 then return end
    elapsed = 0
    Popup.Refresh()
  end)
  local p = type(OmnyArcadeDB) == "table" and OmnyArcadeDB.popup
  if type(p) == "table" and p.point then
    frame:SetPoint(p.point, UIParent, p.relPoint or p.point, p.x or 0, p.y or 0)
  else
    frame:SetPoint("TOP", UIParent, "TOP", 0, -160)
  end
end

-- Shows or hides the popup for the Challenge to answer. A rematch shows in the
-- Duel window instead while it is open.
function Popup.Refresh()
  local inv = S().incoming
  local inWindow = inv and inv.rematch and ns.App.WindowShown()
  if not inv or inWindow then
    if frame then frame:Hide() end
    return
  end
  if not frame then build() end
  if not frame:IsShown() then
    frame:Show()
    ns.App.Sound("challenge")
  end
  local name, words, game = Style.Short(inv.from), ns.Setup.Words(inv.game), ns.Games.Get(inv.game)
  local who = ns.Avatar.Of(inv.from)
  local called = ns.Avatar.Title(who.title)
  face:Set(who)
  title:SetText(called or "")
  text:SetText((who.class and Style.PlayerName(name, who.class) or Style.Colored(name, C.accent)) .. (inv.rematch and " wants a rematch." or " challenges you to " .. (game.key == "cards" and "a " or "") .. game.name .. ".")
    .. (words and "\n" .. Style.Colored(words .. ".", C.amber) or ""))
  frame:SetHeight(math.max(H, 30 + math.ceil(text:GetStringHeight() or 0) + (called and 16 or 0) + 46))
  local left = math.max(0, inv.deadline - ns.Game.Now())
  seconds:SetText(tostring(math.ceil(left)))
  timer:SetValue(left, ns.Session.REPLY_TIME)
end
