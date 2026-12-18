-- Omny Forever: the Hub's navigation and size (pure Lua, no client calls).
--   Tabs.Groups   the Loaded Modules with a Module Tab, grouped for the
--                 sidebar (Loot, Economy, Character, Play, then any group a
--                 Module names itself, then Other) in a stable order.
--   Tabs.Layout   saved dimensions limited to the available screen.
local _, ns = ...

local Tabs = {}
ns.Tabs = Tabs

Tabs.PAGE_W, Tabs.PAGE_H = 838, 489
Tabs.NAV_W, Tabs.TITLE_H, Tabs.CONTEXT_H = 176, 40, 30
Tabs.FULL_W = 1 + Tabs.NAV_W + Tabs.PAGE_W + 1 -- 1016: border, sidebar, page, border
Tabs.COMPACT_W = 1 + Tabs.PAGE_W + 1 -- 840
Tabs.HEIGHT = Tabs.TITLE_H + Tabs.CONTEXT_H + Tabs.PAGE_H + 1 -- 560: title bar, context row, page, border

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

-- Keep normal text size. Only shrink when even the minimum window cannot fit.
function Tabs.Layout(sw, sh, size)
  if type(size) ~= "table" then size = {} end
  sw, sh = tonumber(sw) or 0, tonumber(sh) or 0
  if sw <= 0 or sh <= 0 then sw, sh = Tabs.FULL_W, Tabs.HEIGHT end
  local fit = math.min(1, sw / Tabs.COMPACT_W, sh / Tabs.HEIGHT)
  local scale = math.max(Tabs.FLOOR_SCALE, math.floor(fit * 100) / 100)
  local function dim(value, fallback, min, max)
    return math.max(min, math.min(math.floor(max / scale), math.floor((tonumber(value) or fallback) + 0.5)))
  end
  local width = dim(size.width, sw / scale >= Tabs.FULL_W and Tabs.FULL_W or Tabs.COMPACT_W, Tabs.COMPACT_W, sw)
  return { compact = width < Tabs.FULL_W, width = width,
    height = dim(size.height, Tabs.HEIGHT, Tabs.HEIGHT, sh), scale = scale }
end
