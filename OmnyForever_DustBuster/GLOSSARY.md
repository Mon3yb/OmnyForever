# DustBuster

A **Module** of Omny Forever that tells, for each item that can be disenchanted, whether disenchanting it, selling it to a vendor or selling it at the auction house earns more, and keeps count of what disenchanting really earned.

## Language

**Disenchantable Item**:
An uncommon (green), rare (blue) or epic (purple) armor or weapon. Only these get a **Verdict**.
_Avoid_: DE item, enchantable

**Bucket**:
The kind of a **Disenchantable Item** that decides what disenchanting it yields: its item level band (e.g. 41–45), its quality and whether it is armor or a weapon.
_Avoid_: Category, group, tier

**Yield**:
What disenchanting an item of one **Bucket** gives: each **Material** with its chance and its amount range.
_Avoid_: Drop table, loot, outcome

**Default Table**:
The **Yield** of every **Bucket** as the Module ships it. Each Bucket is marked **verified** (checked for WoW Forever) or not.
_Avoid_: Standard table, Classic table, built-in data

**Own Rates**:
The **Yield** of one **Bucket** as measured from the player's own **Disenchants**. Used instead of the **Default Table** once the Bucket has at least the **Sample Size** of Disenchants.
_Avoid_: Own data, custom table, learned rates

**Sample Size**:
The number of **Disenchants** a **Bucket** needs before its **Own Rates** count. A setting.

**Material**:
What disenchanting gives: a dust, an essence, a shard or a crystal.
_Avoid_: Mat, reagent (UwUnravelator's word), result

**Disenchant Value**:
What disenchanting one item is expected to earn: the auction house price of each **Material** times its expected amount, minus the auction house cut.
_Avoid_: EV, expected value, DE price

**Auction Value**:
What selling the item itself at the auction house earns: its own auction house price minus the auction house cut. Only for an item that is not bound.
_Avoid_: AH price, market value

**Deposit**:
What putting an item up at the auction house costs: 5, 20 or 60 % of its vendor price for 2, 8 or 24 hours (the setting "Auction length"). It comes back when the item sells and is lost when it does not.
_Avoid_: Fee, listing cost, cut (the 5 % the auction house keeps of a sale)

**Caution**:
How many **Deposits** the **Auction Value** must earn more than the next best option before the **Verdict** is Auction: none (Off), one (Normal) or two (High). A setting.
_Avoid_: Risk level, sale chance (never known, never shown)

**Verdict**:
Which of disenchanting, the vendor and the auction house to choose for one item: the one that earns the most, the auction house only when it earns enough more for its **Deposit** (**Caution**). **Disenchant**, **Vendor** or **Auction**; **Unknown** when a price that matters is missing. Other Modules get it from `OmnyForever_DustBuster.VerdictFor(link, count)` as "DE", "vendor" or "AH" (Unknown and no Verdict: nil).
_Avoid_: Recommendation, decision, advice

**Badge**:
The small mark on an item's icon in the bags that shows its **Verdict**.
_Avoid_: Overlay, icon, label

**Enchanter**:
A character of the account whose enchanting skill the Module has seen. Its skill is remembered.
_Avoid_: Twink, DE alt

**Required Skill**:
The enchanting skill an item needs to be disenchanted.

**Disenchant**:
One item the player disenchanted, with the **Materials** it gave. Kept per account.
_Avoid_: DE, log entry, record

**Gain**:
What one **Disenchant** earned over selling the item to a vendor: the auction house value of the **Materials** it gave, as priced when it happened, minus the item's vendor price. Can be negative. Summed for the **Session**, today and in total.
_Avoid_: Profit, result, delta

**Session**:
The time since the player's character logged in. A reload does not end it.
_Avoid_: Login, run (GoldDigger's Session is something else: a measurement started by hand)
