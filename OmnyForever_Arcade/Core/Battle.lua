-- Arcade: the Hooligans of Hogger's Hooligans and their Battle. Two armies in, who won and a
-- recording out. No chance: the same two armies always give the same Battle, and mirrored armies
-- the mirrored one. For that every Hooligan decides on what the tick began with, everything a
-- tick does lands together at its end, and no rule looks at the Seat: ties go by a Hooligan's
-- place as its own side counts it. Whole numbers only. Pure.
--
-- An army: { { k (kind), s (Stars, 1 to 3), at (field of its own half: column * 7 + row, column 0
-- at the back and 3 at the front) }, ... }. On the board Seat 1 stands left: x 0 .. 7, y 0 .. 6.
local _, ns = ...

local floor, max, min, abs = math.floor, math.max, math.min, math.abs

local Battle = { W = 8, H = 7, DEPTH = 4, PER_SECOND = 10, TICKS = 300 }
ns.Battle = Battle

local STUN, FROG, SLOW, HIDE = 15, 30, 20, 20 -- ticks
local STAR = { 10, 18, 32 } -- tenths: health and damage of one, two and three Stars
Battle.STARS = #STAR

Battle.GANGS = { "A", "H", "S", "O" }
Battle.GANG = {
  A = { name = "Alliance", bonus = { "takes 10% less damage", "takes 25% less damage" }, pct = { 90, 75 } },
  H = { name = "Horde", bonus = { "hits 10% harder", "hits 25% harder" }, pct = { 110, 125 } },
  S = { name = "Scourge", bonus = { "heals 40 on a kill", "heals 100 on a kill" }, heal = { 40, 100 } },
  O = { name = "Outlaws", bonus = { "attacks 10% faster", "attacks 20% faster" }, pct = { 90, 80 } },
}

-- hp, dmg, at (ticks between attacks), range (fields), move (ticks a step takes, 3 unless said),
-- rage (what the ability needs; none: the ability is always on).
Battle.KIND = {
  footman = { name = "Footman", gang = "A", cost = 1, hp = 550, dmg = 40, at = 10, range = 1, text = "Takes 30% less damage from ranged attacks." },
  rifleman = { name = "Rifleman", gang = "A", cost = 1, hp = 350, dmg = 60, at = 12, range = 4, text = "Shoots from very far away." },
  uther = { name = "Uther", gang = "A", cost = 2, hp = 750, dmg = 45, at = 10, range = 1, rage = 60, text = "Holy Light: heals the ally with the least health." },
  jaina = { name = "Jaina", gang = "A", cost = 3, hp = 600, dmg = 70, at = 12, range = 3, rage = 50, text = "Blizzard: hurts and slows every enemy around her target." },
  grunt = { name = "Grunt", gang = "H", cost = 1, hp = 600, dmg = 45, at = 10, range = 1, text = "Hits harder the less health he has." },
  headhunter = { name = "Headhunter", gang = "H", cost = 1, hp = 420, dmg = 55, at = 12, range = 3, text = "The spear flies on to the next enemy in the row." },
  witchdoctor = { name = "Witch Doctor", gang = "H", cost = 2, hp = 520, dmg = 52, at = 12, range = 3, rage = 50, text = "Hex: turns the strongest enemy into a frog for a moment." },
  cairne = { name = "Cairne", gang = "H", cost = 3, hp = 960, dmg = 62, at = 11, range = 1, rage = 60, text = "War Stomp: hurts and stuns every enemy next to him." },
  ghoul = { name = "Ghoul", gang = "S", cost = 1, hp = 500, dmg = 42, at = 9, range = 1, text = "Heals when someone next to it dies." },
  abomination = { name = "Abomination", gang = "S", cost = 2, hp = 950, dmg = 45, at = 12, range = 1, text = "Hurts every enemy next to it all the time." },
  necromancer = { name = "Necromancer", gang = "S", cost = 2, hp = 520, dmg = 56, at = 12, range = 3, text = "Raises a skeleton where the first ally falls." },
  lichking = { name = "The Lich King", gang = "S", cost = 3, hp = 800, dmg = 85, at = 11, range = 3, text = "Whoever he kills rises as a Ghoul on his side." },
  murloc = { name = "Murloc", gang = "O", cost = 1, hp = 360, dmg = 30, at = 6, range = 1, move = 2, text = "Quick and frail." },
  golem = { name = "Harvest Golem", gang = "O", cost = 1, hp = 520, dmg = 40, at = 10, range = 1, text = "Falls apart into a small golem once." },
  hogger = { name = "Hogger", gang = "O", cost = 2, hp = 740, dmg = 50, at = 10, range = 1, text = "Goes wild below half health: attacks twice as fast." },
  vancleef = { name = "Edwin VanCleef", gang = "O", cost = 3, hp = 560, dmg = 80, at = 8, range = 1, text = "Leaps at the farthest enemy, hidden for 2 seconds. His first strike hits twice as hard." },
  -- Raised in a Battle and gone after it.
  skeleton = { name = "Skeleton", cost = 0, hp = 300, dmg = 35, at = 10, range = 1, text = "Raised by a Necromancer." },
  mini = { name = "Small Golem", cost = 0, hp = 200, dmg = 25, at = 10, range = 1, text = "What is left of a Harvest Golem." },
}
-- The Hooligans the Shop sells, in a fixed order (the Shop picks by it).
Battle.ORDER = { "footman", "rifleman", "grunt", "headhunter", "ghoul", "murloc", "golem",
  "uther", "witchdoctor", "abomination", "necromancer", "hogger", "jaina", "cairne", "lichking", "vancleef" }
