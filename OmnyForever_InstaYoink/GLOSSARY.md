# InstaYoink

A **Module** of Omny Forever that empties a loot window the moment it opens, leaves on purpose what the player should decide on, and shows what was looted and what it is worth.

## Language

**Yoink**:
Emptying one loot window the moment it opens, with the game's loot window hidden: every slot that is not **Left Behind** is looted, last to first, and the window is read again for slots that lag until it closes. Only when the game would auto-loot the window (the auto-loot setting, flipped while its modifier, Shift, is held) and Fast Loot is on.
_Avoid_: Auto-loot (that is the game's setting), fast loot (the switch), sweep, grab

**Own auto-loot**:
Fast Loot without the game's auto-loot: InstaYoink turns the game's auto-loot setting (autoLootDefault) off and Yoinks every loot window itself, unless the modifier is held (then the game loots everything by itself). Needed for the Never yoink list and the BoP rule to hold, because the game's own auto-loot takes every slot. Off again (or Fast Loot off): the game's setting is put back as it was.

**Left Behind**:
A slot a **Yoink** does not loot on purpose: a BoP item by the BoP setting (Off / In a group / Always; an item whose bind type the game has not loaded yet counts as BoP; quest items never), an item master loot hands out (at or above the threshold), an item once the bags are full, an item of the **Boss mail**, or a slot still there after its tries (a leftover). As soon as anything is Left Behind the loot window shows with it, so nothing is swallowed; only when everything left is for the mail, in a **Confirmed** dungeon, it closes instead.
_Avoid_: Skipped, ignored, filtered, kept

**Told to other Modules**:
What the newest loot window **Left Behind**, as slot, item ID and reason (`never`, `mail`, `bop`, `master`, `full`, `stuck`), from `OmnyForever_InstaYoink.LeftBehind()`; also after that window closed, until the next one opens. GoldDigger counts the `mail` ones as looted (its Left in the corpse).
_Avoid_: API, export

**Boss mail**:
In the dungeons the player ticked, the blue items of a known boss are **Left Behind** so that the game mails them when the character leaves the dungeon. Only alone, only with **Own auto-loot**, never a quest item; **Never Yoink** and **Always Yoink** both win over it, it wins over master loot, full bags and the BoP rule. Off for every dungeon at first. In a **Confirmed** dungeon the window closes by itself; a corpse opened again shows it. The modifier (Shift) held while looting takes everything. Each item gets a **Toast** with a bright MAIL field at once: "Will be mailed", its boss and what it is worth; found in the mailbox it gets a green one, "Arrived". `/yoink mail`.
_Avoid_: Mail loot, auto-mail, loot mail

**Receipt**:
One item left for the **Boss mail**, in the sub-tab's table: Expected (left, not seen in the mailbox yet), Arrived (found in a mail no player sent, sent after the item was left) or Missing (not there on two complete looks at the mailbox, each at least 10 minutes after leaving). Belongs to the character that left it. Taking the item out of the corpse by hand removes it.
_Avoid_: Entry, log, order

**Confirmed**:
A dungeon whose **Boss mail** was seen to arrive (Zul'Farrak from the start); there the loot window closes by itself. A dungeon that is New has not been tested: the window stays open until its first mail came. A Missing **Receipt** turns its dungeon off, unless the rest of that run arrived.
_Avoid_: Proven (in code only), verified, safe

**Always Yoink**:
The account-wide list of items (by item ID) that are never **Left Behind** for being BoP, e.g. Forever's BoP crafting mats; empty at first. Only the BoP rule: master loot, full bags and locked slots still leave them, and an item on the list whose bind type is not known yet is looted. Items are added in the **List editor**. `/yoink always`.
_Avoid_: Whitelist, exceptions, allow list, favourites

**Never Yoink**:
The account-wide list of items (by item ID) that a **Yoink** never loots: they are **Left Behind** (the loot window shows) for the player to loot by hand. It wins over everything but a locked slot: over **Always Yoink**, master loot, full bags, quest items and the BoP setting. An item is on one of the two lists at most: putting it on one takes it off the other (and a saved item on both stays on Never Yoink). Empty at first. `/yoink never`.
_Avoid_: Blacklist (in code comments only as a synonym), block list, ignore list

**List editor**:
The tab's Item lists sub-tab: one editor for both lists, a selector on top picks **Always Yoink** or **Never Yoink**, the priorities beside it. The list (the x or a right-click removes an item; beside an item who it was **Dropped by**), a box that takes an item name (only an item the client has seen), an item ID or an item link (Enter or Add; what was wrong or what happened shows below it: nothing typed, a currency or other link, a number that is no item ID, a name not found, already on it, moved from the other list, an ID the client does not know yet), and the **Picker**. It takes the page's size: a wider Hub makes the list and the grid wider, a taller one shows more rows.
_Avoid_: Settings page, manager

**Dropped by**:
The mobs whose corpses held an item, as GoldDigger's Sessions recorded them (its **Source** of the kind mob; see its GLOSSARY). A row of the **List editor** names the one most were found on and how many more there are (`Chief Ukorz Sandscalp +2`); its tooltip lists each with its zone, how many were found and GoldDigger's **Drop Rate**. InstaYoink only shows it (from `OmnyForever_GoldDigger.DroppedBy`), it keeps no record of its own: without GoldDigger, or for an item it never saw drop, the row names nobody.
_Avoid_: Dropper, Source (GoldDigger's word, which also covers chests, fishing and bags), origin

**Feed**:
The stack of **Toasts** at the bottom right (above the bags; the Hub's Move Feed... moves it elsewhere) that shows what the player looted, newest on top, at most 6 (Max Toasts of the **Feed look**). Only the player's own loot from the chat messages "You receive loot" (also roll wins), their money (also their share) and their currency ("You receive currency", the Reals too; Show currency); also what comes out of an opened box ("You receive item"); not items **Handed over** or crafted. Items below the minimum quality get no Toast.
_Avoid_: Loot log, ticker, history (no session totals: those are GoldDigger's)

**Handed over**:
An item the player got by "You receive item" at a merchant, in a trade, from the mail or as a quest reward: while such a window is open and for 2 seconds after it closed. It gets no **Toast**. The game says the same of what comes out of an opened box (Forever's Real boxes); without such a window it counts as that and is shown.
_Avoid_: Pushed (only in code, after the client's text), gifted

**Picker**:
The part of the **List editor** that offers items to add to the list shown as icons, a click adds one: the items in the bags (the BoP items, or Everything with the BoP items first; Always Yoink starts on BoP items, Never Yoink on Everything; each item once, none already on a list) and the items of this session (Always Yoink: the BoP items recently Left Behind; Never Yoink: the items recently looted; newest first, at most 8, those not on a list). An item dragged onto the sub-tab or the box is added too.
_Avoid_: Bag grid, selector, browser

**Feed look**:
How the **Feed** looks, per account (0.5.0): its scale, the Toasts' background opacity, their width, the Toast time (how long a Toast shows before it fades), Max Toasts, the grow direction (Up: the newest at the bottom of the Feed's place, older ones above; Down: the newest at its top, older ones below), the icons, the price line (off: an item **Toast** is one compact line, its name and best value) and the frame strata the Feed stands in (what it covers and what covers it; Dialog at first). Its other defaults are the look before 0.5.0; Reset look goes back to them. Set in the tab's Feed look sub-tab; its Preview button shows sample Toasts (only on that click, never when the sub-tab opens or a value changes).
_Avoid_: Skin, theme, style (the Core's Style is the colours and widgets)

**Toast**:
One entry of the **Feed**: a looted item with its icon, name in its quality colour, count, the vendor and the auction price of the stack (Auctionator's, only for an item that can be sold there; which of them by the price setting) and on the right DustBuster's **Verdict** as a chip (`AH`, `VND`, `DE`; only with DustBuster and when it gives one), or looted money with coin icons, or looted currency (a Real: its icon, name, count and how much the player has now; the game tells one arrival twice, by chat and by the currency's update, and it is one Toast); it shows for the Toast time of the **Feed look** (10 s at first), then fades for 0.5 s, and holds while the mouse is over it (which shows the item's tooltip).
_Avoid_: Popup, notification, alert (LootBoss's Alert is something else)

**BoP hint**:
The **Toast** with a dashed border that names a BoP item **Left Behind** in the open loot window ("BoP still here: [item]"), one per slot, whatever the minimum quality. It never fades and never **Merges**; it goes when the item is taken or the loot window closes.
_Avoid_: Reminder (LootBoss's), warning

**Merge**:
The same item (or money) looted again while its **Toast** is shown counts up on that Toast instead of a new one; its time starts over. The BoP hint never merges.
_Avoid_: Stack (the item stack in the bags), combine, group

**Verdict**:
DustBuster's word (see its GLOSSARY): which of the auction house, the vendor and disenchanting earns the most for an item. InstaYoink only shows it (the chip on a **Toast**, from `OmnyForever_DustBuster.VerdictFor`), it never works one out itself.
_Avoid_: Recommendation, rating
