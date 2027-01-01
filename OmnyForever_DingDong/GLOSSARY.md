# DingDong

A **Module** of Omny Forever for things the player wants to be told about: **Reminders** they put together themselves, shown when they are **Due** and the player is in the right place.

## Language

**Reminder**:
One thing to be told about: a name, a text and an icon, its **Rhythm**, its **Conditions**, what makes it **Done**, whom it counts for (the account or each character) and how it shows (its **Announcement** and sound). LootBoss has a Reminder of its own (loot the boss); the two have nothing to do with each other.
_Avoid_: Alarm (that is a sound), task, todo, event

**Copy**:
What Duplicate makes of a **Reminder**: a Reminder of its own right below it, switched off, with the next free number in its name and without the original's Done, **Later** or **Put away**.
_Avoid_: Clone, linked reminder

**Rhythm**:
How often a **Reminder** is **Due**: every day, on chosen weekdays (optionally staying due until **Done**), a cooldown (its **Timer**), on every visit, or once.
_Avoid_: Interval, schedule, frequency

**Timer**:
What a cooldown **Rhythm** counts: a **Profession cooldown**, or the player's **Own timer** (some hours after **Done**). The editor shows both side by side.

**Profession cooldown**:
A cooldown of the game's own on a craft or a crafting item (Transmute, Mooncloth, Salt Shaker). DingDong keeps the time each is ready for every character that has logged in; only using it is **Done**, a click is not. A character that is gone is forgotten by hand (Settings).
_Avoid_: CD, craft lockout

**Day**:
What "every day" and the weekdays count in. It starts at the game's daily reset, or at midnight (setting).

**Condition**:
Where and when a **Due** **Reminder** may show: Place, Instance, Group, Character or Time of day, each set to Ignore, Is or Is not. All of them must hold; of several values one is enough; without a value it never holds.
_Avoid_: Trigger, filter, rule

**Due**:
By its **Rhythm** the **Reminder** is still to be done. Whether it shows also depends on its **Conditions**.
_Avoid_: Active, triggered

**Visit**:
The time from the moment all **Conditions** hold until one of them no longer does. A login starts a new one, a reload does not.

**Done**:
The **Reminder** is ticked off until its **Rhythm** makes it **Due** again: by a click, or by itself when the player scans the auction house (Auctionator), opens it, opens a mailbox, opens the bank, or uses the **Profession cooldown** it goes by. Undo takes it back.
_Avoid_: Completed, dismissed

**Later**:
The answer that keeps a **Reminder** quiet for a while (5, 15 or 60 minutes, setting).
_Avoid_: Snooze

**Put away**:
Closed with the x, or a **Toast** or **Banner** that ran out: still **Due**, on the **List** until the **Visit** ends, announced again on the next one.

**Announcement**:
A **Reminder** showing itself on screen, in the style chosen for each Reminder: **Note**, **Toast**, **Banner** or the **List** only.
_Avoid_: Popup, alert, notification

**Note**:
A small window with Done and Later; stays until answered.

**Toast**:
A strip at the edge of the screen for 10 seconds: a click is **Done** (for a **Profession cooldown** it only puts the Reminder away), a right-click **Later**.

**Banner**:
Big text near the top for 6 seconds, one at a time; clicks go through it.

**List**:
"To do here": the **Reminders** that are **Due** where the player is and were **Put away** (or only ever show here). A Reminder on profession cooldowns has a row for each cooldown that is ready, named "Salt Shaker: Tobin Salt"; when they would push other Reminders off the List, its last row says how many more are ready.
