# LootSnitch

A **Module** of Omny Forever that shows the group's **Loot Rules** when the player joins a group and snitches when they change. Fork only, not part of upstream; called LootWatch up to 0.2.3 (before that, Mon3yb's stand-alone LootWatch AddOn 0.1.1).

## Language

**Loot Rules**:
How the group loots: the loot method (Group Loot, Need Before Greed, Master Looter, Free for All, Round Robin, Personal Loot), the master looter (only with master loot) and the threshold (the lowest quality that is rolled for or goes to the master looter).
_Avoid_: Loot settings, loot method (for all three together), loot options

**Join Popup**:
The **Popup** shown when the player is in a group LootSnitch has not seen yet (joining, logging in or reloading in a group, switching LootSnitch on): the whole Loot Rules, 8 seconds, with a soft click. Can be switched off in the tab (then only the chat line, if Chat lines is on).

**Change Popup**:
The **Popup** shown when the Loot Rules change: only what changed, as "old -> new". Its **Reaction** says whether it comes with the **Alarm**, quiet, or not at all.
_Avoid_: Warning (for the Popup itself)

**Reaction**:
What a change of the Loot Rules sets off, chosen in the tab: **Alarm**, Popup (a quiet **Change Popup**) or Off (nothing, no chat line). Set per new loot method, for a new master looter, and for the threshold rising or falling. When several parts change at once, the loudest wins. Defaults: Alarm, except a change to Group Loot or Personal Loot (WoW: Forever has none), a new master looter and a falling threshold (Popup).
_Avoid_: Warning level, alert

**Alarm**:
What makes a **Change Popup** stand out: a red frame and the raid warning sound, 20 seconds.

**Popup**:
LootSnitch's one small window near the top of the screen; dragged by its title (or moved with the Hub's Move… and Edit layout), its place is kept per account.
