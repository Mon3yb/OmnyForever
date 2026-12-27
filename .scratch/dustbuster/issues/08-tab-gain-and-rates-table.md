# 08: The tab as a balance, Own Rates as a table

**What to build:** The Module Tab with the sub-tabs Gain, Own Rates and Settings (user's choice 2026-12-27: prototype "Bilanz" with the table), and every Disenchant counted (0.8.1).

**Blocked by:** None

**Status:** ready-for-human

- [x] Pure, tested: `Log.Days`, `Log.Select`, `Log.Sum`, `Log.PerDay`, `Log.Materials`, `Rates.Cells`.
- [x] Smoke: the item found without a lock, the periods, a day of the chart, a Disenchant unfolded, the table.

**In-game checklist**
1. Disenchant several greens in a row: each is listed with the right item. `/dust debug` names how the last item was found.
2. The Gain page at the smallest Hub size: nothing overlaps, icons show.
3. A click on a day, on it again; a click on a Disenchant.
4. Own Rates: names are not cut off.

## Comments

### 2026-12-27: decisions

- A Gain keeps the prices of its day; the Materials show today's worth.
- Gaea's Cuffs (item level 46) were disenchanted with skill 63, so the Required Skill (Classic) looks wrong on WoW Forever. Not changed.
