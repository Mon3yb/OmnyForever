-- DustBuster's news for the What's New window, newest first (the format is in
-- the Core's Logic/News.lua). Every new version gets an entry: tests/news.lua.
local _, ns = ...

if not OmnyForever.RegisterNews then return end -- a Core from before What's New

OmnyForever.RegisterNews("DustBuster", "INV_Enchant_Disenchant", {
  { "0.9.1", quiet = true }, -- VendorIsBest, for YardSale
  { "0.9.0",
    { "A new tab", "The [Gain](gain) with the last 14 days as a chart, your Materials and what they are worth now." },
    { "Click to look closer", "A day in the chart shows only that day. A Disenchant shows what else it could have given." },
    { "Own Rates as a table", "[Own Rates](rates) name every Material, with its share and how many came each time." },
  },
  { "0.8.1",
    { "Every Disenchant counts", "Most Disenchants were missing from the Gain and the list. Now they are counted, each with the right item." },
  },
}, {
  gain = function() ns.Tab.Show("gain") end,
  rates = function() ns.Tab.Show("rates") end,
})
