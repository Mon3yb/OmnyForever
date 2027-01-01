# SnackBar: class Reagents, shown before they run out

Status: needs-triage (spec written 2026-12-27; nothing built)

Terms: SnackBar GLOSSARY (Snack, Bar, Setup, Want, Shopping List, Bag Mode). New here, to be added to the GLOSSARY when built: **Reagent**, **Reagent Strip**, **Show at**, **Dismissed**, **Auto-buy**, **Fill ammo bag**. The GLOSSARY tells to avoid "reagent" for a Snack; that stays right, a Reagent is not a Snack.

Asked for 2026-12-27. Lines marked *(proposed)* are the agent's choice and not yet confirmed by the user.

## Problem Statement

My class spells eat items (Ankh, Symbol of Kings, Arcane Powder, candles, ammunition, Soul Shards). I notice that I am out when the spell fails, in the middle of a raid. I want to see it before that, without one more thing on screen while I have plenty.

## Solution

SnackBar gets a second kind of item beside Snacks: **Reagents**. Each has a number, **Show at**. While I carry more than that, nothing shows. At or below it, its icon with the count appears on the **Reagent Strip**, a small strip at the end of the Bar (or placed on its own). A right-click makes it **Dismissed** until the next loading screen. With **Auto-buy** on, a vendor that sells a Reagent fills it up to its **Want**; for ammunition the Want can be **Fill ammo bag**.

Not a new Module: counting bags, the Want, the tab and the frame on screen are all in SnackBar already (discussed 2026-12-27).

## User Stories

1. As a player, I want the reagents of my class listed in SnackBar's tab, so that I only switch on the ones I use.
2. As a player, I want a Reagent to show only once I carry Show at or fewer, with its own number per Reagent (two Ankhs are not twenty Symbols of Kings).
3. As a player, I want a Reagent I have none of to show too (the opposite of Hide empty for Snacks).
4. As a player, I want the Reagents to show whichever Setup is on the Bar, and not to count against a Setup's 12 Snacks.
5. As a hunter (or anyone who shoots), I want my ammunition treated as a Reagent (asked 2026-12-27).
6. As a warlock, I want my Soul Shards treated as a Reagent, count and Show at only (asked 2026-12-27).
7. As a player, I want to dismiss a Reagent that shows, until the next loading screen (asked 2026-12-27: "dismiss until a loading screen").
8. As a player, I want a switch that buys my Reagents at a vendor by itself, up to their Want (asked 2026-12-27: "a toggle to activate auto-buy").
9. As a player who shoots, I want an option to fill my ammo bag (asked 2026-12-27).
10. As a player, I want to place the Reagent Strip on its own or leave it at the end of the Bar *(proposed)*.

## Implementation Decisions

### What a Reagent is

- **Reagent**: an item a class spell uses up, picked from a list shipped with SnackBar for the character's class (`Core/Reagents.lua`, generated from Forever's client data: `SpellReagents` joined with the class spells; ticket 01). Ammunition and Soul Shards are Reagents of a special kind (below).
- Kept per character, apart from the Setups: `reagents[itemID] = { on, showAt, want }`. Settings for the account: `autoBuy`, `reagentsDocked`.
- **On by default** for a Reagent of a spell the character knows, off for the rest; a switch per Reagent in the tab *(proposed)*.
- **Show at** has a shipped default per Reagent (about a fifth of a full stack, at least 1) *(proposed)*; the player changes it per Reagent. A Reagent shows while `count <= showAt`.
- **Count**: bags only (`C_Item.GetItemCount(id)`). The bank does not help in a raid. This differs from a Snack's Want, which counts the bank.
- No Buff, no timer, no cooldown swipe, no click to use, no Covered, no Missing Buff.
- **Bag Mode** and Setups do not touch Reagents.

### Reagent Strip

