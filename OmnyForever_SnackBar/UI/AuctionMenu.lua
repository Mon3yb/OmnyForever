-- SnackBar: a button at the game's auction house window. Its menu says whom one
-- can shop for (as the picker of the Shopping page) with how many Snacks are to
-- be bought; a click writes the Auctionator list (App.WriteShoppingList). It
-- never searches or buys. Nothing here hooks or changes the game's window: the
-- button is on a frame of ours that comes and goes with it.
local _, ns = ...

local Style = ns.Style

local AuctionMenu = {}
ns.AuctionMenu = AuctionMenu

local button

-- " (3 to buy)" behind an entry of the menu.
local function toBuy(target)
  local n = ns.Shopping.Total((ns.App.ShoppingRows(target))).buy
  return n > 0 and (" (" .. n .. " to buy)") or " (nothing to buy)"
end

local function create()
  local holder = CreateFrame("Frame", nil, AuctionHouseFrame)
  holder:SetAllPoints(AuctionHouseFrame)
  holder:SetFrameStrata("HIGH")
  button = Style.Button(holder, "SnackBar", 92, 20, function(self)
    ns.Shop.Commit() -- a number still being typed on the Shopping page counts
    ns.Tab.Refresh()
    ns.Shop.OpenMenu(self, function(who, setup, all) ns.App.WriteShoppingList({ who = who, setup = setup, all = all }) end, toBuy)
  end)
  button.auctionButton = true
  button:SetPoint("TOPRIGHT", -44, -2) -- in the title bar, left of the close button
  -- The logo and a coloured border, or it is lost in the game's dark title bar.
  local accent = Style.COLOR.accent
  Style.Border(button, accent, "ARTWORK")
  local icon = button:CreateTexture(nil, "ARTWORK")
  icon:SetTexture(OmnyForever.ICON)
  icon:SetSize(16, 16)
  icon:SetPoint("LEFT", 4, 0)
  button.label:SetTextColor(accent[1], accent[2], accent[3])
  button.label:ClearAllPoints()
  button.label:SetPoint("LEFT", icon, "RIGHT", 5, 0)
  button:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
    GameTooltip:AddLine("Shop for Snacks", 1, 1, 1)
    GameTooltip:AddLine("Pick a Setup or a character: what is missing goes on the Auctionator shopping list '" .. ns.Shopping.LIST
      .. "', in place of the last one. It buys nothing.", 0.7, 0.7, 0.7, true)
    GameTooltip:Show()
  end)
  button:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function refresh()
  if type(AuctionHouseFrame) ~= "table" or not ns.App.store then return end
  local on = ns.Auction.Available()
  if not button and on then create() end
  if button then button:SetShown(on) end
end

function AuctionMenu.Create()
  local watcher = CreateFrame("Frame")
  pcall(watcher.RegisterEvent, watcher, "AUCTION_HOUSE_SHOW")
  -- The game loads its window on this event too, maybe after us.
  watcher:SetScript("OnEvent", function() ns.Game.After(0, refresh) end)
end
