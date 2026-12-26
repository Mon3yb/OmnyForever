-- Arcade, DEBUG ONLY: /oa sprites [discs] [shots per second] [icons]. A throwaway check for
-- Gadget Gauntlet (.scratch/arcade-gadget-gauntlet/issues/01): can the canvas draw a full late Wave
-- smoothly? It moves that many discs, each with a health bar, along two Lanes for 20 seconds, adds
-- short lines as shots, and prints the frame times to chat. It draws as the board games do: a canvas
-- of the board's size, the still part once on .back, the rest every frame between Begin and Finish
-- of .main. "icons" draws each disc as a round icon in a ring (a masked texture), the dearest way a
-- Creep could be drawn. Nothing else of the Arcade uses this file; remove it with ticket 05 (this
-- file, its TOC line, command.sprites in Main.lua and its part of tests/smoke.lua).
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local SpriteCheck = {}
ns.SpriteCheck = SpriteCheck

local W, H, TITLE_H, PAD = 660, 536, 24, 10
local BOARD_W, BOARD_H = 640, 470 -- the board of the game window
local IDLE_FOR, WARM_UP, RUN_FOR = 2, 0.5, 20 -- seconds: empty canvas first, then the run (its first half second is not counted)
local MAX_DISCS, MAX_SHOTS = 400, 200
local SPEED, SHOT_FOR = 60, 0.15 -- px per second; seconds a shot stays
local R = 8
local ICON = "INV_Misc_Bomb_04"

local GROUND, ROAD, SPOT = { 0.13, 0.15, 0.13 }, { 0.30, 0.26, 0.20 }, { 0.45, 0.50, 0.58 }
local TRACK, HP, LOW, SHOT = { 0.05, 0.05, 0.05 }, { 0.345, 0.761, 0.490 }, { 0.898, 0.392, 0.353 }, { 1, 0.88, 0.54 }
local SIDE = { { 0.49, 0.86, 0.54 }, { 0.94, 0.54, 0.50 } }
local ROUND = { round = true }

-- The two Lanes: each a road winding three times across its half of the board.
local function lane(top)
  local points = { { 0, top + 35 }, { 600, top + 35 }, { 600, top + 100 }, { 40, top + 100 }, { 40, top + 165 }, { 640, top + 165 } }
  local length = 0
  for i = 2, #points do
    local a, b = points[i - 1], points[i]
    b.from = length
    length = length + math.abs(b[1] - a[1]) + math.abs(b[2] - a[2])
  end
  points.length = length
  return points