- A frame of its own with plain (not secure) icons, as nothing on it is clicked to use. Icon, count (red at 0, orange else, in the Bar's sizes and scale), tooltip with the item, Show at and "Right-click: dismiss until the next loading screen".
- **Docked** (default): at the growing end of the Bar, following its direction. **Free**: its own place in the Core's layout editor (as the Bar, `UI/Bar.lua`). Setting `reagentsDocked` *(proposed)*.
- Hidden while no Reagent shows.
- As its icons are not secure it may appear and go in combat; to be confirmed in game (ticket 02). If a docked Strip cannot be placed against the Bar in combat, the change waits for the end of combat like the Bar's.
- With several Bars (see Out of Scope) a docked Strip docks to the first Bar *(proposed)*.

### Dismissed

- Right-click on a Reagent's icon hides it. Kept in memory only (not saved), per item.
- Cleared on `PLAYER_ENTERING_WORLD`, so also at login and `/reload`, and when walking into an instance. Then the Reagent shows again if it is still at or below Show at.
- Turning a Reagent off for good is the switch in the tab.

### Ammunition

- The Reagent is the item in the ammo slot; its count is `GetInventoryItemCount("player", ammoSlot)` or the bag count of that item (which one is right on Forever: ticket 02). No ammunition in the slot and a ranged weapon that needs some: shows with 0 *(proposed)*.
- Offered to every class that can shoot, shown in the tab only while a bow, gun or crossbow is equipped *(proposed)*. Thrown weapons are left out.
- **Fill ammo bag**: a second choice for the Want beside a number. The amount missing = free slots of the quiver or ammo pouch × a full stack + what tops up the started stacks of that ammunition in it. Slots holding another ammunition count as taken. Without an ammo bag the choice is not offered. The ammo bag is found by the bag family of `C_Container.GetContainerNumFreeSlots` (ticket 02).

### Soul Shards

- Item 6265, warlocks only. Count and Show at; no Want and no Auto-buy (they cannot be bought).

### Want and Auto-buy

- A Reagent's **Want** is typed in its row in the tab (not on the Shopping page). Empty: nothing is bought.
- **Auto-buy** (setting `autoBuy`, off by default): on `MERCHANT_SHOW`, for each item the vendor sells (`GetMerchantNumItems`, `GetMerchantItemID`) that is a Reagent switched on with a Want above the bag count, buy the missing amount with `BuyMerchantItem(index, quantity)`.
  - Vendors sell some items in fixed stacks (`C_MerchantFrame.GetItemInfo(index).stackCount`): round down to whole stacks, never above the Want *(proposed)*. Fill ammo bag fits whole stacks by itself.
  - Not more than fits: free bag slots (ammo bag slots for ammunition), `GetMerchantItemMaxStack`, the vendor's stock if limited, and `GetMoney()`. What could not be bought is said in the chat line.
  - Items with a price other than money are skipped.
  - Only Reagents, never Snacks.
  - One chat line per visit: what was bought and what it cost. Nothing bought: no line.
  - Once per opening of the vendor window, so buying back or selling does not trigger it again.
- Whether `BuyMerchantItem` may be called from the event without a click is not confirmed on Forever (ticket 02). If it is not: a "Restock" button at the vendor window does the same on a click, and the switch decides whether the button shows.
- Reagents are not written to the Auctionator list and not offered for Send / Fill mail in this version.

### Code

- Pure core, tested with LuaJIT: `Core/Reagents.lua` (the shipped list, store with ranges, which Reagents show, the buy plan from vendor rows, the Fill ammo bag amount). `Adapter/Game.lua` guards every client call. `UI/Strip.lua` for the Reagent Strip, a Reagents sub-tab in `UI/Tab.lua`.
- New files, so the TOC changes; a `/reload` is enough on the user's install.
- Version: the next free SnackBar number when built (master had 0.3.10 and a 0.3.11 branch on 2026-12-27).
- Fork feature: branch `feature/snackbar-reagents` on the fork's master. The worktree branch `claude/snackbar-class-reagents-be1a33` was cut from an older master (4b10425, before the rebase) and must be moved onto `origin/master` before code is written.

## Testing Decisions

- Specs for `Core/Reagents.lua`: show / hide around Show at, 0 shows, Dismissed and its clearing, defaults per class, buy plan (stack rounding, money, bag space, limited stock, non-money price), Fill ammo bag (free slots, started stacks, foreign ammunition).
- `tests/smoke.lua`: the Strip appears and goes with a fake bag count, docked and free, a merchant visit with Auto-buy on and off.
- In game (ticket 02 first, by the rule "log the events first"): one build after the facts are in.

## Out of Scope

- **Several Bars** (asked 2026-12-27): its own feature in its own session, spec in `.scratch/snackbar-bars/`. Decided there: one Setup split over the bars, further bars added by the player by hand. Both features touch `UI/Bar.lua` and `Core/Snacks.lua`.
- Reagents on the Shopping page, in the Auctionator list, Send and Fill mail.
- Buying Snacks at a vendor.
- Thrown weapons, profession materials, reagents of other characters.
- A DingDong Reminder "fewer than N of an item" (the lighter alternative that was set aside).

## Open questions

For the user:
- On by default for known spells, the default Show at, round down at the vendor, Docked as the default: all four are proposals.
- Should a Dismissed Reagent come back sooner when it reaches 0?

For the in-game test: see ticket 02.
