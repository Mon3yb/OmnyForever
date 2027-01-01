# 02: In-game facts: ammunition, ammo bags, buying at a vendor, the Strip in combat

Status: ready-for-human (done 2026-12-31: probe run in game, answers below and in wow-data `forever/FACTS.md`)

Spec: `../spec.md`

Nothing here is built on a guess: these are logged first, then the feature is built in one go.

## Known from the API data (wow-data `tools/api.py`, 2026-12-27)

- On the client, not in the docs: `BuyMerchantItem`, `GetMerchantNumItems`, `GetMerchantItemID`, `GetMerchantItemMaxStack`, `GetInventoryItemCount`, `CanAffordMerchantItem`.
- In the docs: `C_MerchantFrame.GetItemInfo(index)` (returns `MerchantItemInfo`, may return nothing), `C_Container.GetContainerNumFreeSlots(bag)` (free slots, bag family), `GetMoney`. Events `MERCHANT_SHOW`, `MERCHANT_UPDATE`, `MERCHANT_CLOSED`.
- `GetMerchantItemInfo` is not on the client.

## To find out

1. **Ammo slot**: which inventory slot holds ammunition on Forever, what `GetInventoryItemID` and `GetInventoryItemCount` give for it, and whether the count is all of that ammunition in the bags or one stack.
2. **Ammo bag**: the bag family `GetContainerNumFreeSlots` gives for a quiver and for an ammo pouch; whether its free slots are counted apart from the normal bags.
3. **Vendor rows**: the fields of `MerchantItemInfo` at a reagent vendor and an ammunition vendor (price, stackCount, numAvailable, a price other than money).
4. **Buying**: does `BuyMerchantItem(index, n)` work when called from `MERCHANT_SHOW` without a click, and for `n` above one vendor stack? Does BugSack name a blocked action?
5. **Combat**: can a plain frame anchored to the Bar (which holds secure buttons) be shown, hidden and moved in combat?
6. **Reagent count in combat**: does `C_Item.GetItemCount` give a plain number in combat and in a boss fight (no secret value)?

## Probe plan (WowDataProbe 0.5.2, written 2026-12-27; installed in Forever 2026-12-28)

The probe addon in wow-data got four commands for this: `/probe ammo`, `/probe merchant`, `/probe buy`, `/probe strip`. Install `addon/WowDataProbe` from wow-data first (a `/reload` is enough, no new files).

On a character that shoots (a hunter is best: ammo slot and quiver), in a city:

1. `/probe start reagents`
2. `/probe ammo` with ammunition equipped. Then put a different arrow in the slot and `/probe ammo` again. (1, 2)
3. Open a **reagent vendor**: `/probe merchant`. Open an **ammunition vendor**: `/probe merchant`. (3)
4. At the ammunition vendor note the row number of the cheapest arrow in the chat output, then `/probe buy <row> 1`, close the window and open it again. It buys once without a click and says what happened. This spends a few copper. (4)
5. Same vendor: `/probe buy <row> 400`, close and reopen. Does one call buy more than one vendor stack? (4) It costs two stacks of that arrow.
6. Out of combat: `/probe strip`. A teal and an orange square appear below the middle of the screen. Fight any mob for about 20 seconds; the orange square should blink and jump every 2 seconds. Watch for a "blocked" message. After the fight `/probe strip` again. (5)
7. During the same fight, or another: `/probe ammo 2512` (any item ID you carry). (6)
8. `/probe stop`, then `/reload`.

On a warlock, if at hand: `/probe ammo 6265` with some Soul Shards, to see how unstackable shards count.

The answers are in the SavedVariables file `WowDataProbe.lua` under `ammo`, `merchant`, `buys`, `strip` and `blocked`, and as `extra` events in the session timeline (`python3 tools/probe_report.py <file> --all`). `probe_report.py` does not print these dumps by itself yet: read them from the file.

## Done when

- A `/probe` plan for WowDataProbe covers 1 to 6, the user has run it, and the answers are in `forever/FACTS.md` and, where they are pitfalls, in `shared/addon-notes.md`.

## Comments

### 2026-12-31: probe run on a level 6 hunter

1. **Ammo slot**: slot 0. `GetInventoryItemCount("player", 0)` is all of that ammunition in the bags (same as `C_Item.GetItemCount`), other arrows not counted.
2. **Ammo bag**: a quiver has bag family 1, normal bags 0; its free slots are given for that bag alone. Ammo pouch not seen.
3. **Vendor rows**: `price` is for `stackCount` items (Rough Arrow 10 for 200, Symbol of Kings 2700 for 20), `numAvailable` -1 = unlimited, `isPurchasable` false when the level is too low. `CanAffordMerchantItem` gives nil: compare with `GetMoney()`.
4. **Buying** from `MERCHANT_SHOW` works without a click. One call buys at most one full stack: 400 arrows gave "Internal bag error", bought nothing and raised no Lua error; 200 worked.
5. **Combat**: a plain frame anchored to a secure one can be shown, hidden, moved and resized in combat (48 of 48 tries, nothing blocked).
6. **Counts in combat**: plain numbers in a fight outdoors.

Not tested: several `BuyMerchantItem` calls in a row, an ammo pouch, Soul Shards on a warlock, counts in a boss fight.
