-- Arcade: the board of Zeppelin Hunt in the small window of the side games (UI/SideWindow.lua): the sky, theirs that
-- I shoot at or mine with my fleet, and below it a strip with the parts of both fleets. Before the first shot
-- everybody places the fleet: dragging moves a zeppelin, a click turns it, and the right button or the wheel turns the one
-- that is held. The strip has Shuffle and Ready then. A click on the strip shows the other sky until somebody has shot again.
--   local sky = Sky.New(plate, button, click, over, ink)
--       button(parent): a button whose clicks go through in a fight; click(field), over(field or nil, left): the mouse;
--       ink: { mine, theirs } (colours)
--   sky:Layout(cell, x)              puts it into the plate; Sky.STRIP: the height it needs below the fields
--   sky:SetShown(on)
--   sky:Paint(g, hovered, live)      live: my clicks count now; sky.own: my own fleet is what it shows
--   Sky.Line(side, g, name)          what goes on, for the footer: text, "act" (it is about me), "warn" or nil
--   Sky.Score(side, g)               the parts I have hit : the parts they have hit
local _, ns = ...

local Style, Art, Zeppelins = ns.Style, ns.Art, ns.Zeppelins
local C = Style.COLOR
local floor, max, min = math.floor, math.max, math.min

local Sky = {}
Sky.__index = Sky
ns.SideSky = Sky

Sky.STRIP = 32

local W, FIELDS, SALVO, PARTS, FLEET = Zeppelins.KIND.w, Zeppelins.FIELDS, Zeppelins.SALVO, Zeppelins.PARTS, Zeppelins.FLEET
local PAD, GAP = 4, 4 -- the plate's edge; above the strip
local BACK, AIR = { 0.059, 0.110, 0.188 }, { { 0.106, 0.180, 0.310 }, { 0.133, 0.220, 0.365 } } -- the fields, like a chess board
local AIM, INK = { 0.255, 0.392, 0.612 }, { 0.063, 0.125, 0.173 }
local MISS, WHITE = { 0.478, 0.576, 0.722 }, { 1, 1, 1 }
local HULL = 0.66 -- how thick a zeppelin is, of a field
local FITS, NOT = { 0.478, 0.855, 0.612 }, { 0.886, 0.353, 0.353 } -- a zeppelin that is held: where it may lie, and where not
local PALE, DOWN = 0.45, 0.5 -- a part nobody has found; how much darker a zeppelin that is down is, and a part of mine that is hit

local function tint(tex, c, alpha, dark)
  dark = dark or 1
  tex:SetVertexColor(c[1] * dark, c[2] * dark, c[3] * dark, alpha or 1)
end

local function airOf(i) return AIR[1 + (i + floor((i - 1) / W)) % 2] end

local function picture(parent, name, sub)
  local tex = parent:CreateTexture(nil, "ARTWORK", nil, sub)
  Art.Set(tex, name)
  tex:SetPoint("CENTER")
  return tex
end

-- Building ----------------------------------------------------------------------------------------------------

local function newField(sky, i)
  local b = sky.button(sky.frame)
  b.air = Style.Rect(b, WHITE, "BACKGROUND")
  b.air:SetPoint("TOPLEFT", 1, -1)
  b.air:SetPoint("BOTTOMRIGHT")
  b.hull = picture(b, "Stone", 1) -- a round end, or a part alone
  b.beam = b:CreateTexture(nil, "ARTWORK", nil, 1) -- what joins it to its neighbours
  b.beam:SetColorTexture(1, 1, 1, 1)
  b.dot = picture(b, "Stone", 2) -- a miss
  b.cross = picture(b, "Cross", 3) -- a hit
  b.ring = picture(b, "StoneRing", 4)
  b.ask = Style.Text(b, "GameFontHighlightSmall", C.amber, "OVERLAY") -- a shot not answered yet
  b.ask:SetPoint("CENTER")
  b.ask:SetText("?")
  b:SetScript("OnClick", function() sky.click(i) end)
  b:SetScript("OnEnter", function() sky.over(i) end)
  b:SetScript("OnLeave", function() sky.over(nil, i) end)
  return b