end
local LANES = { lane(20), lane(255) }
local SPOTS = {}
for i, top in ipairs({ 20, 255 }) do
  for _, at in ipairs({ { 120, 68 }, { 320, 68 }, { 520, 68 }, { 120, 133 }, { 320, 133 }, { 520, 133 } }) do
    SPOTS[#SPOTS + 1] = { at[1], top + at[2], lane = i }
  end
end

-- Where a disc is after d px of its Lane (round and round).
local function at(points, d)
  d = d % points.length
  for i = #points, 2, -1 do
    local b = points[i]
    if d >= b.from then
      local a = points[i - 1]
      local span = math.abs(b[1] - a[1]) + math.abs(b[2] - a[2])
      local t = (d - b.from) / span
      return a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t
    end
  end
  return points[1][1], points[1][2]
end

local frame, canvas, note
local run -- the check that is running, nil when none is

local function back(g)
  g:Rect(0, 0, BOARD_W, BOARD_H, GROUND, 1, 1)
  for _, points in ipairs(LANES) do
    for i = 2, #points do
      local a, b = points[i - 1], points[i]
      g:Rect(math.min(a[1], b[1]) - 13, math.min(a[2], b[2]) - 13, math.abs(b[1] - a[1]) + 26, math.abs(b[2] - a[2]) + 26, ROAD, 1, 2)
    end
  end
  for _, s in ipairs(SPOTS) do
    g:Disc(s[1], s[2], 11, SPOT, 1, 3)
    g:Ring(s[1], s[2], 11, TRACK, 1, 4)
  end
end

-- The moving part, every frame: discs with their health bars, then the shots.
local function draw(g, r)
  local drawn = 0
  for i = 1, r.discs do
    local side = (i - 1) % 2 + 1
    local points = LANES[side]
    local perLane = math.ceil(r.discs / 2)
    local x, y = at(points, r.moved + math.floor((i - 1) / 2) * points.length / perLane)
    if r.icons then
      g:Icon(ICON, x, y, 2 * R - 2, 10, ROUND)
      g:Ring(x, y, R, SIDE[side], 1, 11)
      drawn = drawn + 1
    else
      g:Disc(x, y, R, SIDE[side], 1, 10)
    end
    local hp = 1 - ((r.moved / 400 + i * 0.37) % 1) * 0.9
    g:Rect(x - 9, y - R - 6, 18, 3, TRACK, 1, 12)
    g:Rect(x - 8, y - R - 5, 16 * hp, 1, hp < 0.35 and LOW or HP, 1, 13)
    drawn = drawn + 3
  end
  for _, s in ipairs(r.flying) do
    g:Line(s[1], s[2], s[3], s[4], 2, SHOT, s.left / SHOT_FOR, 16)
    drawn = drawn + 1
  end
  return drawn
end

local function shoot(r, dt)
  local flying = r.flying
  for i = #flying, 1, -1 do
    flying[i].left = flying[i].left - dt
    if flying[i].left <= 0 then table.remove(flying, i) end
  end
  r.due = r.due + r.shots * dt
  while r.due >= 1 do
    r.due = r.due - 1
    r.fired = r.fired + 1
    local spot = SPOTS[(r.fired - 1) % #SPOTS + 1]
    local points = LANES[spot.lane]
    local x, y = at(points, r.moved + ((r.fired * 7) % 48) * points.length / 48)
    flying[#flying + 1] = { spot[1], spot[2], x, y, left = SHOT_FOR }
  end
end

local function report(r)
  local average = r.frames > 0 and r.time / r.frames * 1000 or 0
  local line = string.format("Sprites (debug): %d discs%s, %d shots per second (%d shots), up to %d shapes at once. "
    .. "Frame: average %.1f ms (%.0f fps), worst %.1f ms, %d frames in %d s.",
    r.discs, r.icons and " as icons" or "", r.shots, r.fired, r.most, average, average > 0 and 1000 / average or 0, r.worst * 1000, r.frames, RUN_FOR)
  if r.idleFrames > 0 then
    line = line .. string.format(" Empty canvas before: average %.1f ms, worst %.1f ms.", r.idleTime / r.idleFrames * 1000, r.idleWorst * 1000)
  end
  if r.drawFrames > 0 then line = line .. string.format(" Drawing took %.2f ms a frame (worst %.2f ms).", r.drawTime / r.drawFrames, r.drawWorst) end
  ns.App.Print(line)
  note:SetText(string.format("Done: average %.1f ms, worst %.1f ms. The numbers are in the chat.", average, r.worst * 1000))
end

local function tick(dt)
  local r = run
  if not r then return end
  r.age = r.age + dt
  if r.age <= IDLE_FOR then -- the window is open, the canvas empty: what a frame takes here anyway
    r.idleFrames, r.idleTime, r.idleWorst = r.idleFrames + 1, r.idleTime + dt, math.max(r.idleWorst, dt)
    return
  end
  local ran = r.age - IDLE_FOR
  if ran > WARM_UP + RUN_FOR then
    run = nil
    canvas.main:Clear()
    return report(r)
  end
  r.moved = r.moved + SPEED * dt
  shoot(r, dt)
  local before = ns.Game.Clock()
  canvas.main:Begin()
  local drawn = draw(canvas.main, r)
  canvas.main:Finish()
  local took = before and ns.Game.Clock() - before
  if ran <= WARM_UP then return end -- the textures are made in the first frames
  r.frames, r.time, r.worst, r.most = r.frames + 1, r.time + dt, math.max(r.worst, dt), math.max(r.most, drawn)
  if took then r.drawFrames, r.drawTime, r.drawWorst = r.drawFrames + 1, r.drawTime + took, math.max(r.drawWorst, took) end
  r.noteIn = r.noteIn - dt
  if r.noteIn <= 0 then
    r.noteIn = 0.5
    note:SetText(string.format("%d shapes, %.1f ms a frame, %d s left", drawn, r.time / r.frames * 1000, math.ceil(WARM_UP + RUN_FOR - ran)))
  end
end

local function build()
  frame = CreateFrame("Frame", "OmnyArcadeSpriteCheck", UIParent)
  frame:SetSize(W, H)
  frame:SetPoint("CENTER", 0, 20)
  frame:SetFrameStrata("HIGH")
  frame:SetToplevel(true)
  frame:EnableMouse(true)
  Style.Fill(frame, C.bg)
  Style.Border(frame, C.line)
  local bar = Style.TitleBar(frame, "Sprite check (debug)", TITLE_H)
  Style.Movable(frame, bar, function() end)
  local close = Style.Button(bar, "X", 18, 18, function() frame:Hide() end)
  close:SetPoint("RIGHT", -4, 0)
  canvas = ns.Canvas.New(frame, BOARD_W, BOARD_H)
  canvas:SetPoint("TOPLEFT", PAD, -(TITLE_H + PAD))
  note = Style.Text(frame, "GameFontHighlight", C.text)
  note:SetPoint("BOTTOMLEFT", PAD + 2, 9)
  canvas.back:Begin()
  back(canvas.back)
  canvas.back:Finish()
  frame:SetScript("OnUpdate", function(_, dt) tick(dt) end)
  frame:SetScript("OnHide", function()
    if not run then return end
    run = nil
    canvas.main:Clear()
    ns.App.Print("Sprites (debug): stopped, nothing measured.")
  end)
end

-- rest: "[discs] [shots per second] [icons]", 100 discs and no shots when left out.
function SpriteCheck.Run(rest)
  rest = (rest or ""):lower()
  local discs, shots = rest:match("^(%d+)%s*(%d*)")
  if rest ~= "" and not discs then
    return ns.App.Print("/oa sprites [discs] [shots per second] [icons] - debug: e.g. /oa sprites 100 30")
  end
  if not frame then build() end
  run = nil -- before Show and Clear: a check that was running is dropped without a word
  canvas.main:Clear()
  run = {
    discs = math.max(1, math.min(MAX_DISCS, tonumber(discs) or 100)), shots = math.min(MAX_SHOTS, tonumber(shots) or 0),
    icons = rest:find("icons", 1, true) ~= nil, flying = {},
    age = 0, moved = 0, due = 0, fired = 0, most = 0, noteIn = 0,
    frames = 0, time = 0, worst = 0, idleFrames = 0, idleTime = 0, idleWorst = 0, drawFrames = 0, drawTime = 0, drawWorst = 0,
  }
  note:SetText("Empty canvas first, " .. IDLE_FOR .. " s...")
  frame:Show()
  frame:Raise()
end

function SpriteCheck.IsRunning() return run ~= nil end
