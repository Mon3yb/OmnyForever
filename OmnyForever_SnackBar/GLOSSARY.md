# SnackBar

A **Module** of Omny Forever that shows the consumables the player picked on one bar on screen: how many are left in the bags and how long their buffs still run.

## Language

**Snack**:
A consumable (potion, elixir, flask, food, scroll …) the player picked to be shown on the **Bar**. Picked per character, at most 12, in the order the player sets.
A Snack need not be in the bags: one the player does not own shows with 0.
_Avoid_: Consumable (for a picked one), tracked item, reagent

**Common Snacks**:
Well-known consumables of the original game (flasks, elixirs, potions, food, oils, juju, scrolls), listed in the tab with the Snacks of the account's other characters, so a Snack can be picked without owning one.

**Buff**:
The effect a **Snack** gives the player, as the client lists it among the player's Auras, with its time left. Found by the item's own spell (its ID or name) or by a **Learned Buff**.
_Avoid_: Aura (that is any of the player's buffs), effect, timer

**Learned Buff**:
A **Buff** that comes from another spell than the item casts (food casts "Food", the Buff is "Well Fed"): the first new Aura of the player within 45 seconds of using the Snack, while the Snack has no Buff longer than a minute. Kept per item for the account; "Forget" in the tab drops it, the next use learns it again.

**Eating countdown**:
While the player eats a food whose **Learned Buff** is known, the seconds still to eat until the Buff comes (10 s after starting), shown as "eat 7" instead of its time. It ends when the 10 s are up or the player stops eating.

**Estimate**:
A **Buff**'s time while the client hides the player's Auras (in combat): the full time of that Buff seen before, counted from the moment the Snack's count dropped. Shown with "~". Replaced by the real time as soon as the Auras can be read.
_Avoid_: Guess, prediction

**Bar**:
The frame on screen that shows the **Snacks**. Movable while unlocked; a click on a Snack uses it when "Click to use" is on.
_Avoid_: Window, frame, tracker

**Layout**:
How the **Bar** shows its **Snacks**, across or down:
- **One Bar**: one icon per Snack with its count and its Buff's time on the icon.
- **Stacked**: two bars, the **Count Bar** (icons and counts) with the **Timer Bar** on top of it (one timer per Snack, lined up with its icon; down: the Timer Bar sits left of the icons).
_Avoid_: Mode, style, split bar
