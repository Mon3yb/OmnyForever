-- Core/Rules.lua: when to Yoink, and which slots are Left Behind.
local H = require("harness")
local ns = H.loadCore()
local Rules = ns.Rules

print("Rules")

H.test("Yoinks when auto-loot is on and Shift is not held", function()
  H.eq(Rules.Gate(true, true, false), true)
end)

H.test("Shift flips auto-loot: held with auto-loot on opens the window, with it off Yoinks", function()
  H.eq(Rules.Gate(true, true, true), false)
  H.eq(Rules.Gate(true, false, true), true)
  H.eq(Rules.Gate(true, false, false), false)
end)

H.test("never Yoinks with Fast Loot off", function()
  H.eq(Rules.Gate(false, true, false), false)
  H.eq(Rules.Gate(false, false, true), false)
end)

H.test("Own auto-loot: every window is Yoinked, whatever the game's setting, unless Shift is held", function()
  H.eq(Rules.Gate(true, false, false, true), true)
  H.eq(Rules.Gate(true, nil, false, true), true)
  H.eq(Rules.Gate(true, true, false, true), true)
  H.eq(Rules.Gate(true, false, true, true), false)
  H.eq(Rules.Gate(false, false, false, true), false)
end)

H.test("Own auto-loot turns the game's auto-loot off and remembers it was on", function()
  H.eq({ Rules.AutoLootPlan(true, true, true, nil) }, { false, true })
end)

H.test("Own auto-loot leaves an auto-loot that is off alone, and keeps what it remembers", function()
  H.eq({ Rules.AutoLootPlan(true, true, false, nil) }, { nil, nil })
  H.eq({ Rules.AutoLootPlan(true, true, false, true) }, { nil, true })
  H.eq({ Rules.AutoLootPlan(true, true, nil, true) }, { nil, true })
end)

H.test("Own auto-loot off (or Fast Loot off) puts the game's auto-loot back as it was", function()
  H.eq({ Rules.AutoLootPlan(true, false, false, true) }, { true, nil })
  H.eq({ Rules.AutoLootPlan(false, true, false, true) }, { true, nil })
  H.eq({ Rules.AutoLootPlan(true, false, false, nil) }, { nil, nil })
  H.eq({ Rules.AutoLootPlan(true, false, true, nil) }, { nil, nil })
end)

-- Left Behind ---------------------------------------------------------------------------

local BOE, BOP, QUEST_BOUND = 2, 1, 4
local UNKNOWN = {} -- a bind type not known yet (nil in the slot)
local function item(fields)
  local s = { kind = "item", quality = 2, bind = BOE }
  for k, v in pairs(fields or {}) do s[k] = v end
  for k, v in pairs(s) do if v == UNKNOWN then s[k] = nil end end
  return s
end
local function ctx(fields)
  local c = { bop = "group", inGroup = false, master = false, threshold = 2, bagsFull = false }
  for k, v in pairs(fields or {}) do c[k] = v end
  for k, v in pairs(c) do if v == UNKNOWN then c[k] = nil end end
  return c
end

H.test("a BoE item is looted", function()
  H.eq(Rules.LeftBehind(item(), ctx()), nil)
end)

H.test("BoP 'group': a BoP item is Left Behind in a group, looted solo", function()
  H.eq(Rules.LeftBehind(item({ bind = BOP }), ctx({ inGroup = true })), "bop")
  H.eq(Rules.LeftBehind(item({ bind = BOP }), ctx({ inGroup = false })), nil)
end)

H.test("BoP 'off' loots BoP items in a group, 'always' leaves them also solo", function()
  H.eq(Rules.LeftBehind(item({ bind = BOP }), ctx({ bop = "off", inGroup = true })), nil)
  H.eq(Rules.LeftBehind(item({ bind = BOP }), ctx({ bop = "always", inGroup = false })), "bop")
end)

H.test("an item whose bind type is not known yet counts as BoP", function()
  H.eq(Rules.LeftBehind(item({ bind = UNKNOWN }), ctx({ inGroup = true })), "bop")
  H.eq(Rules.LeftBehind(item({ bind = UNKNOWN }), ctx({ inGroup = false })), nil)
end)

H.test("quest items are always looted, BoP or not known, also with BoP 'always'", function()
  H.eq(Rules.LeftBehind(item({ bind = BOP, quest = true }), ctx({ bop = "always" })), nil)
  H.eq(Rules.LeftBehind(item({ bind = UNKNOWN, quest = true }), ctx({ bop = "always" })), nil)
  H.eq(Rules.LeftBehind(item({ bind = QUEST_BOUND }), ctx({ bop = "always" })), nil)
end)

H.test("money and currency are never Left Behind for BoP", function()
  H.eq(Rules.LeftBehind({ kind = "money" }, ctx({ bop = "always" })), nil)
  H.eq(Rules.LeftBehind({ kind = "currency" }, ctx({ bop = "always" })), nil)
end)

H.test("master loot: items at or above the threshold are never touched, also quest items", function()
  local master = ctx({ master = true, threshold = 3, bop = "off", inGroup = true })
  H.eq(Rules.LeftBehind(item({ quality = 3 }), master), "master")
  H.eq(Rules.LeftBehind(item({ quality = 4, quest = true }), master), "master")
  H.eq(Rules.LeftBehind(item({ quality = 2 }), master), nil)
end)

H.test("master loot: an item of unknown quality is not touched, an unknown threshold is Uncommon", function()
  H.eq(Rules.LeftBehind(item({ quality = UNKNOWN }), ctx({ master = true, bop = "off" })), "master")
  H.eq(Rules.LeftBehind(item({ quality = 2 }), ctx({ master = true, threshold = UNKNOWN, bop = "off" })), "master")
  H.eq(Rules.LeftBehind(item({ quality = 1 }), ctx({ master = true, threshold = UNKNOWN, bop = "off" })), nil)
end)