Battle.BY_COST = { {}, {}, {} }
for _, k in ipairs(Battle.ORDER) do table.insert(Battle.BY_COST[Battle.KIND[k].cost], k) end

local KIND, GANG = Battle.KIND, Battle.GANG

-- Health and damage of a kind with that many Stars.
function Battle.Numbers(kind, star)
  local k = KIND[kind]
  return floor(k.hp * STAR[star] / 10), floor(k.dmg * STAR[star] / 10)
end

-- The Gang bonuses of an army: { A = 0 | 1 | 2, ... } and how many different Hooligans of each it has.
function Battle.Levels(army)
  local seen, count, level = {}, { A = 0, H = 0, S = 0, O = 0 }, {}
  for _, u in ipairs(army) do
    local g = KIND[u.k].gang
    if g and not seen[u.k] then
      seen[u.k] = true
      count[g] = count[g] + 1
    end
  end
  for g, n in pairs(count) do level[g] = n >= 4 and 2 or n >= 2 and 1 or 0 end
  return level, count
end

local function cheb(a, b) return max(abs(a.x - b.x), abs(a.y - b.y)) end
-- A Hooligan's place as its own side counts it: the same for a Hooligan and its mirror image.
local function own(u) return (u.team == 1 and u.x or 7 - u.x) * 7 + u.y end
local function before(a, b)
  local ka, kb = own(a), own(b)
  if ka ~= kb then return ka < kb end
  return a.team < b.team -- mirror images: nothing they do in a tick depends on which comes first
end

