# 08: Reagents no vendor sells

Status: ready-for-human
Blocked by: 06

Marco, 2027-01-01: some Reagents, like Shiny Fish Scales, are not sold by a vendor. Until now their row offered Auto-buy, which never bought anything and said nothing, and a Want did not reach the Shopping List.

## What was built

- `Reagents.UNSOLD`: Light Feather, Shiny Fish Scales, Fish Oil, Blinding Powder, Fadeleaf (in none of the goods of 163 vendors Marco's characters saw; no Horde vendor among them; wow-data `forever/FACTS.md`). Treated like Feathered Arrows: no Auto-buy box (a tick saved before counts as off), "From the auction house" in the row, what is missing to the Want goes on the Shopping page and the Auctionator list.
- Soul Shards stay without a Want: they bind.

## Still to see in game

- On the shaman, Shopping page, part Reagents: Shiny Fish Scales and Fish Oil have no Auto-buy box, the Ankh has one.
- A Want above what you carry puts them on the Shopping page's Snacks part and, with Send to Auctionator, on the list.
