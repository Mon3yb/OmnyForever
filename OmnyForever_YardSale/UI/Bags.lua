-- YardSale: the Marks in the bags: "SELL" or "KEEP" across the item's icon,
-- and Alt + left click to change one (the game itself does nothing on that
-- click). Like DustBuster's Badges it uses EllesmereUIBags' overlay API and
-- hooks Blizzard's bags. The buttons are secure: nothing is kept on them, and
-- the click is only listened to (a hook on OnMouseUp).
local _, ns = ...

local Bags = {}
ns.Bags = Bags

local LABEL = { sell = "SELL", keep = "KEEP" }

local shown = setmetatable({}, { __mode = "k" })  -- [button] = { host, bag, slot, id }
local texts = setmetatable({}, { __mode = "k" })  -- [button] = its text, made when first needed
local hooked = setmetatable({}, { __mode = "k" }) -- buttons whose click is listened to

local function update(btn)
  local s = shown[btn]
  local mark = s and s.id and ns.App.db and ns.App.db.marks[s.id]
  local t = texts[btn]
  if mark and not t then
    t = s.host:CreateFontString(nil, "OVERLAY")
    if not pcall(t.SetFont, t, STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 10, "OUTLINE") then t:SetFontObject("NumberFontNormalSmall") end
    t:SetPoint("CENTER", s.host, "CENTER", 0, 0)
    texts[btn] = t
  end
  if not t then return end
  if mark then
    local c = ns.Style.MARK[mark]
    t:SetText(LABEL[mark])
    t:SetTextColor(c[1], c[2], c[3])
  end
  t:SetShown(mark ~= nil)
end

local function clicked(btn, mouse)
  local s = shown[btn]
  if mouse ~= "LeftButton" or not (s and s.id) or not (IsAltKeyDown and IsAltKeyDown()) or ns.Game.CursorBusy() then return end
  local ok, over = pcall(btn.IsMouseOver, btn)
  if ok and over == false then return end -- pressed here, let go elsewhere
  local now = ns.Game.Slot(s.bag, s.slot) -- what is there at the click, not at the last paint
  if now then ns.App.CycleMark(now.id) end
end

local function paint(btn, host, bag, slot, id)
  local s = shown[btn] or {}
  s.host, s.bag, s.slot = host, bag, slot
  s.id = ns.Game.InBags(bag) and id or nil
  shown[btn] = s
  if not hooked[btn] and s.id then hooked[btn] = pcall(btn.HookScript, btn, "OnMouseUp", clicked) end
  update(btn)
end

function Bags.Repaint()
  for btn in pairs(shown) do update(btn) end
end

local function paintFrame(frame)
  if not frame.EnumerateValidItems then return end
  for _, btn in frame:EnumerateValidItems() do
    local ok, bag = pcall(btn.GetBagID, btn)
    local slot = btn:GetID()
    local item = ok and ns.Game.Slot(bag, slot)
    paint(btn, btn, ok and bag or nil, slot, item and item.id)
  end
end

local function hookBlizzard()
  local found = false
  local frames, i = { ContainerFrameCombinedBags }, 1
  while _G["ContainerFrame" .. i] do
    frames[#frames + 1] = _G["ContainerFrame" .. i]
    i = i + 1
  end
  for _, frame in pairs(frames) do
    if frame.UpdateItems then
      hooksecurefunc(frame, "UpdateItems", function(f) pcall(paintFrame, f) end)
      found = true
    end
  end
  return found
end

local function hookEllesmere()
  if not (type(EUI_Bags) == "table" and type(EUI_Bags.RegisterItemOverlayIcon) == "function") then return false end
  EUI_Bags.RegisterItemOverlayIcon("YardSale", function(btn, data)
    if type(data) ~= "table" then return end
    local item = ns.Game.InBags(data.bag) and ns.Game.Slot(data.bag, data.slot)
    paint(btn, btn._textOverlay or btn, data.bag, data.slot, item and item.id)
  end)
  return true
end

-- Hooks the bags (at login, when every AddOn is loaded); which ones, for /yard debug.
function Bags.Hook()
  local ok1, blizzard = pcall(hookBlizzard)
  local ok2, ellesmere = pcall(hookEllesmere)
  Bags.hooked = { blizzard = ok1 and blizzard, ellesmere = ok2 and ellesmere }
end