H.test("full bags: items are Left Behind, money still taken", function()
  H.eq(Rules.LeftBehind(item({ bind = BOE }), ctx({ bagsFull = true })), "full")
  H.eq(Rules.LeftBehind({ kind = "money" }, ctx({ bagsFull = true })), nil)
end)

H.test("a locked slot (a roll running on it) is Left Behind", function()
  H.eq(Rules.LeftBehind(item({ locked = true }), ctx()), "locked")
end)

-- Always Yoink --------------------------------------------------------------------------

local MOTE = 1000013 -- a BoP crafting mat on the Always Yoink list
local ALWAYS = { [MOTE] = true }

H.test("Always Yoink: a BoP item on the list is looted in a group, also with BoP 'always'", function()
  H.eq(Rules.LeftBehind(item({ id = MOTE, bind = BOP }), ctx({ inGroup = true, always = ALWAYS })), nil)
  H.eq(Rules.LeftBehind(item({ id = MOTE, bind = BOP }), ctx({ bop = "always", always = ALWAYS })), nil)
end)

H.test("Always Yoink: a BoP item not on the list is still Left Behind", function()
  H.eq(Rules.LeftBehind(item({ id = 12345, bind = BOP }), ctx({ inGroup = true, always = ALWAYS })), "bop")
  H.eq(Rules.LeftBehind(item({ id = UNKNOWN, bind = BOP }), ctx({ inGroup = true, always = ALWAYS })), "bop")
end)

H.test("Always Yoink: an unknown bind type counts as BoP unless the item is on the list", function()
  H.eq(Rules.LeftBehind(item({ id = 12345, bind = UNKNOWN }), ctx({ inGroup = true, always = ALWAYS })), "bop")
  H.eq(Rules.LeftBehind(item({ id = MOTE, bind = UNKNOWN }), ctx({ inGroup = true, always = ALWAYS })), nil)
end)

H.test("Always Yoink only touches the BoP rule: master loot, full bags and locked slots stay", function()
  local on = { id = MOTE, bind = BOP, quality = 3 }
  H.eq(Rules.LeftBehind(item(on), ctx({ master = true, threshold = 2, inGroup = true, always = ALWAYS })), "master")
  H.eq(Rules.LeftBehind(item(on), ctx({ bagsFull = true, inGroup = true, always = ALWAYS })), "full")
  H.eq(Rules.LeftBehind(item({ id = MOTE, bind = BOP, locked = true }), ctx({ inGroup = true, always = ALWAYS })), "locked")
end)

H.test("Always Yoink: which slots are taken only because of the list", function()
  local group = ctx({ inGroup = true, always = ALWAYS })
  H.eq(Rules.AlwaysYoinked(item({ id = MOTE, bind = BOP }), group), true)
  H.eq(Rules.AlwaysYoinked(item({ id = MOTE, bind = BOP }), ctx({ inGroup = false, always = ALWAYS })), false)
  H.eq(Rules.AlwaysYoinked(item({ id = MOTE, bind = BOE }), group), false)
  H.eq(Rules.AlwaysYoinked(item({ id = MOTE, bind = BOP, quest = true }), group), false)
  H.eq(Rules.AlwaysYoinked(item({ id = MOTE, bind = BOP }), ctx({ inGroup = true, bagsFull = true, always = ALWAYS })), false)
  H.eq(Rules.AlwaysYoinked(item({ id = 12345, bind = BOP }), group), false)
end)

H.test("Always Yoink: no list or a broken one changes nothing", function()
  H.eq(Rules.LeftBehind(item({ id = MOTE, bind = BOP }), ctx({ inGroup = true })), "bop")
  H.eq(Rules.LeftBehind(item({ id = MOTE, bind = BOP }), ctx({ inGroup = true, always = "junk" })), "bop")
end)

H.test("Boss mail: Never Yoink first, then the mail, over full bags; Always Yoink loots it", function()
  local function mailed(change) return item({ id = MOTE, bind = BOP, mail = change }) end
  H.eq(Rules.LeftBehind(mailed({}), ctx({ bagsFull = true })), "mail")
  H.eq(Rules.LeftBehind(mailed({}), ctx({ always = { [MOTE] = true } })), nil)
  H.eq(Rules.LeftBehind(mailed({}), ctx({ never = { [MOTE] = true } })), "never")
  H.eq(Rules.LeftBehind(mailed(nil), ctx({})), nil)
end)

-- Full bags -----------------------------------------------------------------------------

local BAG_TEXTS = { "Inventory is full.", "You can't carry any more of those items." }

H.test("the game's inventory-full messages say the bags are full", function()
  H.eq(Rules.BagFull("Inventory is full.", BAG_TEXTS), true)
  H.eq(Rules.BagFull("You can't carry any more of those items.", BAG_TEXTS), true)
end)

H.test("other messages, no message or no known texts do not", function()
  H.eq(Rules.BagFull("You are too far away!", BAG_TEXTS), false)
  H.eq(Rules.BagFull(nil, BAG_TEXTS), false)
  H.eq(Rules.BagFull("Inventory is full.", {}), false)
end)

H.test("an item can be sold at the auction house unless it is BoP or a quest item; an unknown bind type can", function()
  local R = ns.Rules
  H.eq({ R.CanSell(0), R.CanSell(2), R.CanSell(3), R.CanSell(1), R.CanSell(4), R.CanSell(nil) },
    { true, true, true, false, false, true })
end)