-- Fights it out. record: keep what the playback needs. Returns { winner (1, 2, 0: a draw), left =
-- { n, n } (bought Hooligans still standing), ticks, timeUp (a draw because the time ran out: both still have somebody) } and with record: units (by id: kind, star, team,
-- max, raised, sx, sy: the field it began on, before VanCleef's leap), snaps (one per tick, the first before anything happened: x, y, health and a mark
-- per unit, flat; .hits = { from x, y, to x, y, ranged } flat; .done = the damage dealt so far by id), events ({ k, t (tick), x, y, ... }).
function Battle.Run(armies, record)
  local U, occ = {}, {}
  local level = { Battle.Levels(armies[1]), Battle.Levels(armies[2]) }
  local events, snaps, shots = {}, {}, {}
  local tick = 0

  local function at(x, y) return occ[x * 7 + y] end
  local function add(team, kind, star, x, y, raised)
    local k = KIND[kind]
    local u = { id = #U + 1, team = team, kind = kind, star = star, x = x, y = y, m = STAR[star], range = k.range, mv = k.move or 3,
      rage = 0, cd = 0, mcd = 0, stun = 0, frog = 0, slow = 0, aura = 0, hide = kind == "vancleef" and HIDE or 0,
      ambush = kind == "vancleef", raised = raised or false, alive = true }
    u.max, u.dmg = Battle.Numbers(kind, star)
    u.hp, u.done, u.sx, u.sy = u.max, 0, x, y -- done: the damage it has dealt; sx, sy: where it stood before a leap
    U[u.id], occ[x * 7 + y] = u, u
    return u
  end
  for team = 1, 2 do
    for _, a in ipairs(armies[team]) do
      local cx = floor(a.at / 7)
      add(team, a.k, a.s, team == 1 and cx or 7 - cx, a.at % 7)
    end
  end

  local function event(k, x, y, e)
    if not record then return end
    e = e or {}
    e.k, e.t, e.x, e.y = k, tick, x, y
    events[#events + 1] = e
  end
  local function gang(u, g) return KIND[u.kind].gang == g and level[u.team][g] or 0 end

  local function living()
    local list = {}
    for _, u in ipairs(U) do if u.alive then list[#list + 1] = u end end
    table.sort(list, before)
    return list
  end

  -- VanCleef leaps before anything else: all of them at once, from where everybody started. For that nobody lands on
  -- a field that was taken then, also when its Hooligan has just leapt away, and nobody lands on his own half: so the
  -- leaps of one side never get in the way of the other's.
  do
    local leaps = {}
    for _, u in ipairs(living()) do
      if u.kind == "vancleef" then
        local far, fd
        for _, e in ipairs(U) do
          if e.team ~= u.team then
            local d = cheb(u, e) * 1000 + (6 - e.y) * 30 + (27 - own(e))
            if not fd or d > fd then far, fd = e, d end
          end
        end
        if far then leaps[#leaps + 1] = { u, far.x, far.y } end
      end
    end
    local SPOTS = { { 1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { 1, -1 }, { -1, 0 }, { -1, 1 }, { -1, -1 } }
    local start = {}
    for field in pairs(occ) do start[field] = true end
    for _, l in ipairs(leaps) do
      local u, dir = l[1], l[1].team == 1 and 1 or -1
      for _, s in ipairs(SPOTS) do
        local x, y = l[2] + s[1] * dir, l[3] + s[2]
        local theirs = x >= 0 and x <= 7 and (x >= Battle.DEPTH) == (u.team == 1)
        if theirs and y >= 0 and y <= 6 and not start[x * 7 + y] and not at(x, y) then
          occ[u.x * 7 + u.y] = nil
          u.x, u.y = x, y
          occ[x * 7 + y] = u
          break
        end
      end
    end
  end

  local function snap()
    if not record then return end
    local s = { hits = shots, done = {} }
    for i, u in ipairs(U) do
      s.done[i] = u.done
      local n = i * 4
      s[n - 3], s[n - 2], s[n - 1] = u.x, u.y, u.alive and u.hp or 0
      s[n] = u.stun > 0 and 1 or u.frog > 0 and 2 or u.hide > 0 and 3 or u.slow > 0 and 4 or 0
    end
    snaps[#snaps + 1] = s
    shots = {}
  end
  snap()

  local function nearest(u, list)
    local best, bd
    for _, e in ipairs(list) do
      if e.team ~= u.team and e.hide <= 0 then
        local d = cheb(u, e) * 10000 + abs(u.y - e.y) * 1000 + e.y * 100 + own(e)
        if not bd or d < bd then best, bd = e, d end
      end
    end
    return best
  end

  -- The first step of the shortest way from u to a free field within its range of tg, over the fields that
  -- are free as the tick begins: a search field by field, forwards first, then back, down and up, so
  -- that a Hooligan and its mirror image go the mirrored way. nil when there is none.
  local seen, from, queue, stamp = {}, {}, {}, 0
  local function step(u, tg)
    local dir, range = u.team == 1 and 1 or -1, u.range
    local start = u.x * 7 + u.y
    stamp = stamp + 1
    seen[start] = stamp
    queue[1] = start
    local head, tail = 1, 1
    while head <= tail do
      local f = queue[head]
      head = head + 1
      local fx, fy = floor(f / 7), f % 7
      if f ~= start and max(abs(fx - tg.x), abs(fy - tg.y)) <= range then
        while from[f] ~= start do f = from[f] end
        return floor(f / 7), f % 7
      end
      for i = 1, 4 do
        local x = fx + (i == 1 and dir or i == 2 and -dir or 0)
        local y = fy + (i == 3 and 1 or i == 4 and -1 or 0)
        local n = x * 7 + y
        if x >= 0 and x <= 7 and y >= 0 and y <= 6 and seen[n] ~= stamp and not occ[n] then
          seen[n], from[n] = stamp, f
          tail = tail + 1
          queue[tail] = n
        end
      end
    end
  end

  local function attackTime(u)
    local t = KIND[u.kind].at * 200
    if u.kind == "hogger" and u.hp * 2 < u.max then t = t / 2 end
    local o = gang(u, "O")
    if o > 0 then t = t * GANG.O.pct[o] / 100 end
    if u.slow > 0 then t = t * 3 / 2 end
    return max(2, floor(t / 200))
  end

  local winner = 0
  while tick < Battle.TICKS do
    tick = tick + 1
    local list = living()
    local hits, heals, marks, moves = {}, {}, {}, {}
    local function hit(from, to, d, ranged)
      hits[#hits + 1] = { from = from, to = to, d = d, ranged = ranged }
      if record then
        local n = #shots
        shots[n + 1], shots[n + 2], shots[n + 3], shots[n + 4], shots[n + 5] = from.x, from.y, to.x, to.y, ranged and 1 or 0
      end
    end

    for _, u in ipairs(list) do
      if u.slow > 0 then u.slow = u.slow - 1 end
      if u.hide > 0 then u.hide = u.hide - 1 end
      u.idle = u.stun > 0 or u.frog > 0
      if u.stun > 0 then u.stun = u.stun - 1 elseif u.frog > 0 then u.frog = u.frog - 1 end
    end

    for _, u in ipairs(list) do
      local tg = not u.idle and nearest(u, list)
      if not u.idle and u.kind == "abomination" then
        u.aura = u.aura + 1
        if u.aura >= 10 then
          u.aura = 0
          for _, e in ipairs(list) do
            if e.team ~= u.team and cheb(u, e) <= 1 then hit(u, e, floor(12 * u.m / 10)) end
          end
        end
      end
      if tg then
        if u.cd > 0 then u.cd = u.cd - 1 end
        if u.mcd > 0 then u.mcd = u.mcd - 1 end
        if cheb(u, tg) <= u.range then
          if u.cd <= 0 then
            u.cd = attackTime(u)
            local k = KIND[u.kind]
            if k.rage and u.rage >= k.rage then
              u.rage = 0
              if u.kind == "uther" then
                local low
                for _, a in ipairs(list) do
                  if a.team == u.team and (not low or a.hp * low.max < low.hp * a.max) then low = a end
                end
                heals[#heals + 1] = { low, floor(150 * u.m / 10) }
                event("say", low.x, low.y, { text = "HOLY LIGHT", team = u.team })
              elseif u.kind == "jaina" then
                event("say", tg.x, tg.y, { text = "BLIZZARD", team = u.team })
                for _, e in ipairs(list) do
                  if e.team ~= u.team and cheb(tg, e) <= 1 then
                    hit(u, e, floor(110 * u.m / 10), true)
                    marks[#marks + 1] = { e, "slow", SLOW }
                  end
                end
              elseif u.kind == "witchdoctor" then
                local top
                for _, e in ipairs(list) do
                  if e.team ~= u.team and e.frog <= 0 and (not top or e.dmg > top.dmg) then top = e end
                end
                if top then
                  marks[#marks + 1] = { top, "frog", FROG }
                  event("say", top.x, top.y, { text = "RIBBIT", team = u.team })
                end
              elseif u.kind == "cairne" then
                event("say", u.x, u.y, { text = "WAR STOMP", team = u.team, shake = true })
                for _, e in ipairs(list) do
                  if e.team ~= u.team and cheb(u, e) <= 1 then
                    hit(u, e, floor(40 * u.m / 10))
                    marks[#marks + 1] = { e, "stun", STUN }
                  end
                end
              end
            else
              local d = u.dmg
              if u.ambush then
                u.ambush, d = false, d * 2
                event("say", tg.x, tg.y, { text = "AMBUSH", team = u.team })
              end
              if u.kind == "grunt" then d = d + floor(u.dmg * (u.max - u.hp) * 8 / (u.max * 10)) end
              local h = gang(u, "H")
              if h > 0 then d = floor(d * GANG.H.pct[h] / 100) end
              hit(u, tg, d, u.range > 1)
              if u.kind == "headhunter" then -- the spear flies on along the row to the next enemy, however far
                local dir = u.team == 1 and 1 or -1
                local x = tg.x + dir
                while x >= 0 and x <= 7 do
                  local behind = at(x, tg.y)
                  if behind and behind.team ~= u.team then hit(u, behind, floor(d / 2), true) break end
                  x = x + dir
                end
              end
              u.rage = u.rage + 10
            end
          end
        elseif u.mcd <= 0 then
          -- One field along the shortest way to a field the target can be hit from, around whoever
          -- stands in between; nobody moves when there is no way.
          local bx, by = step(u, tg)
          if bx then moves[#moves + 1] = { u, bx, by } end
        end
      end
    end

    -- Steps: onto fields that were free when the tick began. Two who want the same: the first of the order.
    local taken = {}
    for _, m in ipairs(moves) do
      local u, to = m[1], m[2] * 7 + m[3]
      if not taken[to] then
        taken[to] = true
        m.from = u.x * 7 + u.y
        u.mcd = u.mv * (u.slow > 0 and 2 or 1)
      end
    end
    for _, m in ipairs(moves) do
      if m.from then
        local u = m[1]
        occ[m.from] = nil
        u.x, u.y = m[2], m[3]
        occ[u.x * 7 + u.y] = u
      end
    end

    for _, h in ipairs(heals) do h[1].hp = min(h[1].max, h[1].hp + h[2]) end
    local dead = {}
    for _, h in ipairs(hits) do
      local v = h.to
      if v.alive then
        local d = h.d
        if v.kind == "footman" and h.ranged then d = floor(d * 70 / 100) end
        local a = gang(v, "A")
        if a > 0 then d = floor(d * GANG.A.pct[a] / 100) end
        d = max(1, d)
        h.from.done = h.from.done + min(v.hp, d)
        v.hp, v.rage = v.hp - d, v.rage + 5
        if v.hp <= 0 then
          v.alive, v.by = false, h.from
          occ[v.x * 7 + v.y] = nil
          dead[#dead + 1] = v
        end
      end
    end
    for _, m in ipairs(marks) do
      if m[1].alive then m[1][m[2]] = m[3] end
    end

    table.sort(dead, before)
    for _, v in ipairs(dead) do
      local by = v.by
      event("die", v.x, v.y, { team = v.team })
      local s = gang(by, "S")
      if by.alive and s > 0 then by.hp = min(by.max, by.hp + GANG.S.heal[s]) end
      for _, g in ipairs(U) do
        if g.alive and g.kind == "ghoul" and cheb(g, v) <= 1 then g.hp = min(g.max, g.hp + floor(80 * g.m / 10)) end
      end
      if v.kind == "golem" then
        add(v.team, "mini", 1, v.x, v.y, true)
        event("say", v.x, v.y, { text = "FALLS APART", team = v.team })
      end
      if by.alive and by.kind == "lichking" and not at(v.x, v.y) then
        add(by.team, "ghoul", 1, v.x, v.y, true)
        event("say", v.x, v.y, { text = "RISES", team = by.team })
      end
      if not v.raised then
        for _, n in ipairs(U) do
          if n.alive and n.kind == "necromancer" and n.team == v.team and not n.used and not at(v.x, v.y) then
            n.used = true
            add(n.team, "skeleton", 1, v.x, v.y, true)
            event("say", v.x, v.y, { text = "SKELETON", team = n.team })
          end
        end
      end
    end

    snap()
    local alive = { false, false }
    for _, u in ipairs(U) do if u.alive then alive[u.team] = true end end
    if not alive[1] or not alive[2] then
      winner = alive[1] and 1 or alive[2] and 2 or 0
      break
    end
  end

  local out = { winner = winner, left = { 0, 0 }, ticks = tick, timeUp = false }
  for _, u in ipairs(U) do
    if winner == 0 and u.alive then out.timeUp = true end
    if u.alive and not u.raised then out.left[u.team] = out.left[u.team] + 1 end
  end
  if record then
    out.units, out.snaps, out.events = {}, snaps, events
    for i, u in ipairs(U) do out.units[i] = { kind = u.kind, star = u.star, team = u.team, max = u.max, raised = u.raised, sx = u.sx, sy = u.sy } end
  end
  return out
end
