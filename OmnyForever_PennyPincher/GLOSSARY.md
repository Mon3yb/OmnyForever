# PennyPincher

A **Module** of Omny Forever that shows in the auction house's own Sell tab, and on Auctionator's Selling tab, what selling an item there leaves over selling it to a vendor, and warns when it is not worth it. It only shows; it never stops the player from posting.

## Language

**Cut**:
The 5 % of a sale the auction house keeps.
_Avoid_: Fee, tax

**Deposit**:
What putting an item up costs, as the game says for the item, the amount and the duration. It comes back when the item sells and is lost when it does not. Never worked out by a rate of our own: goods that stack cost five times what gear does (25, 100 or 300 % of the vendor price for 2, 8 or 24 hours, against 5, 20 or 60 %).
_Avoid_: Fee, listing cost, cut

**Margin**:
What is left of the price after the **Cut**, minus what a vendor pays for the same items. Can be negative. Unlike DustBuster's **Verdict** it knows nothing of disenchanting.
_Avoid_: Profit, gain (DustBuster's and GoldDigger's words)

**Margin Column**:
The **Margin** of one at every price listed on Auctionator's Selling tab, in the place of its Bid Price column. Auctionator's own menu (a right click on a column header) hides and shows it, which is the same as its switch in the settings (on by default).
_Avoid_: Profit column

**Side Panel**:
The rows of the Sell tab (after the **Cut**, vendor, **Margin**) in a small window right of the auction house, for what is up for sale on Auctionator's Selling tab. A switch of its own, off by default; it can show together with the **Margin Column**.
_Avoid_: Popup

**Told**:
Whether the player has seen, in What's New or in the Module Tab, that PennyPincher changes Auctionator's tab. Before that it does not.

**Rating**:
What the **Margin** says about a price: **loss** (the vendor pays as much or more), **thin** (less than the **Deposit** at stake, by the **Caution**) or **good**.
_Avoid_: Verdict, warning level

**Caution**:
How many **Deposits** the **Margin** must reach to be good: none (Off), one (Normal) or two (High). A setting.

**Mark**:
The stripe and icon on a price in a price list whose **Rating** is loss or thin.
_Avoid_: Badge (DustBuster's word), highlight

**Usual Price**:
The median of an item's lowest prices on up to seven days before today, from Auctionator's scans. Shown only when a price is far from it.
_Avoid_: Market value, average
