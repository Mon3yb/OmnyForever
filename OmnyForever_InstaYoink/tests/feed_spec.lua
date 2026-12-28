-- Core/Feed.lua: the Toasts of the Feed (pure), newest on top.
local H = require("harness")
local ns = H.loadCore()
local Feed = ns.Feed

print("Feed")

local LINEN = "|cffffffff|Hitem:2589::::::::60:::::|h[Linen Cloth]|h|r"
local SILK = "|cffffffff|Hitem:4306::::::::60:::::|h[Silk Cloth]|h|r"
local function linen(count) return { link = LINEN, id = 2589, quality = 1, count = count or 1, vendor = 13 } end
local function names(feed)
  local out = {}
  for _, t in ipairs(feed:Toasts()) do
    out[#out + 1] = (t.kind == "money" and ("money " .. t.copper)) or (t.kind == "hint" and ("hint " .. t.id))
      or (t.id .. "x" .. t.count)
  end
  return table.concat(out, ", ")
end

H.test("a looted item is a Toast; the next one goes on top", function()
  local feed = Feed.New()
  feed:Item(linen(2))
  feed:Item({ link = SILK, id = 4306, quality = 1, count = 1 })
  H.eq(names(feed), "4306x1, 2589x2")
end)

H.test("the same item while its Toast is shown Merges: count up, time starts over, a flash", function()
  local feed = Feed.New()
  local first = feed:Item(linen(2))
  feed:Item({ link = SILK, id = 4306, quality = 1, count = 1 })
  feed:Tick(6)
  local merged = feed:Item(linen(3))
  H.eq(merged == first, true, "the same Toast")
  H.eq(names(feed), "4306x1, 2589x5", "it keeps its place")
  H.eq({ merged.age, merged.flash > 0 }, { 0, true })
  feed:Tick(6)
  H.eq(names(feed), "2589x5", "Silk Cloth is gone after 10.5 s, the merged Linen Cloth still shows")
end)

H.test("a Toast shows 10 s at full strength, then fades for 0.5 s", function()
  local feed = Feed.New()
  local t = feed:Item(linen())
  feed:Tick(9.9)
  H.eq(feed:Alpha(t), 1)
  feed:Tick(0.35)
  H.eq(math.floor(feed:Alpha(t) * 100 + 0.5), 50)
  feed:Tick(0.25)
  H.eq(names(feed), "")
end)

H.test("hovering a Toast holds it (a fading one comes back); leaving lets it go on", function()
  local feed = Feed.New()
  local t = feed:Item(linen())
  feed:Item({ link = SILK, id = 4306, quality = 1, count = 1 })
  feed:Tick(10.2)
  feed:Hover(t)
  H.eq(feed:Alpha(t), 1, "back at full strength")
  feed:Tick(30)
  H.eq(names(feed), "2589x1", "held while hovered, the other one gone")
  feed:Hover(nil)
  feed:Tick(0.6)
  H.eq(names(feed), "")
end)

H.test("at most 6 Toasts: a new one pushes out the one closest to its end", function()
  local feed = Feed.New()
  for id = 1, 6 do
    feed:Item({ link = "item:" .. id, id = id, quality = 1, count = 1 })
    feed:Tick(1)
  end
  feed:Item({ link = "item:1", id = 1, quality = 1, count = 1 }) -- the oldest Merges and starts over
  feed:Item({ link = "item:7", id = 7, quality = 1, count = 1 })
  H.eq(names(feed), "7x1, 6x1, 5x1, 4x1, 3x1, 1x2")
end)

H.test("looted money is one Toast; more money while it shows Merges into it", function()
  local feed = Feed.New()
  feed:Money(523)
  feed:Item(linen())
  feed:Tick(3)
  local t = feed:Money(1200)
  H.eq(names(feed), "2589x1, money 1723")
  H.eq({ t.age, t.flash > 0 }, { 0, true })
end)

local HOJ = "|cff0070dd|Hitem:11815::::::::60:::::|h[Hand of Justice]|h|r"
local function hoj(slot) return { slot = slot, link = HOJ, id = 11815, quality = 3 } end

H.test("a BoP hint stays without fading and never Merges", function()
  local feed = Feed.New()
  feed:Hint(hoj(1))
  feed:Hint(hoj(2))
  feed:Hint(hoj(2)) -- the same slot again (the next read of the window): no second hint
  feed:Tick(60)
  H.eq(names(feed), "hint 11815, hint 11815")
  feed:Item({ link = HOJ, id = 11815, quality = 3, count = 1, vendor = 100 })
  feed:Tick(Feed.FADE)
  H.eq(names(feed), "11815x1, hint 11815", "looting one: a Toast of its own, and one hint fades")
end)

H.test("a hint fades when its slot is taken, all hints when the loot window closes", function()
  local feed = Feed.New()
  feed:Hint(hoj(1))
  feed:Hint({ slot = 3, link = LINEN, id = 2589, quality = 1 })
  feed:Hint(hoj(4))
  feed:Taken(3)
  feed:Tick(Feed.FADE)
  H.eq(names(feed), "hint 11815, hint 11815", "slot 3 taken")
  feed:Closed()
  feed:Tick(0.25)
  H.eq(#feed:Toasts(), 2, "still fading")
  feed:Tick(0.25)
  H.eq(names(feed), "")
end)

H.test("a full Feed pushes out item Toasts before a BoP hint", function()
  local feed = Feed.New()
  feed:Hint(hoj(1))
  for id = 1, 6 do feed:Item({ link = "item:" .. id, id = id, quality = 1, count = 1 }) end
  H.eq(names(feed), "6x1, 5x1, 4x1, 3x1, 2x1, hint 11815")
end)

H.test("a vendor price the client did not know yet is filled in when it arrives", function()
  local feed = Feed.New()
  local t = feed:Item({ link = SILK, id = 4306, quality = 1, count = 2 })
  feed:Item(linen())
  H.eq(feed:Price(2589, 99), false, "a known price stays, nothing changed")
  H.eq(feed:Price(4306, 150), true)
  H.eq({ t.vendor, feed:Toasts()[1].vendor }, { 150, 13 })
  H.eq(feed:Price(4306, nil), false, "still not known: nothing changes")
end)

H.test("an item Toast carries its auction price and DustBuster's Verdict", function()
  local feed = Feed.New()
  local t = feed:Item({ link = SILK, id = 4306, quality = 1, count = 2, vendor = 150, ah = 900, verdict = "AH" })
  H.eq({ t.ah, t.verdict }, { 900, "AH" })
end)

H.test("an auction price or a Verdict that arrives later (or changes) is set on the item's Toasts", function()
  local feed = Feed.New()
  local silk = feed:Item({ link = SILK, id = 4306, quality = 1, count = 2 })
  local lin = feed:Item(linen())
  H.eq(feed:Appraised(4306, { ah = 900, verdict = "vendor" }), true)
  H.eq({ silk.ah, silk.verdict, lin.ah, lin.verdict }, { 900, "vendor" })
  H.eq(feed:Appraised(4306, { ah = 900, verdict = "vendor" }), false, "the same again: nothing changed")
  H.eq(feed:Appraised(4306, { ah = 1200 }), true, "a new scan; DustBuster gone: no Verdict")
  H.eq({ silk.ah, silk.verdict }, { 1200 })
  feed:Hint({ slot = 1, link = SILK, id = 4306, quality = 1 })
  feed:Appraised(4306, { ah = 5 })
  H.eq(feed:Toasts()[1].ah, nil, "a BoP hint gets no prices")
end)

H.test("the minimum quality: an item below it is not shown; one of unknown quality is", function()
  H.eq({ Feed.Shows(0, 0), Feed.Shows(1, 2), Feed.Shows(2, 2), Feed.Shows(4, 2), Feed.Shows(nil, 3) },
    { true, false, true, true, true })
end)

H.test("an item's quality from its link's colour when the client does not say", function()
  H.eq({ Feed.LinkQuality("|cff9d9d9d|Hitem:3300|h[Rabbit's Foot]|h|r"), Feed.LinkQuality(LINEN),
    Feed.LinkQuality("|cff1eff00|Hitem:1|h[x]|h|r"), Feed.LinkQuality(HOJ),
    Feed.LinkQuality("|cffa335ee|Hitem:1|h[x]|h|r"), Feed.LinkQuality("|cffff8000|Hitem:1|h[x]|h|r"),
    Feed.LinkQuality("[Plain]"), Feed.LinkQuality(nil) }, { 0, 1, 2, 3, 4, 5 })
end)

H.test("a sample hint (/yoink test) may be given a life: it then fades by itself", function()
  local feed = Feed.New()
  feed:Hint({ link = HOJ, id = 11815, quality = 3, life = 10 })
  feed:Hint({ link = HOJ, id = 11815, quality = 3, life = 10 })
  H.eq(#feed:Toasts(), 2, "without a slot every hint is its own")
  feed:Tick(10.5)
  H.eq(names(feed), "")
end)

H.test("Clear empties the Feed", function()
  local feed = Feed.New()
  feed:Item(linen())
  feed:Hint(hoj(1))
  feed:Clear()
  H.eq(names(feed), "")
end)

-- The Toast time and Max Toasts of the Feed look --------------------------------------

H.test("the Toast time is given: a Toast shows that long, then fades", function()
  local feed = Feed.New({ life = 4 })
  local t = feed:Item(linen())
  feed:Tick(3.9)
  H.eq(feed:Alpha(t), 1)
  feed:Tick(0.65)
  H.eq(names(feed), "")
  H.eq({ Feed.New():Life(), Feed.New():Max() }, { 10, 6 }, "without one: 10 s and 6 Toasts")
end)

H.test("a new Toast time counts for new Toasts and a Merge; one already shown keeps its time", function()
  local feed = Feed.New()
  local old = feed:Item(linen())
  feed:SetLife(20)
  feed:Money(100)
  feed:Tick(12)
  H.eq(names(feed), "money 100", "Linen Cloth went after its 10 s, the money stays for 20")
  feed:Item(linen())
  feed:Tick(15)
  H.eq(names(feed), "2589x1", "a new Toast: 20 s")
  feed:Item(linen())
  feed:Tick(19)
  H.eq(names(feed), "2589x2", "a Merge starts the new time over")
  H.eq(old ~= feed:Toasts()[1], true)
end)

H.test("Max Toasts is given; a lower one pushes out the Toasts closest to their end at once", function()
  local feed = Feed.New({ max = 3 })
  for id = 1, 5 do
    feed:Item({ link = "item:" .. id, id = id, quality = 1, count = 1 })
    feed:Tick(1)
  end
  H.eq(names(feed), "5x1, 4x1, 3x1")
  feed:SetMax(10)
  for id = 6, 12 do feed:Item({ link = "item:" .. id, id = id, quality = 1, count = 1 }) end
  H.eq(#feed:Toasts(), 10)
  feed:Hint(hoj(1))
  feed:SetMax(3)
  H.eq(names(feed), "hint 11815, 12x1, 11x1", "a BoP hint stays, then the newest")
end)

H.test("a pushed item is handed over while a merchant, trade, mail or reward window is open and just after", function()
  local h = Feed.Handover.New()
  H.eq(h:Source(100), nil, "no window: out of a box")
  for _, w in ipairs({ { "MERCHANT_SHOW", "MERCHANT_CLOSED", "merchant" }, { "TRADE_SHOW", "TRADE_CLOSED", "trade" },
    { "MAIL_SHOW", "MAIL_CLOSED", "mail" }, { "QUEST_COMPLETE", "QUEST_FINISHED", "quest" } }) do
    h = Feed.Handover.New()
    h:Event(w[1], 100)
    H.eq(h:Source(500), w[3])
    h:Event(w[2], 500)
    H.eq(h:Source(501.9), "closed")
    H.eq(h:Source(502), nil)
  end
end)

H.test("a close without its open hands nothing over, a turned-in quest does", function()
  local h = Feed.Handover.New()
  h:Event("QUEST_FINISHED", 100)
  h:Event("MAIL_CLOSED", 100)
  H.eq(h:Source(100), nil)
  h:Event("QUEST_TURNED_IN", 100)
  H.eq(h:Source(101), "closed")
  H.eq(h:Source(103), nil)
end)

H.test("a Handover without a clock: only an open window counts", function()
  local h = Feed.Handover.New()
  h:Event("MERCHANT_SHOW")
  H.eq(h:Source(), "merchant")
  h:Event("MERCHANT_CLOSED")
  H.eq(h:Source(), nil)
end)

H.test("an item left for the mail: a Toast each, priced like an item, gone when taken by hand", function()
  local feed = Feed.New({ life = 10 })
  feed:Mail({ guid = "C1", id = 7, link = "a", boss = "X" })
  feed:Mail({ guid = "C2", id = 7, link = "a", boss = "Y" })
  feed:Item({ id = 7, link = "a" })
  H.eq(#feed:Toasts(), 3)
  feed:Price(7, 50)
  feed:Appraised(7, { ah = 90, verdict = "AH" })
  H.eq(feed:Toasts()[3].vendor, 50)
  H.eq(feed:Toasts()[3].ah, 90)
  feed:Closed()
  feed:Tick(1)
  H.eq(#feed:Toasts(), 3)
  feed:MailTaken("C1", 7)
  feed:Tick(1)
  H.eq(#feed:Toasts(), 2)
  H.eq(feed:Toasts()[2].key, "C2")
end)
