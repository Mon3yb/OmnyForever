# Probe plan: left-behind loot that arrives by mail

Status: resolved

GoldDigger should count items InstaYoink leaves behind (BoP rule, Never Yoink) that the game
later mails. Before building, one recording has to show what the game really does.
Tool: WowDataProbe 0.5.0 (installed in Forever). One session, about 15 minutes, alone, outside an instance.

## What the recording must answer

1. Is a left-behind item mailed at all, and is that true for a BoP item and for a plain item?
2. When does the mail arrive: at once, or when the corpse despawns?
3. Is the item still in the corpse until then, and is it mailed if you take it by hand first?
4. Who sends the mail, and what is its subject?
5. What does the game say when the item is taken from the mail ("You receive loot" or "You receive item")?

## Before you start

- InstaYoink: Fast Loot on, BoP setting on **Always**.
- Put one cheap item that is not BoP and drops often where you farm (a grey or a cloth) on **Never Yoink**.
- Pick mobs that drop a BoP item often enough, and a mailbox you can reach afterwards.
- Look at the mailbox once and note how many mails are in it.

## Steps

Type each line as written. The marks are what the report is read by.

```
/probe start left behind mail
/probe event LOOT_READY
/probe event ITEM_PUSH
/probe event UPDATE_PENDING_MAIL
/probe event MAIL_SHOW
/probe event MAIL_INBOX_UPDATE
/probe event MAIL_SUCCESS
/probe event CLOSE_INBOX_ITEM
/probe event MAIL_CLOSED
```

**A. Plain item left behind**

1. Kill mobs until one holds the Never Yoink item. The loot window shows with it.
2. `/probe mark A left plain` then close the loot window without taking the item.
3. Stay next to the corpse. When the corpse is gone: `/probe mark A corpse gone`.
4. When the mail icon appears at the minimap: `/probe mark A mail icon`.
   If none came 5 minutes after the corpse went: `/probe mark A no mail`.

**B. BoP item left behind**

5. Kill mobs until one holds a BoP item. `/probe mark B left bop`, close the window without taking it.
6. As in 3 and 4, with `B corpse gone`, `B mail icon` or `B no mail`.

**C. Left behind, then taken by hand** (only if another BoP or Never Yoink item drops)

7. `/probe mark C left`, close the window. Wait 30 seconds, open the corpse again.
8. If the item is still there: `/probe mark C still there`, take it, `/probe mark C taken by hand`.
   If the corpse cannot be opened or is empty: `/probe mark C gone`.
9. After the corpse is gone, wait 5 minutes: `/probe mark C mail icon` or `/probe mark C no mail`.

**D. At the mailbox**

10. `/probe mark D mailbox`, open the mailbox.
11. For each new mail, with its number in the list (1 is the top one): `/dump GetInboxHeaderInfo(1)`.
    The probe cannot record the inbox, so take a screenshot of the chat output, or tell me the
    sender and subject as they stand there.
12. `/probe mark D take`, take the items out of the mails one by one.
13. Close the mailbox, then:

```
/probe stop
/reload
```

## Afterwards

Tell me it is done, with the sender and subject from step 11. I read the report with:

```
python3 tools/probe_report.py ".../_forever_/WTF/Account/MONEYBANKER/SavedVariables/WowDataProbe.lua"
```

The answers go into `wow-data/forever/FACTS.md`. Then one build: InstaYoink tells GoldDigger what
it left behind and why, and GoldDigger counts it at the moment the recording shows is right.

## Not covered

- A group: whether others can take a left-behind item, and who gets the mail. Worth a second, short
  recording only if the first shows that mailing is reliable.
- Instances, where the game hides the corpse a slot belongs to.

## Answer

Recorded on 2026-12-27 (four Zul'Farrak runs alone, without the marks and the mail events of this plan) and
seen in game the same day:

- All 23 rare items left in boss corpses came by mail, one mail item per item left; bind type does not matter.
- What is left in a rare mob stays in its corpse and no mail comes (a pattern in the recording, BoP items seen
  by the user and a friend).
- An item taken by hand later is not mailed. Taking an item from a mail says "You receive item".
- Not recorded: when the mail is sent, its sender and subject, groups, trash mobs.

Built as GoldDigger 0.24.0 and InstaYoink 0.8.4: the option "Count loot left in a boss" counts what InstaYoink
leaves in a dungeon boss when the loot window closes. In game: "it works" (user, 2026-12-27).
