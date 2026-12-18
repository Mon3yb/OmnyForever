-- Omny Forever: the Hub's navigation and size (pure Lua, no client calls).
--   Tabs.Groups   the Loaded Modules with a Module Tab, grouped for the
--                 sidebar (Loot, Economy, Character, Play, then any group a
--                 Module names itself, then Other) in a stable order.
--   Tabs.Layout   the Hub's size and scale for a screen: the full Hub with
--                 the sidebar, the compact Hub (sidebar folded into a menu
--                 above the page) when the screen is too narrow, and a
--                 smaller scale when even the compact Hub does not fit.
-- Every page keeps PAGE_W x PAGE_H (838 x 489) in all of them.
local _, ns = ...

local Tabs = {}
ns.Tabs = Tabs

Tabs.PAGE_W, Tabs.PAGE_H = 838, 489
Tabs.NAV_W, Tabs.TITLE_H, Tabs.CONTEXT_H = 176, 40, 30
Tabs.FULL_W = 1 + Tabs.NAV_W + Tabs.PAGE_W + 1 -- 1016: border, sidebar, page, border
Tabs.COMPACT_W = 1 + Tabs.PAGE_W + 1 -- 840
Tabs.HEIGHT = Tabs.TITLE_H + Tabs.CONTEXT_H + Tabs.PAGE_H + 1 -- 560: title bar, context row, page, border

-- The scale the player can ask for in the Overview (Hub scale), and its step.
Tabs.MIN_SCALE, Tabs.MAX_SCALE, Tabs.SCALE_STEP = 0.7, 1.3, 0.05
-- Below this the Hub would be unreadable; a smaller screen gets this scale.
Tabs.FLOOR_SCALE = 0.4

-- The known Modules: group and place in it (docs/UI-Overhaul.md).
local KNOWN = {
  InstaYoink = { "Loot", 1 }, NeedyGreedy = { "Loot", 2 }, LootBoss = { "Loot", 3 },
  GoldDigger = { "Economy", 1 }, DustBuster = { "Economy", 2 }, UwUnravelator = { "Economy", 3 },
  BetaCarrot = { "Character", 1 }, SnackBar = { "Character", 2 }, LockedOut = { "Character", 3 },
  Arcade = { "Play", 1 },
}
local GROUP_ORDER = { "Loot", "Economy", "Character", "Play" }
Tabs.OTHER = "Other"

-- modules = OmnyForever.Modules() (registration order). Only Modules with a
-- Module Tab (`tab`) are listed. A Module may name its group (`group`); an
-- unknown Module without one goes to Other. Returns
--   { { label = "Loot", modules = { def, ... } }, ... }
-- without empty groups. In a group: the known Modules in their place, then
-- the others by name (then key), so registration order never matters.
function Tabs.Groups(modules)
  local byGroup, custom = {}, {}
  for _, m in ipairs(modules or {}) do
    if m.tab then
      local known = KNOWN[m.key]
      local group = type(m.group) == "string" and m.group ~= "" and m.group or known and known[1] or Tabs.OTHER
      if not byGroup[group] then
        byGroup[group] = {}
        local isFixed = group == Tabs.OTHER
        for _, g in ipairs(GROUP_ORDER) do if g == group then isFixed = true end end
        if not isFixed then custom[#custom + 1] = group end
      end
      local list = byGroup[group]
      list[#list + 1] = m
    end
  end
  table.sort(custom)
  local order = {}
  for _, g in ipairs(GROUP_ORDER) do order[#order + 1] = g end
  for _, g in ipairs(custom) do order[#order + 1] = g end
  order[#order + 1] = Tabs.OTHER

  local groups = {}
  for _, g in ipairs(order) do
    local list = byGroup[g]
    if list then
      table.sort(list, function(a, b)
        local ka, kb = KNOWN[a.key], KNOWN[b.key]
        local ra = ka and ka[1] == g and ka[2] or math.huge
        local rb = kb and kb[1] == g and kb[2] or math.huge
        if ra ~= rb then return ra < rb end
        local na, nb = a.name:lower(), b.name:lower()
        if na ~= nb then return na < nb end
        return a.key < b.key
      end)
      groups[#groups + 1] = { label = g, modules = list }
    end
  end
  return groups
end

-- A scale the player may ask for: within MIN..MAX, on the step (nil or
-- junk: 1).
function Tabs.ClampScale(scale)
  scale = tonumber(scale) or 1
  if scale ~= scale then scale = 1 end -- NaN
  scale = math.floor(scale / Tabs.SCALE_STEP + 0.5) * Tabs.SCALE_STEP
  return math.max(Tabs.MIN_SCALE, math.min(Tabs.MAX_SCALE, scale))
end

-- The asked-for scale one step up (+1) or down (-1).
function Tabs.StepScale(scale, dir)
  return Tabs.ClampScale(Tabs.ClampScale(scale) + (dir or 0) * Tabs.SCALE_STEP)
end

local function floor2(x) return math.floor(x * 100 + 1e-6) / 100 end

-- The Hub on a screenW x screenH UIParent (UI units) at the asked-for
-- `scale` (Tabs.ClampScale). Returns { compact, width, height, scale }:
-- width x height in the Hub's own units, scale as SetScale takes it.
--   full     1016 x 560 fits at the asked-for scale (or at the scale the
--            screen's height allows): sidebar on the left.
--   compact  only 840 x 560 fits: the sidebar folds into a menu.
-- The scale only drops below the asked-for one when the height or even the
-- compact width does not fit, never below FLOOR_SCALE.
function Tabs.Layout(screenW, screenH, scale)
  scale = Tabs.ClampScale(scale)
  screenW, screenH = tonumber(screenW) or 0, tonumber(screenH) or 0
  if screenW <= 0 or screenH <= 0 then
    return { compact = false, width = Tabs.FULL_W, height = Tabs.HEIGHT, scale = scale }
  end
  local s = scale
  if Tabs.HEIGHT * s > screenH then s = floor2(screenH / Tabs.HEIGHT) end
  if Tabs.FULL_W * s <= screenW then
    return { compact = false, width = Tabs.FULL_W, height = Tabs.HEIGHT, scale = math.max(Tabs.FLOOR_SCALE, s) }
  end
  if Tabs.COMPACT_W * s > screenW then s = floor2(screenW / Tabs.COMPACT_W) end
  return { compact = true, width = Tabs.COMPACT_W, height = Tabs.HEIGHT, scale = math.max(Tabs.FLOOR_SCALE, s) }
end
