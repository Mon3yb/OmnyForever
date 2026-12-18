# LootWatch

A **Module** of Omny Forever that shows the group's **Loot Rules** when the player joins a group and warns when they change. Ported from Mon3yb's stand-alone LootWatch AddOn (0.1.1) in the fork; not part of upstream.

## Language

**Loot Rules**:
How the group loots: the loot method (Group Loot, Need Before Greed, Master Looter, Free for All, Round Robin, Personal Loot), the master looter (only with master loot) and the threshold (the lowest quality that is rolled for or goes to the master looter).
_Avoid_: Loot settings, loot method (for all three together), loot options

**Join Popup**:
The **Popup** shown when the player is in a group LootWatch has not seen yet (joining, logging in or reloading in a group, switching LootWatch on): the whole Loot Rules, 8 seconds, with a soft click.

**Change Popup**:
The **Popup** shown when the Loot Rules change: only what changed, as "old -> new". With the **Alarm** unless the new loot method is Group Loot (the default of a new group).
_Avoid_: Warning (for the Popup itself)

**Alarm**:
What makes a **Change Popup** stand out: a red frame and the raid warning sound, 20 seconds.

**Popup**:
LootWatch's one small window near the top of the screen; dragged anywhere, its place is kept per account.
