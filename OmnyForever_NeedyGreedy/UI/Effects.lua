-- NeedyGreedy: plays the Roll Effects (Core/RollEffect.lua says for which
-- Drops, UI/EffectArt.lua draws them): one after the other, where the bag
-- button, the Winner on the Board and the candle's place are right then.
-- Also the Module Tab's Try buttons and the candle's place in the Core's
-- layout editor.
local _, ns = ...

local RollEffect, Art = ns.RollEffect, ns.EffectArt
local C = ns.Style.COLOR

local Effects = {}
ns.Effects = Effects

local PAUSE = 0.4 -- seconds between two effects
-- An effect that had to wait longer than this is not news any more: left out.
Effects.MAX_WAIT = 9

local settings -- RollEffect.Open's, from login on
local driver = CreateFrame("Frame") -- without a parent: it runs on while the UI is hidden (Alt+Z)
local queue = {} -- the effects waiting: { effect, at }
local clock, busyUntil = 0, 0

-- Places ---------------------------------------------------------------------------------

local function screen()
  local w, h = UIParent:GetWidth(), UIParent:GetHeight()
  if type(w) ~= "number" or w <= 0 then w = 1366 end
  if type(h) ~= "number" or h <= 0 then h = 768 end
  return w, h
end

-- The bag button's middle; the bottom right corner when it does not show.
local function bagSpot(w)
  local x, y = ns.Game.Centre(_G.MainMenuBarBackpackButton)
  if x then return { x, y } end
  return { w - 60, 40 }
end

-- Where the item flies: from the middle of the screen, to the bag, on to the
-- Winner on the Board (off the screen when they do not stand there).
local function places(key)
  local w, h = screen()
  local x, y = ns.Board.WinnerSpot(key)
  return { from = { w / 2, h * 0.36 }, bag = bagSpot(w), who = { x or w + 60, y or h * 0.6 }, width = w }
end

-- The candle's place is that of a box around it: its size, and at first left
-- of the middle at the bottom edge.
local DEFAULT = { point = "BOTTOM", relPoint = "BOTTOM", x = -230, y = 0 }

local function size() return RollEffect.SIZES[settings and settings:Get("size") or RollEffect.DEFAULTS.size] end

-- How far right and up a point ("TOPLEFT") is, 0 to 1.
local function share(point)
  return point:find("LEFT") and 0 or point:find("RIGHT") and 1 or 0.5,
    point:find("BOTTOM") and 0 or point:find("TOP") and 1 or 0.5
end

-- The middle of the candle's foot.
local function foot()
  local p = settings and settings:CandlePlace() or DEFAULT
  local w, h = screen()
  local boxW, boxH = Effects.AnchorSize()
  local ax, ay = share(p.point)
  local rx, ry = share(p.relPoint)
  return { rx * w + p.x + (0.5 - ax) * boxW, ry * h + p.y - ay * boxH }
end

-- Playing ----------------------------------------------------------------------------------

local function play(e)
  busyUntil = clock + Art.Play(e, settings:Get("mode"), places(e.key), foot(), size()) + PAUSE
  if settings:Get("sound") then ns.Game.PlaySound(Art.Sound(e.kind)) end
end

-- One frame: moves what plays, then starts the next one waiting; stops by
-- itself when there is nothing left.
local function step(dt)
  clock = clock + dt
  Art.Tick(dt)
  if clock < busyUntil or Art.Running() then return end
  while queue[1] do
    local waiting = table.remove(queue, 1)
    if clock - waiting.at <= Effects.MAX_WAIT then return play(waiting.effect) end
  end
  driver:SetScript("OnUpdate", nil)
end

-- An error ends the effects instead of coming back every frame.
local function onUpdate(_, dt)
  local ok, err = pcall(step, math.min(dt, 0.1))
  if ok then return end
  Effects.Stop()
  error(err, 0)
end

local function start() driver:SetScript("OnUpdate", onUpdate) end

-- Ends the effect that plays and forgets those waiting.
function Effects.Stop()
  queue, busyUntil = {}, 0
  Art.Stop()
  driver:SetScript("OnUpdate", nil)
end

function Effects.Init(store) settings = store end

-- The Drops that finished just now (Watch:Read), me = the player's full name:
-- each worth an effect of a wanted kind waits for its turn.
function Effects.Finished(drops, me)
  if not settings or not settings:Get("on") then return end
  for _, d in ipairs(drops) do
    local effect = RollEffect.Of(d, me, ns.Game.Quality(d.itemID))
    if effect and settings:Wants(effect.kind) then
      effect.key, effect.icon = d.key, ns.Game.ItemIcon(d.itemID)
      effect.quality = ns.Game.QualityRGB(d.itemID)
      queue[#queue + 1] = { effect = effect, at = clock }
      start()
    end
  end
end

-- Try buttons -----------------------------------------------------------------------------

local SAMPLES = {
  win = { head = "Jackpot!", sub = "99 beats 79", icon = "Interface\\Icons\\INV_Scroll_03", quality = { 0.64, 0.21, 0.93 } },
  luck = { head = "With a 27?!", sub = "Everyone else was worse", icon = "Interface\\Icons\\INV_Scroll_06", quality = { 0.12, 1, 0 } },
  close = { head = "So close", sub = "99 to Ann's 100", icon = "Interface\\Icons\\INV_Chest_Cloth_16", quality = { 0, 0.44, 0.87 } },
  tie = { head = "Tied at 100", sub = "The game picked Ann", icon = "Interface\\Icons\\INV_Gauntlets_06", quality = { 0.12, 1, 0 } },
  one = { head = "You rolled a 1", sub = "Ann did better", icon = "Interface\\Icons\\INV_Crown_01", quality = { 0, 0.44, 0.87 } },
}

-- Plays kind at once with a made-up result, also while the effects are off.
-- With the Board's Preview open a lost item goes to the Winner of its sample.
function Effects.Try(kind)
  if not settings then return end
  Effects.Stop()
  local s = SAMPLES[kind]
  play({ kind = kind, head = s.head, sub = s.sub, icon = s.icon, quality = s.quality, key = ns.Board.SAMPLE_WON })
  start()
end

-- Edit layout (OmnyForever.RegisterAnchor) ---------------------------------------------
Effects.ANCHOR = "NeedyGreedy.Candle"

function Effects.AnchorSize()
  local k = size()
  return 110 * k, 210 * k
end

function Effects.AnchorRead() return settings and settings:CandlePlace() end

function Effects.AnchorDefault()
  return { point = DEFAULT.point, relPoint = DEFAULT.relPoint, x = DEFAULT.x, y = DEFAULT.y }
end

function Effects.AnchorSave(p)
  if settings then settings:SetCandlePlace(p) end
end

if OmnyForever.RegisterAnchor then
  OmnyForever.RegisterAnchor(Effects.ANCHOR, {
    module = "NeedyGreedy",
    label = "Roll effect candle",
    accent = { C.accent[1], C.accent[2], C.accent[3] },
    size = Effects.AnchorSize,
    read = Effects.AnchorRead,
    default = Effects.AnchorDefault,
    save = Effects.AnchorSave,
  })
end
