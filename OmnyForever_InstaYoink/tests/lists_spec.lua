-- The item lists: Always Yoink and Never Yoink in Settings, what an item is
-- typed as (Always.Read), and Never Yoink in Rules.LeftBehind.
local H = require("harness")
local ns = H.loadCore()
local Settings, Always, Rules = ns.Settings, ns.Always, ns.Rules

print("Item lists")

H.test("first start: both lists empty, the currency Toasts on", function()
  local s = Settings.Open({})
  H.eq({ s:Always(), s:Never(), s:ShowCurrency() }, { {}, {}, true })
end)

H.test("Never Yoink: added once, listed by item ID, removed again", function()
  local db = {}
  local s = Settings.Open(db)
  H.eq({ s:Add("never", 7000) }, { true })
  H.eq(s:Add("never", 7000), false, "already on it")
  s:Add("never", 2589)
  H.eq({ s:Never(), s:IsNever(7000), s:ListOf(7000), db.never[7000] }, { { 2589, 7000 }, true, "never", true })
  H.eq({ s:Remove("never", 7000), s:Remove("never", 7000), s:ListOf(7000) }, { true, false, nil })
end)

H.test("an item is on one list at most: adding it to the other one moves it", function()
  local s = Settings.Open({})
  s:Add("always", 12345)
  H.eq({ s:Add("never", 12345) }, { true, "always" })
  H.eq({ s:IsAlways(12345), s:IsNever(12345) }, { false, true })
  H.eq({ s:Add("always", 12345) }, { true, "never" })
  H.eq({ s:IsAlways(12345), s:IsNever(12345) }, { true, false })
end)

H.test("an unknown list or no item ID is refused", function()
  local s = Settings.Open({})
  H.eq({ s:Add("maybe", 1), s:Add("never", 0), s:Add("never", 1.5), s:Add("never", "12") }, { false, false, false, false })
  H.eq(s:List("maybe"), {})
end)

H.test("a saved item on both lists stays on Never Yoink only; junk is dropped", function()
  local db = { always = { [1] = true, [2] = true }, never = { [2] = true, x = true, [3] = "yes" } }
  local s = Settings.Open(db)
  H.eq({ s:Always(), s:Never() }, { { 1 }, { 2 } })
  local broken = Settings.Open({ never = "junk" })
  H.eq(broken:Never(), {})
end)

H.test("the currency switch is kept; junk falls back to on", function()
  local db = {}
  local s = Settings.Open(db)
  s:SetShowCurrency(false)
  H.eq({ s:ShowCurrency(), db.currency }, { false, false })
  H.eq(Settings.Open({ currency = "no" }):ShowCurrency(), true)
end)

-- Always.Read ---------------------------------------------------------------------------

local LINEN = "|cffffffff|Hitem:2589::::::::60:::::|h[Linen Cloth]|h|r"

H.test("an item link, also with |cnIQ colours, and an item ID", function()
  H.eq(Always.Read(LINEN), { id = 2589, how = "link" })
  H.eq(Always.Read("|cnIQ2:|Hitem:7909::::|h[Aquamarine]|h|r"), { id = 7909, how = "link" })
  H.eq(Always.Read("item:1000013"), { id = 1000013, how = "link" })
  H.eq(Always.Read("  2589 "), { id = 2589, how = "id" })
  H.eq(Always.Read(2589), { id = 2589, how = "id" })
end)

H.test("a name: trimmed, without its brackets", function()
  H.eq(Always.Read("  Linen Cloth "), { name = "Linen Cloth" })
  H.eq(Always.Read("[Linen Cloth]"), { name = "Linen Cloth" })
end)

H.test("what is wrong: nothing, a currency, another link, a number that is no item ID", function()
  H.eq({ Always.Read("").error, Always.Read("   ").error, Always.Read(nil).error, Always.Read("[]").error },
    { "empty", "empty", "empty", "empty" })
  H.eq(Always.Read("|cnIQ2:|Hcurrency:3469:0|h[Tarnished Undermine Real]|h|r").error, "currency")
  H.eq(Always.Read("|cff71d5ff|Hspell:133|h[Fireball]|h|r").error, "link")
  H.eq({ Always.Read("0").error, Always.Read("-5").error, Always.Read("1.5").error, Always.Read("99999999999").error,
    Always.Read("item:0").error }, { "number", "number", "number", "number", "number" })
end)

-- Rules: Never Yoink ----------------------------------------------------------------------

local function ctx(fields)
  local c = { bop = "group", inGroup = true, master = false, threshold = 2, bagsFull = false }
  for k, v in pairs(fields or {}) do c[k] = v end
  return c
end
local function item(fields)
  local s = { kind = "item", id = 7000, quality = 2, bind = 2 }
  for k, v in pairs(fields or {}) do s[k] = v end
  return s
end

H.test("Never Yoink leaves an item that would be looted: BoE, solo, BoP 'off'", function()
  H.eq(Rules.LeftBehind(item(), ctx({ never = { [7000] = true }, inGroup = false, bop = "off" })), "never")
  H.eq(Rules.LeftBehind(item(), ctx({ never = { [1] = true } })), nil, "another item is looted")
end)

H.test("Never Yoink wins over Always Yoink and over a quest item", function()
  local both = ctx({ never = { [7000] = true }, always = { [7000] = true } })
  H.eq(Rules.LeftBehind(item({ bind = 1 }), both), "never")
  H.eq(Rules.LeftBehind(item({ quest = true }), ctx({ never = { [7000] = true } })), "never")
  H.eq(Rules.AlwaysYoinked(item({ bind = 1 }), both), false)
end)

H.test("a locked slot still waits; money and an item without an ID are never on it", function()
  local never = ctx({ never = { [7000] = true } })
  H.eq(Rules.LeftBehind(item({ locked = true }), never), "locked")
  H.eq(Rules.LeftBehind({ kind = "money" }, never), nil)
  H.eq(Rules.LeftBehind({ kind = "item", quality = 2, bind = 2 }, never), nil)
end)
