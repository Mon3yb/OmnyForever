-- Arcade: the strip (340x32, movable, position per account in OmnyArcadeDB.strip): what the game night
-- does while neither its window nor a game is to be seen, with "Sit out" and "Open". Only for those who are in a
-- night; not in combat, not over a game being played, and it can be switched off in the Settings.
local _, ns = ...

local Style, Tables = ns.Style, ns.Tables
local C = Style.COLOR

local Strip = {}
ns.Strip = Strip

local W, H = 340, 32
local frame, face, text, sit, open
OmnyForever.RegisterWindowAnchor("Arcade", "strip", "Game night", C.accent,
  function() return OmnyArcadeDB end, function() return frame end, W, H, "TOP", -110)

local function first(name) return Style.Short(name):match("^%S+") or name end

local function build()
  frame = CreateFrame("Frame", "OmnyArcadeStrip", UIParent)
  frame:SetSize(W, H)
  frame:SetFrameStrata("MEDIUM")
  Style.Fill(frame, C.bg)
  Style.Border(frame, C.line)
  local stripe = Style.Rect(frame, C.accent, "ARTWORK")
  stripe:SetPoint("TOPLEFT")
  stripe:SetPoint("BOTTOMLEFT")
  stripe:SetWidth(3)
  Style.Movable(frame, frame, function(point, relPoint, x, y)
    if type(OmnyArcadeDB) == "table" then OmnyArcadeDB.strip = { point = point, relPoint = relPoint, x = x, y = y } end
  end)
  open = Style.Button(frame, "Open", 50, 20, function() ns.App.OpenNight() end)
  open:SetPoint("RIGHT", -6, 0)
  sit = Style.Button(frame, "Sit out", 66, 20, function()
    ns.App.tables:SitOut(not ns.App.tables:Out())
    Strip.Refresh()
  end)
  sit:SetPoint("RIGHT", open, "LEFT", -4, 0)
  face = ns.Avatar.New(frame, 18) -- the host
  face:SetPoint("LEFT", 11, 0)
  text = Style.Text(frame, "GameFontHighlightSmall", C.text)
  text:SetPoint("LEFT", 36, 0)
  text:SetPoint("RIGHT", sit, "LEFT", -8, 0)
  text:SetJustifyH("LEFT")
  text:SetWordWrap(false)
  local p = type(OmnyArcadeDB) == "table" and OmnyArcadeDB.strip
  if type(p) == "table" and p.point then frame:SetPoint(p.point, UIParent, p.relPoint or p.point, p.x or 0, p.y or 0)
  else frame:SetPoint("TOP", UIParent, "TOP", 0, -110) end
end

local function words(T)
  local t = ns.App.tables
  local name = T.key and Tables.GameName(T.key)
  if T.state == "call" then return name .. " in " .. Style.Colored(math.max(0, math.ceil(T.callAt - ns.Game.Now())) .. " s", C.amber) end
  if t:Out() then return "Game night: you sit out" end
  if T.state == "run" then return name .. (t:Playing() and " is running" or ": you play next") end
  if T.mine then return "Game night: " .. #T.seats .. " here, " .. (name and name .. " is next" or "pick a game") end
  return name and "Next: " .. name or first(T.host) .. " picks the first game"
end

-- Whether it is to be seen now.
local function wanted(T)
  if not T or not ns.App.Setting("strip") or ns.Game.InCombat() or ns.NightWindow.IsShown() then return false end
  return T.state == "call" or not ns.App.PlayingShown()
end

function Strip.Refresh()
  local T = ns.App.tables and ns.App.tables:Table()
  if not wanted(T) then
    if frame then frame:Hide() end
    return
  end
  if not frame then build() end
  face:SetPlayer(T.host)
  text:SetText(words(T))
  sit.label:SetText(ns.App.tables:Out() and "Rejoin" or "Sit out")
  frame:Show()
end
