-- Smoke test: loads the Core and DustBuster in TOC order against a stubbed WoW
-- API (with a fake Auctionator of the real signatures, then without it) and
-- checks the wiring the pure tests cannot see: the tooltip lines of items in
-- bags and from links, a character with and without enchanting, /dust,
-- /dust debug and /dust <item link>, the Module Tab.
-- Run from the Module folder: luajit tests/smoke.lua
local chat = {}
_G.DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) chat[#chat + 1] = m end }
_G.print = function(...) chat[#chat + 1] = table.concat({ ... }, " ") end
_G.SlashCmdList = {}

local SECRET = setmetatable({}, {
  __tostring = function() error("attempt to read a secret value") end,
  __concat = function() error("attempt to concatenate a secret value") end,
  __eq = function() error("attempt to compare a secret value") end,
  __index = function() error("attempt to index a secret value") end,
})
_G.issecretvalue = function(v) return rawequal(v, SECRET) end

local KNOWN_EVENTS = { DISPLAY_SIZE_CHANGED = true, UI_SCALE_CHANGED = true, PLAYER_REGEN_DISABLED = true, PLAYER_REGEN_ENABLED = true }
for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_LOGOUT", "PLAYER_ENTERING_WORLD", "SKILL_LINES_CHANGED", "BAG_UPDATE_DELAYED",
  "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED",
  "LOOT_READY", "LOOT_OPENED", "LOOT_CLOSED", "GET_ITEM_INFO_RECEIVED" }) do
  KNOWN_EVENTS[e] = true
end

-- Widgets ---------------------------------------------------------------------------

