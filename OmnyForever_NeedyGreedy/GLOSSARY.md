# NeedyGreedy

A **Module** of Omny Forever that shows, without being asked, who picked what for each item the group rolls on. It only shows; the player still picks in the game's own roll popups. For loot rolled for with `/roll` in chat it keeps a **Roll Session**, opened by hand.

## Language

**Drop**:
One item the group rolls on. Two copies of the same item are two Drops.
_Avoid_: Loot, roll, item (for the thing being rolled on)

**Pick**:
A player's choice for one **Drop**: **Need**, **Greed** or **Pass**, or **Waiting** while the player has not chosen yet, or **No Roll** when the **Drop** finished while the player was still **Waiting**: they could not roll (the game does not say why, e.g. out of range or not eligible).
_Avoid_: Roll, click, vote, roll type

**Roll**:
The number from 1 to 100 a player gets for a **Drop** after a **Need** or **Greed** **Pick**.
_Avoid_: Pick, choice (a Roll is only ever the number)

**Winner**:
The player who gets a **Drop** once every **Pick** is in.
_Avoid_: Looter, owner

**All Passed**:
The end of a **Drop** that every player passed on: it has no **Winner**.
_Avoid_: No winner, unclaimed

**Boss Kill**:
All **Drops** of one kill of one boss, seen by one character.
_Avoid_: Encounter, run, fight

## Rolls in chat

**Chat Roll**:
One result of `/roll` as the game writes it into chat: who, the number and its range. Not a **Roll**, which belongs to a **Drop**.
_Avoid_: Manual roll, random roll

**Roll Session**:
The **Chat Rolls** for one item (or for none named) from its start until it is stopped or its time is up. One at a time; opened by hand (`/ng roll`), each player sees their own.
_Avoid_: Auction, round, poll

**Loot list**:
The items to start a **Roll Session** for, one entry per copy: from opened corpses, linked in the group's chat or added by hand, with the winner once there is one. Kept for an hour.
_Avoid_: History (that is finished **Drops**), queue

**Main**, **Off**:
The two ranges of a **Roll Session**: 1-100 is Main spec, 1-99 (or 1-50, or none) Off spec. Any Main beats any Off.
_Avoid_: MS/OS, Need/Greed (those are **Picks**)

**Issue**:
Why a **Chat Roll** does not count: rolled again, rolled main and off, wrong range, before the start, too late, not in your group, a first name that fits several, not in the **Tie-break**, or decided by hand. A player's first valid Chat Roll counts.
_Avoid_: Error, invalid roll

**Tie-break**:
The next round of a **Roll Session** whose best number several players share: only they may roll, 1-100.
_Avoid_: Reroll, roll-off

## Stats

**Stats**:
Numbers about players' **Picks**, **Rolls** and **Wins**, always worked out from the **History**; clearing the History clears them.
_Avoid_: Statistics page, report, leaderboard

**Win**:
A **Drop** a player became the **Winner** of, whatever their **Pick**.
_Avoid_: Loot, won item

**Need Rate**:
The share of a player's **Picks** that were **Need** (likewise **Greed Rate**, **Pass Rate**), counting only **Drops** they picked on; **Waiting**, **No Roll** and hidden Picks do not count.
_Avoid_: Need percentage, greed factor

**Need Win Rate**:
A player's **Wins** after a **Need** **Pick** out of all their **Need** **Picks**.
_Avoid_: Win rate, success rate

**Average Roll**:
The mean of all **Rolls** a player actually made (Need or Greed); a fair die gives 50.5.
_Avoid_: Luck, roll average

**Dry Streak**:
A player's **Need** **Picks** in a row without a **Win**; **Greed** and **Pass** do not break it, a **Win** ends it.
_Avoid_: Bad luck streak, losing streak

**Pinned Player**:
A player the account keeps at the top of the **Stats**: the account's own characters by default, and friends pinned by hand.
_Avoid_: Favourite, friend, starred player

**Fair share**:
The **Wins** a player would have on average if only luck decided: each **Drop** adds 1 / (number of players who rolled for it with the winning kind of **Pick**). A **Drop** without a **Winner** among those players counts for nobody.
_Avoid_: Expected wins, quota

**Difference**:
**Wins** minus **Fair share**, both on the **Drops** that count for the **Fair share**; above 0 is luckier than average.
_Avoid_: Luck, score, balance

**Regular**:
A player who was on **Drops** with one of the account's characters on 3 or more days, whatever the **Picks**; a day starts at 06:00. Found by itself, never a **Pinned Player** because of it.
_Avoid_: Friend, main raider, buddy

**Shared Drop**:
A **Drop** on which the logged-in character and the other player both picked **Need**, **Greed** or **Pass**.
_Avoid_: Common drop, joint roll

## Where it is shown

**Board**:
The window that opens by itself when a **Drop** the player may roll on comes up, shows every running **Drop** with its **Picks**, **Rolls** and **Winner**, and closes again a while after the last one ends.
_Avoid_: Popup, overview, roll frame, roll window

**Board look**:
How the **Board** looks, per account: its scale, the opacity of its background (and its cards'), its width, its maximum height (a share of the screen, then it scrolls), compact cards and its frame strata (what it covers and what covers it; High at first). Its defaults are the look before 0.2.0; Reset look goes back to them. Set in the Module Tab's Board look sub-tab (next to History and Stats); its Preview opens the Board with sample Drops.
_Avoid_: Skin, theme, style (the Core's Style is the colours and widgets)

**Roll Effect**:
A short show the moment a **Drop** the player rolled on finishes with something special: the item flight, the candle, or both. Its kinds: Jackpot (won with **Need**, an epic, or a **Roll** of 100), Lucky win (won with less than 40), So close (lost by 3 or less), Tied (lost with the **Winner**'s own number), Rolled a 1. Set in the Module Tab's Roll effects sub-tab, off at first.
_Avoid_: Animation, celebration, special (for the kind)

**History**:
Every finished **Drop** the Module has seen, kept for the account across reloads and logouts, with the character of the player who saw it; shown in the Module Tab.
_Avoid_: Log, loot history (that is the game's own record)
