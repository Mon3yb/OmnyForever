-- Arcade: the token of the game night, a small sign while none of its windows is open: a murloc, asleep while I have a
-- break, with the seconds when a round is called or my turn runs. A click opens the window, a right click offers a break
-- and the way out. It can be moved (OmnyArcadeDB.strip, per account) and is only there for those who are in a night; not
-- in combat, and it can be switched off in the Settings.
local _, ns = ...

local Style, Tables, Art = ns.Style, ns.Tables, ns.Art
local C = Style.COLOR

local Strip = {}
ns.Strip = Strip

local SIZE, MENU_W = 38, 150
local GOLD = { 1, 0.878, 0.392 }
local frame, menu
OmnyForever.RegisterWindowAnchor("Arcade", "strip", "Game night", C.accent,
  function() return OmnyArcadeDB end, function() return frame end, SIZE, SIZE, "TOP", -110)

local function App() return ns.App end

local function tooltip()
  local T = App().tables:Table()
  if not T then return end
  GameTooltip:SetOwner(frame, "ANCHOR_BOTTOM")
  GameTooltip:SetText(T.mine and "Your Game Night" or Style.Short(T.host) .. "'s Game Night", C.accent[1], C.accent[2], C.accent[3])
  local name = T.key and Tables.GameName(T.key)
  GameTooltip:AddLine(#T.seats .. " here, " .. (T.state == "run" and "playing " .. name or T.state == "call" and name .. " starts" or name and "next: " .. name or "no game picked yet") .. ".",
    C.text[1], C.text[2], C.text[3])
  if App().tables:Out() then GameTooltip:AddLine("You are taking a break.", C.text[1], C.text[2], C.text[3]) end
  GameTooltip:AddLine("Click: open. Right click: break or leave.", C.dim[1], C.dim[2], C.dim[3])
  GameTooltip:Show()
end

local function newMenu()
  menu = CreateFrame("Frame", nil, frame)
  menu:SetSize(MENU_W, 58)
  menu:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 0, -3)
  menu:SetClampedToScreen(true)
  menu:EnableMouse(true)
  Style.Fill(menu, C.bg)
  Style.Border(menu, C.line)
  menu.pause = Style.Button(menu, "", MENU_W - 8, 23, function()
    menu:Hide()
    App().tables:SitOut(not App().tables:Out())
    Strip.Refresh()
  end)
  menu.pause:SetPoint("TOPLEFT", 4, -4)
  menu.leave = Style.Button(menu, "Leave", MENU_W - 8, 23, function()
    menu:Hide()
    App().AskLeaveNight()
  end)
  menu.leave:SetPoint("TOPLEFT", 4, -31)
  menu:Hide()
end

local function build()
  frame = CreateFrame("Button", "OmnyArcadeStrip", UIParent)
  frame:SetSize(SIZE, SIZE)
  frame:SetFrameStrata("MEDIUM")
  Style.Fill(frame, C.bg)
  frame.border = Style.Border(frame, C.accent)
  Style.Highlight(frame, 0.12)
  frame.sprite = frame:CreateTexture(nil, "ARTWORK")
  frame.sprite:SetPoint("CENTER")
  local top = CreateFrame("Frame", nil, frame)
  top:SetAllPoints()
  frame.count = Style.Text(top, "GameFontHighlight", C.text)
  frame.count:SetFont(ns.SolitaireTable.Font(), 22, "OUTLINE")
  frame.count:SetPoint("CENTER")
  Style.Movable(frame, frame, function(point, relPoint, x, y)
    if type(OmnyArcadeDB) == "table" then OmnyArcadeDB.strip = { point = point, relPoint = relPoint, x = x, y = y } end
  end)
  frame:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  frame:SetScript("OnClick", function(_, button)
    GameTooltip:Hide()
    if button == "RightButton" then return menu:SetShown(not menu:IsShown()) end
    App().OpenNight()
  end)
  frame:SetScript("OnEnter", function() if not menu:IsShown() then tooltip() end end)
  frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
  frame:SetScript("OnHide", function() menu:Hide() end)
  newMenu()
  Strip.menu = menu
  local p = type(OmnyArcadeDB) == "table" and OmnyArcadeDB.strip
  if type(p) == "table" and p.point then frame:SetPoint(p.point, UIParent, p.relPoint or p.point, p.x or 0, p.y or 0)
  else frame:SetPoint("TOP", UIParent, "TOP", 0, -110) end
end

local function sprite(name)
  if frame.shown == name then return end
  frame.shown = name
  local art = Art.TEXTURE[name]
  Art.Set(frame.sprite, name)
  frame.sprite:SetSize(art.w, art.h)
end

-- Whether it is to be seen now.
local function wanted(T)
  return T ~= nil and App().Setting("strip") and not ns.Game.InCombat() and not ns.NightWindow.IsShown() and not App().PlayingShown()
end

function Strip.Refresh()
  local t = App().tables
  local T = t and t:Table()
  if not wanted(T) then
    if frame then frame:Hide() end
    return
  end
  if not frame then build() end
  local out, turn = t:Out(), ns.NightBar.MyTurn()
  local left = turn or not out and T.state == "call" and math.max(1, math.ceil(T.callAt - ns.Game.Now())) or nil
  sprite(out and "Card_asleep" or "Poster_murlocs")
  frame.sprite:SetAlpha(left and 0.35 or out and 0.7 or 1)
  frame.count:SetText(left or "")
  local ink = turn and GOLD or C.text
  frame.count:SetTextColor(ink[1], ink[2], ink[3])
  local edge = left and GOLD or out and C.line or C.accent
  frame.border(edge[1], edge[2], edge[3], 1)
  menu.pause.label:SetText(out and "I'm back" or t:Playing() and "Break after this round" or "Take a break")
  menu.pause:SetShown(not out or out == "x" or out == "idle")
  frame:Show()
end