local widgets = {}
local Widget = {}
local function newWidget(kind, parent, name)
  local w = { kind = kind, parent = parent, name = name, shown = true, scripts = {}, events = {} }
  widgets[#widgets + 1] = w
  return setmetatable(w, { __index = function(_, k)
    if Widget[k] then return Widget[k] end
    if type(k) == "string" and k:match("^%u") then return function() end end
  end })
end
function Widget:RegisterEvent(event)
  if not KNOWN_EVENTS[event] then error("Attempt to register unknown event \"" .. event .. "\"") end
  self.events[event] = true
end
function Widget:SetScript(name, fn) self.scripts[name] = fn end
function Widget:HookScript(name, fn) self.scripts[name] = fn end
function Widget:Show() self.shown = true; if self.scripts.OnShow then self.scripts.OnShow(self) end end
function Widget:Hide() self.shown = false end
function Widget:SetShown(on) if on then self:Show() else self:Hide() end end
function Widget:IsShown() return self.shown end
function Widget:IsVisible() return self.shown and (self.parent == nil or self.parent:IsVisible()) end
function Widget:SetText(text) self.text = text end
function Widget:GetText() return self.text end
function Widget:CreateTexture() return newWidget("Texture", self) end
function Widget:CreateFontString() return newWidget("FontString", self) end
function Widget:GetParent() return self.parent end
function Widget:GetID() return self.id or 0 end
function Widget:SetSize(w, h) self.sizeW, self.sizeH = w, h end
function Widget:GetFrameLevel() return 1 end
_G.UIParent = newWidget("Frame")
_G.Minimap = newWidget("Frame")
_G.CreateFrame = function(kind, name, parent)
  local w = newWidget(kind, parent, name)
  if name then _G[name] = w end
  return w
end
_G.UISpecialFrames, _G.tinsert = {}, table.insert
_G.GameTooltip = { SetOwner = function() end, AddLine = function() end, Show = function() end, Hide = function() end }
_G.C_Timer = { After = function() end }
_G.hooksecurefunc = function(a, b, c)
  local t, name, fn = a, b, c
  if type(a) == "string" then t, name, fn = _G, a, b end
  local orig = t[name]
  t[name] = function(...) local r = { orig(...) }; fn(...); return unpack(r) end
end
_G.C_AddOns = {
  GetNumAddOns = function() return 0 end,
  GetAddOnInfo = function() end, IsAddOnLoaded = function() end, GetAddOnDependencies = function() end,
}
local function fireEvent(event, ...)
  for _, f in ipairs(widgets) do
    if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
  end
end

-- Tooltips: the post call DustBuster hooks, and a tooltip collecting lines.
_G.Enum = { TooltipDataType = { Item = 0 } }
local postCalls = {}
_G.TooltipDataProcessor = { AddTooltipPostCall = function(kind, fn) postCalls[#postCalls + 1] = fn end }
local shift = false
_G.IsShiftKeyDown = function() return shift end
-- A tooltip text as read: coin icons as letters, bars and marks left out.
local function plain(text)
  local letters = { Gold = "g", Silver = "s", Copper = "c" }
  text = text:gsub("|TInterface\\MoneyFrame\\UI%-(%a-)Icon:[%d:]+|t", letters)
  return (text:gsub("|TInterface\\Buttons\\WHITE8X8:[%d:]+|t", ""):gsub("^%s+", ""))
end
local raw -- the last tooltip's lines as given to the client
local function hover(data, owner)
  local lines = {}
  raw = {}
  local function add(text) raw[#raw + 1] = text; lines[#lines + 1] = plain(text) end
  local tip = {
    GetOwner = function() return owner end,
    AddLine = function(_, text) add(text) end,
    AddDoubleLine = function(_, l, r) add(l .. " | " .. r) end,
  }
  for _, fn in ipairs(postCalls) do fn(tip, data) end
  return lines
end
-- The same with Shift held: with what the values are based on.
local function hoverDetails(data)
  shift = true
  local lines = hover(data)
  shift = false
  return lines
end

-- The world ----------------------------------------------------------------------------

local playerName, surname = "Omny", "Bonk"
_G.UnitName = function(unit) if unit == "player" then return playerName, surname end end
_G.time = function() return 1765000000 end
_G.ITEM_SOULBOUND = "Soulbound"

-- Items: name, link, quality, level, minLevel, type, subType, stack, equipLoc, texture, vendor, class, subclass, bind.
local ITEMS = {
  [9881] = { "Sorcerer Mantle", "|cff1eff00|Hitem:9881::::::::|h[Sorcerer Mantle]|h|r", 2, 41, 36, "Armor", "Cloth", 1,
    "INVTYPE_SHOULDER", 1, 3464, 4, 1, 2 },
  [12927] = { "Truestrike Shoulders", "|cff0070dd|Hitem:12927::::::::|h[Truestrike Shoulders]|h|r", 3, 61, 56, "Armor",
    "Leather", 1, "INVTYPE_SHOULDER", 1, 9000, 4, 2, 1 },
  [2589] = { "Linen Cloth", "|cffffffff|Hitem:2589::::::::|h[Linen Cloth]|h|r", 1, 5, 0, "Trade Goods", "Cloth", 20, "", 1,
    13, 7, 5, 0 },
  [777] = { "Secret Thing", SECRET, SECRET, SECRET, 1, "", "", 1, "", 1, SECRET, SECRET, 1, SECRET },
}
_G.C_Item = {
  GetItemInfo = function(item)
    local id = type(item) == "number" and item or tonumber(tostring(item):match("item:(%d+)"))
    local i = ITEMS[id]
    if i then return unpack(i, 1, 14) end
  end,
}

local skill = nil
_G.C_SkillInfo = { GetSkillLineInfoByID = function(id)
  if id == 333 and skill then return { name = "Enchanting", rank = skill, maxRank = 225, skillID = 333 } end
end }

-- Auctionator, with its real signatures (callerID first, errors on wrong types).
local PRICES = { [11137] = 1500, [11174] = 2500, [11177] = 1500, [14344] = 30000, [20725] = 200000 }
local AGES = { [11137] = 1, [11174] = 3, [11177] = 0, [14344] = 2, [20725] = 9 }
local callers = {}
local dbUpdate -- what DustBuster asked Auctionator to call after a scan
local auctionator = { API = { v1 = {
  GetAuctionPriceByItemID = function(caller, id)
    assert(type(caller) == "string" and type(id) == "number", "usage")
    callers[caller] = true
    return PRICES[id]
  end,
  GetAuctionAgeByItemID = function(caller, id)
    assert(type(caller) == "string" and type(id) == "number", "usage")
    return AGES[id]
  end,
  RegisterForDBUpdate = function(caller, fn) assert(type(fn) == "function"); dbUpdate = fn end,
} } }

-- Load ---------------------------------------------------------------------------------

local function loadAddOn(dir, addonName)
  local ns = {}
  for line in io.lines(dir .. addonName .. ".toc") do
    if line:match("%.lua%s*$") then
      assert(loadfile(dir .. (line:gsub("\\", "/"):gsub("%s+$", ""))))(addonName, ns)
    end
  end
  return ns
end
local function login()
  widgets, postCalls = {}, {}
  _G.OmnyForever = nil
  loadAddOn("../OmnyForever/", "OmnyForever")
  -- The Debug Window's lines go to chat, so the checks below read them there.
  OmnyForever.ShowDebugWindow = function(_, text) for line in text:gmatch("[^\n]+") do _G.print(line) end end
  loadAddOn("", "OmnyForever_DustBuster")
  fireEvent("PLAYER_LOGIN")
  fireEvent("PLAYER_ENTERING_WORLD", true, false)
end

local function check(cond, msg) if not cond then error(msg, 2) end; io.write("  ok   ", msg, "\n") end
local function has(lines, text)
  for _, l in ipairs(lines) do if l:find(text, 1, true) then return true end end
end
local function chatHas(text) return has(chat, text) end

print = _G.print
io.write("Smoke\n")

-- An Enchanter with 150 skill, Auctionator installed.
_G.Auctionator = auctionator
skill = 150
login()
check(DustBusterDB and DustBusterDB.version == 1, "DustBusterDB is created at login")
check(#postCalls == 1, "one item tooltip post call is hooked")

local mantle = hover({ id = 9881, guid = nil, lines = { { leftText = "Sorcerer Mantle" }, { leftText = "Soulbound" } } })
check(mantle[1] == "DustBuster: Disenchant | +10s 60c", "Sorcerer Mantle: Disenchant by 10s 60c (" .. tostring(mantle[1]) .. ")")
check(has(mantle, "Disenchant | 45s 24c") and has(mantle, "Vendor | 34s 64c"), "its Disenchant Value and vendor price")
check(not has(mantle, "Auction |"), "soulbound: no Auction Value")
check(not has(mantle, "default table") and has(hoverDetails({ id = 9881, lines = { { leftText = "Soulbound" } } }),
  "default table, verified · prices up to 3 days old"), "basis and price age only with Shift held")
-- The bars: the winner's full, the other's share of it (34s 64c of 45s 24c: 46 of 60 px) and the empty rest.
hover({ id = 9881, lines = { { leftText = "Soulbound" } } })
check(raw[2]:match("WHITE8X8:8:(%d+)") == "60" and raw[3]:match("WHITE8X8:8:(%d+).-WHITE8X8:8:(%d+)") == "46"
  and select(2, raw[3]:match("WHITE8X8:8:(%d+).-WHITE8X8:8:(%d+)")) == "14", "the values' bars, 60 px each")
check(callers.DustBuster, "Auctionator is asked as DustBuster")

local blue = hover({ id = 12927, lines = {} })
check(blue[1] and has(blue, "Disenchant | ") and has(blue, "Vendor | 90s") and has(blue, "bound: needs skill 225 (you have 150)"),
  "a blue item above the Enchanter's skill, bound when picked up: Disenchant Value, vendor price, the skill it needs")
-- A bag item button: its ID the slot, its parent's ID the bag; the slot says whether it is bound.
local slots = { ["0:3"] = { itemID = 9881, isBound = false }, ["0:4"] = { itemID = 9881, isBound = true } }
_G.C_Container = { GetContainerItemInfo = function(bag, slot) return slots[bag .. ":" .. slot] end }
local bagFrame = newWidget("Frame"); bagFrame.id = 0
local button3 = newWidget("Button", bagFrame); button3.id = 3
local button4 = newWidget("Button", bagFrame); button4.id = 4
skill = 100
fireEvent("SKILL_LINES_CHANGED")
check(hover({ id = 9881, lines = { { leftText = "Soulbound" } } }, button3)[1] ~= nil,
  "a bag slot's isBound wins over the tooltip's lines (unbound slot: a Verdict)")
check(has(hover({ id = 9881, lines = {} }, button4), "bound: needs skill 125 (you have 100)"),
  "a bound bag slot on an Enchanter without the skill: valued, names the skill it needs")
-- A button whose parent's ID does not name its bag (EllesmereUIBags?): the slot holds another item and is not asked.
slots["0:5"] = { itemID = 2589, isBound = false }
local button5 = newWidget("Button", bagFrame); button5.id = 5
check(has(hover({ id = 9881, lines = { { leftText = "Soulbound" } } }, button5), "bound: needs skill 125"),
  "a slot holding another item does not say the hovered item is unbound")
-- The item's GUID (the client's own bound state) wins over the slot.
_G.C_Item.GetItemLocation = function(guid) return guid == "Item-bound" and { guid = guid } or nil end
_G.C_Item.IsBound = function(location) return location.guid == "Item-bound" end
check(has(hover({ id = 9881, guid = "Item-bound", lines = {} }, button3), "bound: needs skill 125"),
  "the item's GUID says bound: bound, though the slot says not")
chat = {}
SlashCmdList.DUSTBUSTER("debug")
check(chatHas("last tooltip = item 9881, bound = true (item GUID), disenchant"),
  "/dust debug: the last tooltip's bound state, where it came from and its Verdict")
_G.C_Item.GetItemLocation, _G.C_Item.IsBound = nil, nil
skill = 150
fireEvent("SKILL_LINES_CHANGED")

check(#hover({ id = 2589 }) == 0, "Linen Cloth: no Verdict")
check(#hover({ id = 777 }) == 0, "an item with secret info: no Verdict, no error")
check(#hover({ id = SECRET }) == 0, "a secret item ID: no Verdict, no error")
check(#hover({ id = 4242 }) == 0, "an item the client does not know yet: no Verdict")
chat = {}
SlashCmdList.DUSTBUSTER("debug")
check(chatHas("last tooltip = item 4242, bound = nil (bind type), item info not loaded"),
  "/dust debug: an item not loaded yet says so")
chat = {}
SlashCmdList.DUSTBUSTER("|cff1eff00|Hitem:4242::::::::|h[Not Loaded]|h|r")
check(chatHas("item = not loaded"), "/dust <item link>: an item not loaded yet says so")

-- A character without enchanting.
skill = nil
fireEvent("SKILL_LINES_CHANGED")
local soulbound = hover({ id = 9881, lines = { { leftText = "Soulbound" } } })
check(soulbound[1] == "DustBuster: Vendor" and has(soulbound, "Vendor | 34s 64c")
  and has(soulbound, "bound: only the vendor (no enchanting on this character)") and not has(soulbound, "Disenchant |"),
  "no enchanting: a soulbound Mantle goes to the vendor, with its price and why")
chat = {}
SlashCmdList.DUSTBUSTER("debug")
check(chatHas("last tooltip = item 9881, bound = true (Soulbound line), vendor"), "/dust debug: bound from the Soulbound line")
local boe = hover({ id = 9881, lines = { { leftText = "Binds when equipped" } } })
check(boe[1] and boe[1]:find("DustBuster: ", 1, true) and has(boe, "no enchanter known"),
  "no enchanting: an unbound Mantle gets a Verdict, no enchanter known")
local link = hover({ id = 9881 })
check(link[1] ~= nil, "no enchanting: a Mantle link (bind type when equipped) gets a Verdict")
local VerdictFor = OmnyForever_DustBuster and OmnyForever_DustBuster.VerdictFor
check(type(VerdictFor) == "function", "DustBuster's public VerdictFor is on its global OmnyForever_DustBuster")
local VendorIsBest = OmnyForever_DustBuster.VendorIsBest
check(VendorIsBest(12927, true) and not VendorIsBest(12927, false),
  "VendorIsBest: a bound blue without enchanting yes; the same unbound, with no auction price known, no")
check(not VendorIsBest(2589, false) and not VendorIsBest(nil) and not VendorIsBest(SECRET, SECRET), "VendorIsBest: no Verdict, nothing, a secret -> no")
check(VerdictFor(ITEMS[12927][2], 1) == "vendor", "VerdictFor: no enchanting, a BoP blue (bound by its bind type) -> vendor")
check(VerdictFor(ITEMS[2589][2], 20) == nil and VerdictFor("|cff1eff00|Hitem:4242::::::::|h[Not Loaded]|h|r") == nil,
  "VerdictFor: Linen Cloth (not disenchantable) and an item not loaded yet -> nil")
check(VerdictFor(nil) == nil and VerdictFor("no link") == nil and VerdictFor(SECRET) == nil and VerdictFor(777) == nil,
  "VerdictFor: no link, a secret one, an item with secret info -> nil, no error")

-- /dust
chat = {}
SlashCmdList.DUSTBUSTER("debug")
check(chatHas("enchanting skill = nil (C_SkillInfo.GetSkillLineInfoByID: no rank)") or chatHas("enchanting skill = nil"),
  "/dust debug: the skill")
check(chatHas("Auctionator.API.v1 = present"), "/dust debug: Auctionator present")
check(chatHas("character = Omny Bonk"), "/dust debug: the character with surname")
chat = {}
skill = 150
fireEvent("SKILL_LINES_CHANGED")
SlashCmdList.DUSTBUSTER(ITEMS[9881][2])
check(chatHas("item 9881: class 4, quality 2, item level 41") and chatHas("DustBuster: Disenchant  +10s 60c"),
  "/dust <item link>: the item and its Verdict")
check(VerdictFor(ITEMS[9881][2], 1) == "DE" and VerdictFor(9881) == "DE", "VerdictFor: an Enchanter's Mantle -> DE (link or ID)")
PRICES[9881] = 200000
check(VerdictFor(ITEMS[9881][2], 3) == "AH", "VerdictFor: an unbound Mantle worth 20g at the auction house -> AH")
PRICES[9881] = nil
chat = {}
SlashCmdList.DUSTBUSTER("nonsense")
check(chatHas("/dust debug"), "/dust with an unknown word prints the help")
SlashCmdList.DUSTBUSTER("")
check(true, "/dust opens the Hub without error")

-- Without Auctionator.
_G.Auctionator = nil
login()
local unknown = hover({ id = 9881, lines = { { leftText = "Soulbound" } } })
check(unknown[1] == "DustBuster: ?", "without Auctionator: ? (" .. tostring(unknown[1]) .. ")")
check(has(unknown, "no prices (Auctionator missing)"), "without Auctionator: says Auctionator is missing")
chat = {}
SlashCmdList.DUSTBUSTER("debug")
check(chatHas("Auctionator.API.v1 = MISSING"), "/dust debug: Auctionator missing")
check(not OmnyForever_DustBuster.VendorIsBest(9881, false), "VendorIsBest without Auctionator: no")
check(OmnyForever_DustBuster.VerdictFor(ITEMS[9881][2], 1) == nil, "VerdictFor without Auctionator: Unknown is no Verdict -> nil")

-- An Auctionator that errors.
_G.Auctionator = { API = { v1 = { GetAuctionPriceByItemID = function() error("boom") end } } }
local erroring = hover({ id = 9881, lines = {} })
check(erroring[1] == "DustBuster: ?" and has(erroring, "no price: Vision Dust, Lesser Nether Essence"),
  "an erroring Auctionator: ?, names the unpriced Materials, no error")

-- Enchanters of the account (ticket 02): Auctionator back, the Enchanter logs in, then an alt.
_G.Auctionator = auctionator
playerName, surname, skill = "Ench", "Smith", 160
login()
check(DustBusterDB.enchanters["Ench Smith"].skill == 160, "the Enchanter's skill is remembered at login")
-- Skills not loaded yet at login: the client says "no skill line" for the remembered Enchanter.
skill = nil
login()
check(DustBusterDB.enchanters["Ench Smith"] and DustBusterDB.enchanters["Ench Smith"].skill == 160,
  "no skill line at login: a remembered Enchanter is not forgotten (the skills may not be loaded yet)")
check(hover({ id = 9881, lines = { { leftText = "Soulbound" } } })[1] == "DustBuster: Disenchant | +10s 60c",
  "no skill line at login: the remembered skill counts")
fireEvent("SKILL_LINES_CHANGED")
check(DustBusterDB.enchanters["Ench Smith"] == nil, "no skill line once the skills change: the character is forgotten")
skill = 160
login()
playerName, surname, skill = "Omny", "Bonk", nil
-- The alt as never seen with enchanting (the tests above gave this character skills).
DustBusterDB.enchanters["Omny Bonk"] = nil
login()
check(DustBusterDB.enchanters["Omny Bonk"] == nil, "a character without enchanting is no Enchanter")
local sent = hover({ id = 9881, lines = { { leftText = "Binds when equipped" } } })
check(has(sent, "Ench Smith can disenchant it"), "an alt's unbound Mantle names the Enchanter")
check(hover({ id = 9881, lines = { { leftText = "Soulbound" } } })[1] == "DustBuster: Vendor",
  "an alt's soulbound Mantle: Vendor (the Enchanter cannot take it)")
ITEMS[5000] = { "Big Green", "|cff1eff00|Hitem:5000::::::::|h[Big Green]|h|r", 2, 58, 50, "Armor", "Plate", 1,
  "INVTYPE_CHEST", 1, 5000, 4, 4, 2 }
check(has(hover({ id = 5000, lines = {} }), "no enchanter has skill 200 yet"), "an item above the Enchanter's skill says so")
chat = {}
SlashCmdList.DUSTBUSTER("debug")
check(chatHas("Enchanters = Ench Smith 160"), "/dust debug lists the Enchanters")

-- Skills the client cannot read (e.g. not loaded yet) forget nobody.
local savedSkillInfo = C_SkillInfo
_G.C_SkillInfo = nil
playerName, surname = "Ench", "Smith"
fireEvent("SKILL_LINES_CHANGED")
check(DustBusterDB.enchanters["Ench Smith"].skill == 160, "skills the client cannot read do not forget a remembered Enchanter")
check(hover({ id = 9881, lines = { { leftText = "Soulbound" } } })[1] == "DustBuster: Disenchant | +10s 60c",
  "skills the client cannot read: the character's remembered skill counts (its soulbound Mantle: Disenchant)")
chat = {}
SlashCmdList.DUSTBUSTER("debug")
check(chatHas("enchanting skill = 160 (remembered; skills not readable)"), "/dust debug: a remembered skill says so")
check(chatHas("skill reads: PLAYER_LOGIN none, SKILL_LINES_CHANGED not readable"), "/dust debug: what each skill read gave")
_G.C_SkillInfo = savedSkillInfo
playerName, surname = "Omny", "Bonk"
skill = 30
fireEvent("SKILL_LINES_CHANGED")
check(DustBusterDB.enchanters["Omny Bonk"].skill == 30, "learning enchanting makes the alt an Enchanter at once")

-- The Module Tab: built when shown, lists the Enchanters.
OmnyForever.OpenHub("DustBuster")
local shown = {}
for _, w in ipairs(widgets) do if w.kind == "FontString" and w.text then shown[#shown + 1] = w.text end end
check(has(shown, "Ench Smith") and has(shown, "160") and has(shown, "Enchanting 30"), "the tab lists the Enchanters and the skill")

-- Badges (ticket 03): EllesmereUIBags' overlay API and Blizzard's bags, both
-- there at login.
local painters = {}
_G.EUI_Bags = { RegisterItemOverlayIcon = function(name, fn) painters[name] = fn end }
local bagSlots = {}
_G.C_Container = { GetContainerItemInfo = function(bag, slot) return bagSlots[bag .. ":" .. slot] end }
local blizzBag = newWidget("Frame"); blizzBag.id = 0
local blizzButton = newWidget("Button", blizzBag); blizzButton.id = 7
_G.ContainerFrame1 = { Items = { blizzButton }, UpdateItems = function() end }
playerName, surname, skill = "Ench", "Smith", 160
login()
check(type(painters.DustBuster) == "function", "Badges: registered with EllesmereUIBags' overlay API")
-- The Badge of a button: its text widget on the host (EllesmereUI: the text overlay), or nil.
local function badgeOf(host)
  for _, w in ipairs(widgets) do
    if w.kind == "FontString" and w.parent == host then return w.shown and w.text or nil end
  end
end
local eBtn = newWidget("Button"); eBtn._textOverlay = newWidget("Frame", eBtn)
painters.DustBuster(eBtn, { bag = 0, slot = 1, info = { itemID = 9881, isBound = true }, itemLink = ITEMS[9881][2] })
check(badgeOf(eBtn._textOverlay) == "DE", "EllesmereUIBags: Sorcerer Mantle shows DE on the text overlay")
painters.DustBuster(eBtn, { bag = 0, slot = 1, info = { itemID = 2589, isBound = false } })
check(badgeOf(eBtn._textOverlay) == nil, "the slot now holds Linen Cloth: no Badge")
painters.DustBuster(eBtn, { bag = 0, slot = 0 })
check(badgeOf(eBtn._textOverlay) == nil, "a placeholder slot: no Badge")
local bankBtn = newWidget("Button"); bankBtn._textOverlay = newWidget("Frame", bankBtn)
painters.DustBuster(bankBtn, { bag = -1, slot = 3, info = { itemID = 9881, isBound = true } })
check(badgeOf(bankBtn._textOverlay) == nil, "the bank: no Badge")
painters.DustBuster(bankBtn, { bag = 0, slot = 3, info = { itemID = SECRET, isBound = SECRET } })
check(badgeOf(bankBtn._textOverlay) == nil, "a secret item ID from EllesmereUI: no Badge, no error")
painters.DustBuster(eBtn, { bag = 2, slot = 4, info = { itemID = 9881, isBound = true } })
_G.Auctionator = nil
dbUpdate()
check(badgeOf(eBtn._textOverlay) == "?", "prices gone and Auctionator's update called: the Badge repaints to ?")
_G.Auctionator = auctionator
PRICES[9881] = 90000
dbUpdate()
check(badgeOf(eBtn._textOverlay) == "DE", "a soulbound item is never AH, whatever its price")
painters.DustBuster(eBtn, { bag = 2, slot = 4, info = { itemID = 9881, isBound = false } })
check(badgeOf(eBtn._textOverlay) == "AH", "the same item unbound and worth more as it is: AH")
PRICES[9881] = nil
skill = nil
playerName, surname = "Omny", "Bonk"
fireEvent("SKILL_LINES_CHANGED")
painters.DustBuster(eBtn, { bag = 2, slot = 4, info = { itemID = 9881, isBound = true } })
check(badgeOf(eBtn._textOverlay) == "V", "a character without enchanting: V on a soulbound item")
-- An item the client does not know yet gets its Badge when its data arrives.
local late = ITEMS[12927]; ITEMS[12927] = nil
painters.DustBuster(eBtn, { bag = 1, slot = 2, info = { itemID = 12927, isBound = false } })
check(badgeOf(eBtn._textOverlay) == nil, "an item not loaded yet: no Badge yet")
ITEMS[12927] = late
fireEvent("GET_ITEM_INFO_RECEIVED", 12927, true)
check(badgeOf(eBtn._textOverlay) == "DE", "its data arrives: the Badge shows")
-- Blizzard's bags.
bagSlots["0:7"] = { itemID = 9881, isBound = false }
ContainerFrame1:UpdateItems()
check(badgeOf(blizzButton) == "DE", "Blizzard's bags: the Badge on the item button")
bagSlots["0:7"] = nil
ContainerFrame1:UpdateItems()
check(badgeOf(blizzButton) == nil, "Blizzard's bags: emptied slot, no Badge")
chat = {}
SlashCmdList.DUSTBUSTER("debug")
check(chatHas("Badges on: EllesmereUIBags = true, Blizzard bags = true"), "/dust debug: which bags have Badges")
_G.EUI_Bags, _G.ContainerFrame1 = nil, nil

-- Disenchants and Gain (ticket 04). The Enchanter disenchants the Mantle in bag 1 slot 3.
local gameClock = 1000
_G.GetTime = function() return gameClock end
local today = "2026-12-10"
_G.date = function(fmt) if fmt == "%Y-%m-%d" then return today end return "" end
local clockNow = 1765000000
_G.time = function() return clockNow end
local bagItems = { ["1:3"] = { itemID = 9881, isBound = true } }
_G.C_Container = {
  GetContainerNumSlots = function(bag) return bag <= 4 and 16 or 0 end,
  GetContainerItemInfo = function(bag, slot) return bagItems[bag .. ":" .. slot] end,
  UseContainerItem = function() end, PickupContainerItem = function() end,
}
local loot = {}
_G.GetNumLootItems = function() return #loot end
_G.GetLootSlotLink = function(i) return loot[i] and "|Hitem:" .. loot[i].id .. "::|h[x]|h" end
_G.GetLootSlotInfo = function(i) return 1, "x", loot[i] and loot[i].count end
local function disenchant(opts)
  bagItems["1:3"].isLocked = true
  fireEvent("UNIT_SPELLCAST_START", "player", "cast-1", opts.spell or 13262)
  gameClock = gameClock + 3
  if opts.interrupt then
    fireEvent("UNIT_SPELLCAST_INTERRUPTED", "player", "cast-1", 13262)
  else
    fireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-1", opts.spell or 13262)
  end
  bagItems["1:3"].isLocked = nil
  gameClock = gameClock + (opts.lootAfter or 0.5)
  loot = opts.loot
  fireEvent("LOOT_READY")
  fireEvent("LOOT_OPENED")
  loot = {}
end

playerName, surname, skill = "Ench", "Smith", 160
_G.Auctionator = auctionator
login()
check(DustBusterDB.sessions["Ench Smith"] == clockNow, "the Session starts at login")
disenchant({ loot = { { id = 11137, count = 3 }, { id = 11174, count = 1 } } })
local logged = DustBusterDB.disenchants
check(#logged == 1, "a Disenchant is logged once, though both loot events fire")
-- 0.95 × (3 × 1500 + 2500) = 6650; minus the vendor price 3464 = 3186
check(logged[1].gain == 3186 and logged[1].itemID == 9881 and logged[1].bucket == "2:armor:41-45"
  and logged[1].character == "Ench Smith" and logged[1].day == today, "its item, Bucket, character, day and Gain (+31s 86c)")
check(logged[1].materials[1].price == 1500, "its Materials with the prices at that moment")
disenchant({ interrupt = true, loot = { { id = 11137, count = 2 } } })
check(#logged == 1, "an interrupted cast logs nothing")
disenchant({ spell = 7411, loot = { { id = 11137, count = 2 } } })
check(#logged == 1, "another spell logs nothing")
disenchant({ lootAfter = 9, loot = { { id = 11137, count = 2 } } })
check(#logged == 1, "loot long after the cast logs nothing")
gameClock = gameClock + 1
loot = { { id = 2589, count = 4 } }
fireEvent("LOOT_OPENED")
loot = {}
check(#logged == 1, "a corpse's loot window logs nothing")
disenchant({ loot = { { id = 11137, count = 1 } } })
check(#logged == 2 and logged[2].gain == math.floor(0.95 * 1500) - 3464, "a second Disenchant, at a loss")
-- The loot window before the cast's success.
bagItems["1:3"].isLocked = true
fireEvent("UNIT_SPELLCAST_START", "player", "cast-2", 13262)
bagItems["1:3"].isLocked = nil
loot = { { id = 11137, count = 2 } }
fireEvent("LOOT_READY")
loot = {}
fireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-2", 13262)
check(#logged == 3, "loot before the cast's success: logged at the success")
table.remove(logged)
-- No item locked at the cast's start (WoW Forever, 2026-12-27): the click on it, or the loot window, tells.
local function cast(before, during)
  if before then before() end
  fireEvent("UNIT_SPELLCAST_START", "player", "cast-4", 13262)
  gameClock = gameClock + 3
  fireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-4", 13262)
  loot = { { id = 11137, count = 2 } }
  if during then during() end
  fireEvent("LOOT_READY")
  fireEvent("LOOT_OPENED")
  loot = {}
end
local function took(n, why)
  local d = logged[#logged]
  check(#logged == n and (n == 2 or d.itemID == 9881 and d.bucket == "2:armor:41-45"), why)
  while #logged > 2 do table.remove(logged) end
end
cast(function() C_Container.PickupContainerItem(1, 3) end)
took(3, "nothing locked, the item clicked with the left button: logged")
cast(function() C_Container.UseContainerItem(1, 3) end)
took(3, "nothing locked, the item clicked with the right button: logged")
bagItems["1:4"] = { itemID = 2589, isLocked = true }
cast(function() C_Container.PickupContainerItem(1, 3); C_Container.PickupContainerItem(1, 4) end)
took(3, "a click on Linen Cloth, locked too, does not count as the item disenchanted")
cast(function() C_Container.PickupContainerItem(1, 3); gameClock = gameClock + 10 end)
took(2, "an old click and only Linen Cloth locked: nothing logged, no wrong item")
bagItems["1:4"] = nil
cast(nil, function() bagItems["1:3"].isLocked = true end)
bagItems["1:3"].isLocked = nil
took(3, "the item locked only when the loot window opens: logged")
_G.GetLootSourceInfo = function() return "Item-1-0-ABC", 2 end
_G.C_Item.GetItemIDByGUID = function(guid) return guid == "Item-1-0-ABC" and 9881 or nil end
cast()
took(3, "the loot window's source names the item: logged")
_G.GetLootSourceInfo, _G.C_Item.GetItemIDByGUID = nil, nil
cast()
took(2, "no way to tell the item: nothing logged")
disenchant({ loot = { { id = 11137, count = 1 } } }) -- the last cast /dust debug shows below
table.remove(logged)
bagItems["1:3"].isLocked = nil
fireEvent("UNIT_SPELLCAST_START", SECRET, "cast-3", SECRET)
check(true, "a secret unit or spell: ignored, no error")

chat = {}
SlashCmdList.DUSTBUSTER("debug")
check(chatHas("last cast on item 9881 (locked), logged, Gain -20s 39c") and chatHas("last loot window = 1x 11137"),
  "/dust debug: the last cast's item and outcome, the last loot window")

-- The totals: a reload keeps the Session, a new login starts a new one; today and total stay.
fireEvent("PLAYER_LOGOUT")
login()
_G.GameTooltip.AddLine = nil
local tipLines = {}
_G.GameTooltip.AddLine = function(_, text) tipLines[#tipLines + 1] = text end
chat = {}
SlashCmdList.DUSTBUSTER("debug")
check(chatHas("Gain: Session +11s 47c (2), today +11s 47c (2), total +11s 47c (2)"), "/dust debug: the Gain totals")
clockNow = clockNow + 3600
widgets, postCalls = {}, {}
_G.OmnyForever = nil
loadAddOn("../OmnyForever/", "OmnyForever")
-- The Debug Window's lines go to chat, so the checks below read them there.
OmnyForever.ShowDebugWindow = function(_, text) for line in text:gmatch("[^\n]+") do _G.print(line) end end
loadAddOn("", "OmnyForever_DustBuster")
fireEvent("PLAYER_LOGIN")
fireEvent("PLAYER_ENTERING_WORLD", true, false)
chat = {}
SlashCmdList.DUSTBUSTER("debug")
check(chatHas("Gain: Session 0c (0), today +11s 47c (2)"), "a new login: the Session starts at 0, today stays")
today = "2026-12-11"
chat = {}
SlashCmdList.DUSTBUSTER("debug")
check(chatHas("today 0c (0), total +11s 47c (2)"), "the next day: today starts at 0, the total stays")
today = "2026-12-10"

-- The Minimap Button tooltip section and the tab.
if OmnyForeverMinimapButton and OmnyForeverMinimapButton.scripts.OnEnter then
  OmnyForeverMinimapButton.scripts.OnEnter(OmnyForeverMinimapButton)
  check(has(tipLines, "Today +11s 47c (2 disenchants)"), "the Minimap Button tooltip: today's Gain")
end
OmnyForever.OpenHub("DustBuster")
local texts = {}
for _, w in ipairs(widgets) do if w.kind == "FontString" and w.text then texts[#texts + 1] = w.text end end
check(has(texts, "3x Vision Dust, Lesser Nether Essence") and has(texts, "+31s 86c") and not has(texts, "[Sorcerer Mantle]")
  and has(texts, "Sorcerer Mantle"),
  "the tab lists the newest Disenchants with their Materials and Gain")
check(has(texts, "2 disenchants"), "the tab's number of Disenchants")

-- The sub-tab Gain through its own controls: the periods, a day of the chart, a Disenchant unfolded.
do
  local function visible(kind, test)
    local out = {}
    for _, w in ipairs(widgets) do
      if w.kind == kind and w:IsVisible() and test(w) then out[#out + 1] = w end
    end
    return out
  end
  local function press(label)
    local b = visible("Button", function(w) return rawget(w, "label") and w.label.text == label and w.scripts.OnClick end)[1]
    check(b ~= nil, "a button " .. label)
    b.scripts.OnClick(b)
  end
  local function rowsShown() return #visible("Button", function(w) return rawget(w, "got") ~= nil end) end
  local function says(text) return #visible("FontString", function(w) return w.text and w.text:find(text, 1, true) end) > 0 end
  check(rowsShown() == 2, "Total: both Disenchants")
  check(says("4 Vision Dust") and says("worth 57s now"), "their Materials at today's worth, minus the cut")
  press("Session")
  check(rowsShown() == 0 and says("No Disenchants in this time."), "Session after a new login: none")
  press("7 days")
  check(rowsShown() == 2, "7 days: both")
  press("8")
  check(rowsShown() == 0 and says("8 Dec, 0 disenchants"), "a click on the 8th: that day only, none")
  press("Today")
  check(rowsShown() == 2, "Today: both")
  local row = visible("Button", function(w) return rawget(w, "got") ~= nil end)[1]
  row.scripts.OnClick(row)
  check(says("The usual result") and says("2-5x Vision Dust") and says("75%"), "a click unfolds what its Bucket can give")
  row.scripts.OnClick(row)
  check(not says("The usual result"), "a second click folds it")
  local link = logged[2].link
  logged[2].bucket = nil
  row.scripts.OnClick(row)
  check(says("This item cannot be disenchanted"), "one booked on the wrong item by an older version says so")
  row.scripts.OnClick(row)
  logged[2].bucket, logged[2].link = "2:armor:41-45", link
  press("Total")
end

-- Own Rates (ticket 05), through the tab's own controls.
local function button(label)
  for _, w in ipairs(widgets) do
    if w.kind == "Button" and w.label and w.label.text == label and w.scripts.OnClick then return w end
  end
end
local function shownTexts()
  local out = {}
  for _, w in ipairs(widgets) do if w.kind == "FontString" and w.text then out[#out + 1] = w.text end end
  return out
end
check(DustBusterDB.settings.useOwn == true and DustBusterDB.settings.sampleSize == 30, "Own Rates: on, Sample Size 30 by default")
for _ = 1, 8 do button("-").scripts.OnClick(button("-")) end
check(DustBusterDB.settings.sampleSize == 5, "the Sample Size goes down in steps of 5, not below 5")
local mantleTip = hoverDetails({ id = 9881, lines = {} })
check(has(mantleTip, "default table, verified"), "2 Disenchants of the Bucket: still the Default Table")
for _ = 1, 3 do disenchant({ loot = { { id = 11137, count = 4 } } }) end
mantleTip = hoverDetails({ id = 9881, lines = {} })
check(has(mantleTip, "own rates, n=5"), "5 Disenchants of the Bucket: its Own Rates, n=5 (" .. tostring(mantleTip[5]) .. ")")
-- Vision Dust in all 5 (3, 1, 4, 4, 4: avg 3.2), Lesser Nether Essence in 1 of 5.
check(mantleTip[1] == "DustBuster: Disenchant | +15s 71c",
  "valued by them: 0.95 × (1 × 3.2 × 15s + 0.2 × 25s) - 34s 64c (" .. tostring(mantleTip[1]) .. ")")
local switch = button("Use own rates")
switch.scripts.OnClick(switch)
check(DustBusterDB.settings.useOwn == false and has(hoverDetails({ id = 9881, lines = {} }), "default table, verified"),
  "Use own rates off: back to the Default Table")
switch.scripts.OnClick(switch)
chat = {}
disenchant({ loot = { { id = 11176, count = 1 } } })
check(chatHas("Dream Dust from Green armor 41-45 is not in the Default Table"), "a surprising Material is said in chat at once")
button("Own Rates").scripts.OnClick(button("Own Rates"))
local rateTexts = shownTexts()
check(has(rateTexts, "Green armor 41-45") and has(rateTexts, "6 seen") and has(rateTexts, "83%") and has(rateTexts, "3.2 each time")
  and has(rateTexts, "Vision Dust") and not has(rateTexts, "never"),
  "the Own Rates table: the Bucket, how many seen, each Material's share and amount")
check(has(rateTexts, "table may be wrong") and has(rateTexts, "17% Dream Dust"), "Dream Dust from green armor 41-45: table may be wrong, naming it")
chat = {}
SlashCmdList.DUSTBUSTER("debug")
check(chatHas("Own Rates: on, Sample Size 5, 1 Buckets with Disenchants"), "/dust debug: the Own Rates settings")

-- The Verdict's and the tooltip's settings (0.8.0), through the tab's own controls. The Mantle: vendor 34s 64c,
-- disenchanting 45s 24c, 60s at the auction house → 57s, 11s 76c more. Deposit: 8 h 6s 92c, 24 h 20s 78c.
switch.scripts.OnClick(switch) -- Own Rates off
PRICES[9881] = 6000
local settings = function() return DustBusterDB.settings end
local function click(label) button(label).scripts.OnClick(button(label)) end
local public = OmnyForever_DustBuster.VerdictFor
check(settings().hours == 8 and settings().caution == "normal" and settings().showDisenchant == "possible" and settings().bars,
  "auctions for 8 h, caution Normal, Disenchant when possible, bars on by default")
local tip = hover({ id = 9881, lines = {} })
check(tip[1] == "DustBuster: Auction | +11s 76c" and has(tip, "if unsold | -6s 92c") and public(9881) == "AH",
  "8 h: the Mantle goes to the auction house, 6s 92c at stake")
click("24 h")
tip = hover({ id = 9881, lines = {} })
check(tip[1] == "DustBuster: Disenchant | AH too risky" and has(tip, "if unsold | -20s 78c") and public(9881) == "DE",
  "24 h: too risky, the tooltip and VerdictFor say Disenchant")
click("Off")
check(hover({ id = 9881, lines = {} })[1] == "DustBuster: Auction | +11s 76c" and public(9881) == "AH", "caution Off: Auction again")
click("Normal"); click("8 h")
local bars = button("Bars in the tooltip")
bars.scripts.OnClick(bars)
tip = hover({ id = 9881, lines = {} })
check(settings().bars == false and tip[1] == "DustBuster: Auction | +11s 76c" and not raw[2]:find("WHITE8X8:8:", 1, true)
  and raw[4]:find("WHITE8X8:11:3:", 1, true), "bars off: the same lines, a mark on the Verdict's own")
bars.scripts.OnClick(bars)
PRICES[9881] = nil
skill = nil
DustBusterDB.enchanters["Ench Smith"] = nil
fireEvent("SKILL_LINES_CHANGED")
local BOUND = { id = 9881, lines = { { leftText = "Soulbound" } } }
check(not has(hover(BOUND), "Disenchant |"), "a soulbound Mantle without enchanting: no Disenchant Value")
click("Always")
tip = hover(BOUND)
check(tip[1] == "DustBuster: Vendor" and has(tip, "Disenchant | 45s 24c"), "Disenchant Always: its value shows, the Verdict stays Vendor")
chat = {}
SlashCmdList.DUSTBUSTER("debug")
check(chatHas("Verdict: auctions for 8 h, caution normal; tooltip: Disenchant always, bars on"), "/dust debug: the settings")

io.write("\nsmoke passed\n")
