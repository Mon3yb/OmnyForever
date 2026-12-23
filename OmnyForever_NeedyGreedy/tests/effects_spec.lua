-- UI/EffectArt.lua and UI/Effects.lua against a stubbed screen: every effect
-- in every setting ends by itself, leaves nothing behind and never hands the
-- client a bad number.
local H = require("harness")
local ns = H.loadCore()
local W, Hh = 1366, 768

local textures, driver = {}, nil
local function num(v, what)
  if type(v) ~= "number" or v ~= v or math.abs(v) > 1e5 then error("bad " .. what .. ": " .. tostring(v), 3) end
end
local T = {}
T.__index = function(_, k) return T[k] or (type(k) == "string" and k:match("^%u") and not k:match("^On") and function() end) or nil end
local function new(kind, parent) return setmetatable({ kind = kind, parent = parent, shown = true, alpha = 1, scale = 1 }, T) end
function T:CreateTexture() local t = new("texture", self); textures[#textures + 1] = t; return t end
function T:CreateFontString() local t = new("text", self); textures[#textures + 1] = t; return t end
function T:SetPoint(_, _, _, x, y) num(x, "x"); num(y, "y"); self.x, self.y = x, y end
function T:SetSize(w, h) num(w, "width"); num(h, "height"); self.w, self.h = w, h end
function T:SetRotation(r) num(r, "rotation") end
function T:SetAlpha(a) num(a, "alpha"); if a < 0 or a > 1 then error("alpha " .. a, 2) end; self.alpha = a end
function T:SetTexture(f) self.file = f end
function T:SetText(s) self.text = s end
function T:Show() self.shown = true end
function T:Hide() self.shown = false end
function T:IsVisible() return self.shown end
function T:GetEffectiveAlpha() return self.alpha end
function T:GetEffectiveScale() return self.scale end
function T:GetWidth() return W end
function T:GetHeight() return Hh end
function T:GetCenter() return self.cx, self.cy end
function T:SetScript(name, fn) self[name] = fn end

_G.UIParent = new("frame")
_G.CreateFrame = function(kind, _, parent)
  local f = new(kind, parent)
  driver = driver or f -- UI/Effects.lua's is the first one made
  return f
end
_G.STANDARD_TEXT_FONT, _G.issecretvalue = "font", nil
_G.C_Item = { GetItemQualityByID = function() return 2 end, GetItemIconByID = function() return "icon" end }
_G.ITEM_QUALITY_COLORS = { [2] = { r = 0.12, g = 1, b = 0 } }
local sounds = {}
_G.PlaySoundFile = function(file) sounds[#sounds + 1] = file end
local anchor
_G.OmnyForever = { RegisterAnchor = function(_, d) anchor = d end }
local bag = new("button")
bag.cx, bag.cy, bag.scale = 1300 / 0.8, 30 / 0.8, 0.8
_G.MainMenuBarBackpackButton = bag
ns.Style = { COLOR = { accent = { 1, 0.82, 0.29 } } }
local winnerSpot
ns.Board = { SAMPLE_WON = "sample:2", WinnerSpot = function() if winnerSpot then return winnerSpot[1], winnerSpot[2] end end }
for _, f in ipairs({ "Adapter/LootHistory.lua", "Adapter/Game.lua", "UI/EffectArt.lua", "UI/Effects.lua" }) do
  assert(loadfile(f))("OmnyForever_NeedyGreedy", ns)
end
local Effects, RollEffect = ns.Effects, ns.RollEffect
local settings = RollEffect.Open({})
Effects.Init(settings)

-- What is to be seen: sprites and texts.
local function seen(text)
  local n = 0
  for _, t in ipairs(textures) do
    if t.shown and t.alpha > 0.01 and (not text or (t.text or ""):find(text, 1, true)) then n = n + 1 end
  end
  return n
end
-- Runs until the effects end by themselves; onFrame(seconds) each frame. How long it took.
local function run(fps, onFrame)
  local t = 0
  while driver.OnUpdate do
    driver.OnUpdate(driver, 1 / fps)
    t = t + 1 / fps
    if onFrame then onFrame(t) end
    if t > 30 then error("never ends", 2) end
  end
  return t
end
local ME = "Omny Bonk"
local function drop(key, mine, theirs)
  return { key = key, itemID = 5, finished = true, winner = { name = mine > theirs and ME or "Ann Oak" }, groups = { { pick = "Need",
    players = { { name = ME, roll = mine, isWinner = mine > theirs }, { name = "Ann Oak", roll = theirs, isWinner = mine < theirs } } } } }
end

print("Effects")
math.randomseed(1)

H.test("every effect in every setting ends and leaves nothing behind", function()
  for _, mode in ipairs(RollEffect.MODES) do
    for size in pairs(RollEffect.SIZES) do
      settings:Set("mode", mode); settings:Set("size", size)
      for _, kind in ipairs(RollEffect.KINDS) do
        for _, spot in ipairs({ false, { 1145, 545 } }) do
          for _, fps in ipairs({ 60, 7 }) do
            winnerSpot = spot or nil
            Effects.Try(kind)
            local most = 0
            run(fps, function() most = math.max(most, seen()) end)
            if most < 2 then error(mode .. " " .. kind .. " shows nothing") end
            H.eq(seen(), 0, "left over: " .. mode .. " " .. kind)
          end
        end
      end
    end
  end
  settings:Set("mode", "both"); settings:Set("size", "medium")
end)

H.test("Try in the middle of an effect starts the next one cleanly; textures are used again", function()
  local made = #textures
  for i = 1, 60 do
    Effects.Try(RollEffect.KINDS[i % 5 + 1])
    for _ = 1, i * 3 do if driver.OnUpdate then driver.OnUpdate(driver, 1 / 60) end end
  end
  run(60)
  H.eq(seen(), 0)
  if #textures > made + 40 then error("made " .. (#textures - made) .. " more textures") end
end)

H.test("off: a finished Drop shows nothing; on: it does, with its sound", function()
  sounds = {}
  Effects.Finished({ drop("a", 99, 80) }, ME)
  H.eq({ driver.OnUpdate == nil, #sounds }, { true, 0 })
  settings:Set("on", true)
  Effects.Finished({ drop("a", 99, 80) }, ME)
  local shown = false
  run(60, function() shown = shown or seen("Jackpot!") > 0 end)
  H.eq({ shown, #sounds, sounds[1] }, { true, 1, "Interface\\AddOns\\OmnyForever_NeedyGreedy\\Media\\win.ogg" })
end)

H.test("a kind switched off and the sound switched off", function()
  sounds = {}
  settings:SetWants("close", false)
  Effects.Finished({ drop("a", 98, 99) }, ME)
  H.eq(driver.OnUpdate == nil, true)
  settings:SetWants("close", true); settings:Set("sound", false)
  Effects.Finished({ drop("a", 98, 99) }, ME)
  run(60)
  H.eq(#sounds, 0)
  settings:Set("sound", true)
end)

H.test("several at once play one after the other; one that waited too long is left out", function()
  sounds = {}
  Effects.Finished({ drop("a", 99, 80), drop("b", 98, 99), drop("c", 20, 10), drop("d", 50, 50.5), drop("e", 99, 1), drop("f", 99, 1) }, ME)
  local t = run(60)
  if #sounds < 3 or #sounds > 4 then error(#sounds .. " played") end
  if t > 15 then error("took " .. t) end
  sounds = {}
  Effects.Finished({ drop("g", 99, 80) }, ME)
  run(60)
  H.eq(#sounds, 1, "the next one plays again")
end)

H.test("Stop ends what plays and forgets the rest", function()
  Effects.Finished({ drop("a", 99, 80), drop("b", 98, 99) }, ME)
  for _ = 1, 30 do driver.OnUpdate(driver, 1 / 60) end
  Effects.Stop()
  H.eq({ seen(), driver.OnUpdate == nil }, { 0, true })
end)

H.test("an error ends the effects instead of coming back every frame", function()
  local play = ns.EffectArt.Play
  ns.EffectArt.Play = function() error("boom") end
  Effects.Finished({ drop("a", 99, 80) }, ME)
  local ok = pcall(driver.OnUpdate, driver, 0.01)
  ns.EffectArt.Play = play
  H.eq({ ok, driver.OnUpdate == nil }, { false, true })
end)

H.test("the item flies to the bag button, else to the bottom right corner", function()
  local where
  local play = ns.EffectArt.Play
  ns.EffectArt.Play = function(d, mode, w, foot, size) where = { w.bag[1], w.bag[2], w.who[1], foot[1], foot[2] }; return play(d, mode, w, foot, size) end
  winnerSpot = { 1145, 545 }
  Effects.Try("win")
  H.eq(where, { 1300, 30, 1145, 1366 / 2 - 230, 0 })
  winnerSpot = nil
  bag:Hide()
  Effects.Try("win")
  H.eq(where, { 1306, 40, 1426, 1366 / 2 - 230, 0 })
  bag:Show()
  anchor.save({ point = "TOPLEFT", relPoint = "TOPLEFT", x = 100, y = -200 })
  local w, h = anchor.size()
  Effects.Try("win")
  H.eq({ where[4], where[5] }, { 100 + w / 2, 768 - 200 - h })
  H.eq(anchor.read().point, "TOPLEFT")
  anchor.save(nil)
  H.eq(anchor.read(), nil)
  ns.EffectArt.Play = play
  Effects.Stop()
end)

H.test("every image and sound is there", function()
  local names = { "body", "flame", "glow", "smoke", "coin", "spark", "happy", "gasp", "sad", "flat", "squint", "shock" }
  for i, name in ipairs(names) do names[i] = name .. ".tga" end
  for _, kind in ipairs(RollEffect.KINDS) do names[#names + 1] = kind .. ".ogg" end
  for _, t in ipairs(textures) do
    local own = type(t.file) == "string" and t.file:match("NeedyGreedy\\Media\\(.+)")
    if own then names[#names + 1] = own .. ".tga" end
  end
  for _, name in ipairs(names) do
    local f = io.open("Media/" .. name, "rb")
    if not f then error("missing Media/" .. name) end
    f:close()
  end
end)