end

-- One half of the strip: a word and a square for every part, zeppelin by zeppelin.
local function newFleet(parent, word)
  local half = { pips = {} }
  half.word = Style.Text(parent, "GameFontHighlightSmall", C.dim)
  half.word:SetText(word)
  for i = 1, PARTS do half.pips[i] = Style.Rect(parent, WHITE, "ARTWORK") end
  return half
end

local function newStrip(sky)
  local strip = sky.button(sky.frame)
  Style.Fill(strip, C.panel)
  Style.Highlight(strip, 0.08)
  strip:SetScript("OnClick", function() sky:Turn() end)
  strip:SetScript("OnEnter", function(self)
    if not GameTooltip then return end
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:SetText(sky.own and "Back to their sky" or "Look at your own fleet", 1, 1, 1)
    GameTooltip:AddLine("Each square is a part of a zeppelin. Yours go dark when they are hit, theirs when the whole zeppelin is down.",
      C.dim[1], C.dim[2], C.dim[3], true)
    GameTooltip:Show()
  end)
  strip:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  strip.them, strip.me = newFleet(strip, "Theirs"), newFleet(strip, "Yours")
  return strip
end

local function newBar(sky)
  local bar = CreateFrame("Frame", nil, sky.frame)
  local function add(text, fill, ink, onClick)
    local b = sky.button(bar)
    Style.Fill(b, fill)
    Style.Border(b, C.line)
    Style.Highlight(b)
    b.label = Style.Text(b, "GameFontHighlightSmall", ink)
    b.label:SetPoint("CENTER")
    b.label:SetText(text)
    b:SetScript("OnClick", onClick)
    return b
  end
  bar.shuffle = add("Shuffle", C.button, C.text, function() ns.App.side:Shuffle(sky.id) end)
  bar.ready = add("Ready", C.accent, INK, function() ns.App.side:Ready(sky.id) end)
  return bar
end

-- Placing the fleet ---------------------------------------------------------------------------------------------

-- The field under the mouse as col and row (from 0 on, also outside the sky).
local function under(yard, cell)
  local x, y = GetCursorPosition()
  local scale = yard:GetEffectiveScale()
  return floor((x / scale - yard:GetLeft()) / cell), floor((yard:GetTop() - y / scale) / cell)
end

