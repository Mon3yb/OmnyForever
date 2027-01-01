-- PennyPincher's news for the What's New window, newest first (the format is
-- in the Core's Logic/News.lua). Every new version gets an entry: tests/news.lua.
local _, ns = ...
if not OmnyForever.RegisterNews then return end -- a Core from before What's New

-- Switched off, nothing changes there: the tab and a line in chat tell it later.
local function auctionator() return ns.Selling.Available() and ns.App.db ~= nil and ns.App.db.enabled == true end

OmnyForever.RegisterNews("PennyPincher", "INV_Misc_Coin_06", {
  { "0.2.0",
    { "Margins in Auctionator", "Every price on Auctionator's Selling tab now shows what it leaves you over the vendor.", when = auctionator },
    { "Your Selling tab will change", "From your next visit, a Margin column replaces Bid Price there. Right-click any column header to "
      .. "choose your columns. For a side panel see [Settings](auctionator).",
      when = auctionator,
      notice = {
        label = "Show it on Auctionator's Selling tab",
        get = function() return ns.App.OnSelling() end,
        set = function(on) ns.App.SetOnSelling(on) end,
        shown = function() ns.App.Told() end,
      } },
  },
  { "0.1.0",
    { "Is it worth posting?", "New Module: the auction house's Sell tab shows your margin over the vendor, after the 5% cut." },
    { "Bad prices are marked", "Red: the vendor pays more. Yellow: the margin is smaller than the deposit you risk." },
    { "Set it up", "Choose what shows in its [settings](settings)." },
  },
}, {
  settings = function() return ns.Tab.settings end,
  auctionator = function() return ns.Tab.auctionator end,
})