-- Where the held zeppelin would lie; nil: outside the sky.
function Sky:_target()
  local d = self.held
  return Zeppelins.Cells(#d.cells, d.down and d.col or d.col - d.part + 1, d.down and d.row - d.part + 1 or d.row, d.down)
end

function Sky:_grab()
  local g = ns.App.side:Find(self.id)
  if not g or not ns.App.side:Placing(g) then return end
  local col, row = under(self.yard, self.cell)
  local fleet, field = Zeppelins.Fleet(g.salt), row * W + col + 1
  for n, cells in ipairs(fleet) do
    for part, cell in ipairs(cells) do
      if cell == field and col >= 0 and col < W then
        local _, _, down = Zeppelins.At(cells)
        self.held = { n = n, cells = cells, part = part, down = down, col = col, row = row, fleet = fleet }
        self.yard:SetScript("OnUpdate", function()
          local c, r = under(self.yard, self.cell)
          local d = self.held
          if c == d.col and r == d.row then return end
          d.col, d.row, d.moved = c, r, true
          ns.SideWindow.Refresh()
        end)
        return
      end
    end
  end
end

function Sky:_turnHeld()
  if not self.held then return end
  self.held.down, self.held.moved = not self.held.down, true
  ns.SideWindow.Refresh()
end

function Sky:_drop()
  local d = self.held
  self:_letGo()
  if not d then return end
  local cells
  if d.moved then
    self.held = d
    cells = self:_target()
    self.held = nil
  else cells = Zeppelins.Turned(d.fleet, d.n, d.part) end
  if Zeppelins.Free(d.fleet, cells, d.n) then
    local fleet = { unpack(d.fleet) }
    fleet[d.n] = cells
    ns.App.side:Shuffle(self.id, fleet)
  end
  ns.SideWindow.Refresh()
end

function Sky:_letGo()
  self.held = nil
  self.yard:SetScript("OnUpdate", nil)
end

-- Over the fields while the fleet is placed: a zeppelin is larger than one of them.
local function newYard(sky)
  local yard = sky.button(sky.frame)
  yard:SetFrameLevel((sky.frame:GetFrameLevel() or 1) + 5)
  yard:SetScript("OnMouseDown", function(_, which) if which == "LeftButton" then sky:_grab() else sky:_turnHeld() end end)
  yard:SetScript("OnMouseUp", function(_, which) if which == "LeftButton" then sky:_drop() end end)
  yard:SetScript("OnMouseWheel", function() sky:_turnHeld() end)
  yard:EnableMouseWheel(true)
  yard:SetScript("OnHide", function() sky:_letGo() end)
  yard:Hide()
  return yard
end

function Sky.New(plate, button, click, over, ink)
  local sky = setmetatable({ button = button, click = click, over = over, mine = ink[1], theirs = ink[2], fields = {} }, Sky)
  sky.frame = CreateFrame("Frame", nil, plate)
  sky.frame:SetAllPoints()
  Style.Fill(sky.frame, BACK)
  for i = 1, FIELDS do sky.fields[i] = newField(sky, i) end
  sky.strip, sky.bar, sky.yard = newStrip(sky), newBar(sky), newYard(sky)
  sky.frame:Hide()
  return sky
end

function Sky:SetShown(on) self.frame:SetShown(on) end

-- Sizes ---------------------------------------------------------------------------------------------------------

local function layFleet(half, x, size)
  half.word:ClearAllPoints()
  half.word:SetPoint("TOPLEFT", x, -3)
  local n = 0
  for _, len in ipairs(FLEET) do
    for _ = 1, len do
      n = n + 1
      half.pips[n]:ClearAllPoints()
      half.pips[n]:SetPoint("BOTTOMLEFT", x, 4)
      half.pips[n]:SetSize(size - 1, size - 1)
      x = x + size
    end
    x = x + 4
  end
end

function Sky:Layout(cell, x)
  self.cell, self.body = cell, max(4, floor(cell * HULL / 2) * 2)
  for i, b in ipairs(self.fields) do
    b:SetSize(cell, cell)
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", x + (i - 1) % W * cell, -PAD - floor((i - 1) / W) * cell)
    b.hull:SetSize(self.body, self.body)
    b.dot:SetSize(floor(cell * 0.26), floor(cell * 0.26))
    b.cross:SetSize(floor(cell * 0.5), floor(cell * 0.5))
    b.ring:SetSize(cell - 1, cell - 1)
  end
  local across = W * cell
  self.yard:ClearAllPoints()
  self.yard:SetPoint("TOPLEFT", x, -PAD)
  self.yard:SetSize(across, Zeppelins.KIND.h * cell)
  for _, f in ipairs({ self.strip, self.bar }) do
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", x, -PAD - Zeppelins.KIND.h * cell - GAP)
    f:SetSize(across, Sky.STRIP - GAP)
  end
  local size = min(9, floor((across / 2 - 20) / PARTS))
  layFleet(self.strip.them, 5, size)
  layFleet(self.strip.me, floor(across / 2) + 5, size)
  local half = floor((across - 6) / 2)
  self.bar.shuffle:SetSize(half, 22)
  self.bar.shuffle:SetPoint("LEFT")
  self.bar.ready:SetSize(half, 22)
  self.bar.ready:SetPoint("RIGHT")
end

-- What it shows -------------------------------------------------------------------------------------------------

-- What a look at the other sky holds for: until the next shot of anybody.
local function moment(g) return g.id .. "." .. #g.moves .. "." .. g.s[1] + g.s[2] + g.s[3] end

function Sky:Turn()
  self.peek = self.peek ~= self.now and self.now or nil
  if GameTooltip then GameTooltip:Hide() end
  ns.SideWindow.Paint()
end

-- Where in its list a shooter's last salvo begins.
local function lastFrom(shots) return max(1, floor((#shots - 1) / SALVO) * SALVO + 1) end

-- The zeppelins of a fleet as { [field] = the fields of its zeppelin }.
local function byField(fleet)
  local out = {}
  for _, cells in ipairs(fleet) do for _, cell in ipairs(cells) do out[cell] = cells end end
  return out
end

-- The part of a zeppelin on b, joined to its neighbours; cells nil: none is there. The round end and the beam lie on
-- each other, so a pale one is mixed with the air instead of being see-through.
function Sky:_hull(b, i, cells, c, pale, dark)
  local before, after, down = false, false, false
  for _, cell in ipairs(cells or {}) do
    if cell == i - 1 then before = true elseif cell == i + 1 then after = true
    elseif cell == i - W then before, down = true, true elseif cell == i + W then after, down = true, true end
  end
  b.hull:SetShown(cells ~= nil and not (before and after))
  b.beam:SetShown(before or after)
  if not cells then return end
  local ink, air = {}, airOf(i)
  for k = 1, 3 do ink[k] = (c[k] * pale + air[k] * (1 - pale)) * dark end
  tint(b.hull, ink)
  if not (before or after) then return end
  tint(b.beam, ink)
  local side, half = floor((self.cell - self.body) / 2), floor(self.cell / 2)
  local from, to = before and 0 or half, after and 0 or half
  b.beam:ClearAllPoints()
  if down then
    b.beam:SetPoint("TOPLEFT", side, -from)
    b.beam:SetPoint("BOTTOMRIGHT", -side, to)
  else
    b.beam:SetPoint("TOPLEFT", from, -side)
    b.beam:SetPoint("BOTTOMRIGHT", -to, side)
  end
end

-- hits[n]: how many parts of zeppelin n are dark.
local function paintFleet(half, c, hits, chosen)
  local ink, n = chosen and C.text or C.dim, 0
  half.word:SetTextColor(ink[1], ink[2], ink[3])
  for ship, len in ipairs(FLEET) do
    for part = 1, len do
      n = n + 1
      tint(half.pips[n], c, part <= hits[ship] and 0.22 or 1)
    end
  end
end

local function hitsOfMine(fleet, shot)
  local out = {}
  for i in ipairs(FLEET) do
    out[i] = 0
    for _, cell in ipairs(fleet[i] or {}) do if shot[cell] then out[i] = out[i] + 1 end end
  end
  return out
end

-- Of theirs only whole zeppelins are known. down: Zeppelins.Downed.
local function hitsOfTheirs(down)
  local out, seen = {}, {}
  for i in ipairs(FLEET) do out[i] = 0 end
  for _, cells in pairs(down) do
    if not seen[cells] then
      seen[cells] = true
      for ship, len in ipairs(FLEET) do
        if len == #cells and out[ship] == 0 then
          out[ship] = len
          break
        end
      end
    end
  end
  return out
end

function Sky:Paint(g, hovered, live)
  local side, me = ns.App.side, g.seat
  local st, placing, draft = side:Board(g), side:Placing(g), side:Draft(g)
  self.id, self.now = g.id, moment(g)
  if self.peek ~= self.now then self.peek = nil end
  self.own = placing or side:Waits4Map(g) or self.peek ~= nil
  local own, told = self.own, g.told or ""
  local shots, shot = st.shots[own and 3 - me or me], st.shot[own and 3 - me or me]
  local fleet = g.salt and Zeppelins.Fleet(g.salt) or {}
  local sunk = Zeppelins.Downed(g.down or "")
  local held, there, fits = placing and self.held, nil, nil
  if held then
    there, fits = self:_target(), nil
    fits = Zeppelins.Free(held.fleet, there, held.n)
    fleet = { unpack(held.fleet) }
    fleet[held.n] = {}
  end
  -- What lies there: my fleet; of theirs what is down, and all of it once their map is open.
  local ships = own and byField(fleet) or g.open and byField(Zeppelins.Fleet(g.open) or {}) or sunk
  local down = own and Zeppelins.Sunk(fleet, shot) or sunk
  local answer, aimed, last, lifted = {}, {}, {}, {}
  for _, cell in ipairs(there or {}) do lifted[cell] = true end
  for n, field in ipairs(shots) do
    answer[field] = own and (ships[field] and "h" or "m") or not own and n <= #told and told:sub(n, n) or "?"
  end
  if not own then for _, field in ipairs(draft) do aimed[field] = true end end
  if not draft[1] and not side:Result(g) then for n = lastFrom(shots), #shots do last[shots[n]] = true end end
  for i, b in ipairs(self.fields) do
    local said = answer[i]
    local hit = said == "h" or said == "s"
    if lifted[i] then self:_hull(b, i, there, fits and FITS or NOT, 1, 1)
    else self:_hull(b, i, ships[i] or hit and { i } or nil, own and self.mine or self.theirs, (hit or own) and 1 or PALE, (down[i] or own and hit) and DOWN or 1) end
    b.dot:SetShown(said == "m")
    tint(b.dot, MISS)
    b.cross:SetShown(hit)
    b.ask:SetShown(said == "?")
    local aim = live and not own and hovered == i and not said and (aimed[i] or #draft < SALVO)
    local air = aim and AIM or airOf(i)
    tint(b.air, air)
    b.ring:SetShown(aimed[i] or last[i] or false)
    tint(b.ring, aimed[i] and self.mine or WHITE, aimed[i] and 1 or 0.7)
  end
  self.bar:SetShown(placing)
  self.yard:SetShown(placing)
  self.strip:SetShown(not placing)
  paintFleet(self.strip.them, self.theirs, hitsOfTheirs(sunk), not own)
  paintFleet(self.strip.me, self.mine, hitsOfMine(fleet, st.shot[3 - me]), own)
end

-- The footer ------------------------------------------------------------------------------------------------------

-- How many of a shooter's last salvo have hit; nil while they have not shot, or it is not known yet.
local function lastHits(shots, answers)
  if #shots == 0 or #answers < #shots then return nil end
  local n = 0
  for i = lastFrom(shots), #shots do if answers:sub(i, i) ~= "m" then n = n + 1 end end
  return n
end

function Sky.Line(side, g, name)
  if side:Placing(g) then
    local held = ns.SideWindow.sky and ns.SideWindow.sky.held
    if not held or not held.moved then return "Drag to move, click to turn", "act" end
    if Zeppelins.Free(held.fleet, ns.SideWindow.sky:_target(), held.n) then return "Right click turns it", "act" end
    return "No room for it there", "warn"
  end
  if side:Waits4Map(g) then return name .. " still hides a fleet" end
  local st, me = side:Board(g), g.seat
  if side:MyMove(g) then
    local left = SALVO - #side:Draft(g)
    if left < SALVO then return left == 1 and "1 more shot" or left .. " more shots", "act" end
    if st.lastSalvo then return "Your last salvo!", "warn" end
    local n = lastHits(st.shots[3 - me], Zeppelins.Answers(Zeppelins.Fleet(g.salt), st.shots[3 - me]))
    if not n then return "Three shots", "act" end
    return n == 0 and name .. " missed" or name .. " hit " .. n .. " of " .. SALVO, "act"
  end
  if #st.shots[me] == 0 then return name .. " shoots first" end
  local n = lastHits(st.shots[me], g.told or "")
  if not n then return "On its way..." end
  if st.lastSalvo then return "All down! One last salvo" end
  return n == 0 and "All missed" or "You hit " .. n .. " of " .. SALVO
end

function Sky.Score(side, g)
  local hits = side:Board(g).hits
  return hits[g.seat] .. " : " .. hits[3 - g.seat] .. " of " .. PARTS
end
