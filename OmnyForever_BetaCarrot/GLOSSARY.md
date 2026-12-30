# BetaCarrot

A WoW Forever AddOn that automatically equips the right gear for the situation the player is in, for example the Carrot on a Stick while riding or the fishing hat while fishing.

## Language

**Situation**:
A state of the player that the AddOn detects automatically and that has its own **Assignment**. Several situations can be active at the same time, or none. Since 2.0.0 a Situation is data: a name and its **Conditions**; it is active when all of them hold. Every Situation is a **Preset** or an **Own Situation** (since 3.0.0 there is no fixed, always active one). Names are unique (any case) and at most 28 characters; a rename to an empty, taken or longer name keeps the old one.
_Avoid_: Trigger, mode, set, context

**Condition**:
One requirement of a **Situation**: a **Building Block**, its values and whether it is negated ("not"). All Conditions of a Situation must hold (AND); a Condition with several values holds when one of them matches (OR); a negated one holds when it would not. A Situation has at most one Condition per Building Block. A Condition that needs values (Talents, Instance Type, Group, Gathering, **Place**) but has none never holds, and a Situation without Conditions is never active.
_Avoid_: Rule, filter, trigger

**Building Block**:
One of the kinds of **Condition**. Shared with SnackBar (see the Core's GLOSSARY): **Talents** (Primary, Secondary; 3.2.0), **Instance Type** (Open World = outside any instance, Dungeon, Raid, Battleground), **Group** (Solo, Party, Raid; 3.2.0), **Resting** (an inn or a city; 3.2.0), **Mounted** (on a mount, flight paths do not count) and **Place**. BetaCarrot's own: **Fishing Pole** (a fishing pole in the Main Hand) and **Gathering** (Mining, Herbalism, Skinning, by mouseover with the **Gathering Hold**). Special rules belong to the Building Block, not to a Situation's name: every active Situation with a Fishing Pole Condition that leaves the Main Hand **Unchanged** keeps the fishing pole there.
_Avoid_: Condition type, criterion

**Place**:
The **Building Block** for where the player is: zones (uiMapID), instances (instance ID), names typed by the player (a zone, subzone or instance name, any case, any language) and numbers typed by the player (a uiMapID or instance ID), and the zone the player stood in when adding it. Inside an instance only instance entries match, outside only zone entries (so the Badlands do not count in Uldaman, the Plaguelands not in Stratholme).
_Avoid_: Zone filter, area

**Zone List**:
The fixed list of **Places** BetaCarrot ships with: every Classic Era zone of the Eastern Kingdoms and Kalimdor (the capitals included, by uiMapID), every dungeon, raid and battleground (by instance ID), each with its enUS and deDE name, in the groups Eastern Kingdoms, Kalimdor, Dungeons, Raids and Battlegrounds. The **Presets** take their Places from it; a name or number the player types and "Add current zone" tick its entry when it is in the list, and only what it does not know becomes a typed or current entry. Subzones (Booty Bay, Gadgetzan) are not in it; the player types them.
_Avoid_: Zone database, zone table, map list

**Preset**:
A **Situation** BetaCarrot ships with prefilled **Conditions** (the Situations listed below). The player may change its Conditions, reset them to the Preset ("Reset to Preset"; name and gear stay), rename it, delete it and add it again with "+ Preset" (back with its Preset Conditions, an empty **Assignment**, at its **Default Priority** place; numbered, e.g. "Desert 2", when an **Own Situation** took its name in between).
_Avoid_: Default Situation, template, built-in

**Own Situation**:
A **Situation** the player created with "+ New" ("New Situation", numbered when taken, on top of the **Priority**, no Conditions and so never active until the player adds one). Can be renamed and deleted like a **Preset**, but has no Preset to reset to and does not come back once deleted.
_Avoid_: Custom Situation, user Situation

**Assignment**:
The items a player has defined for one **Situation**, per **Equipment Slot** either a specific item or **Unchanged**.
_Avoid_: Trinket set, loadout, outfit

**Unchanged**:
An entry in an **Assignment** that leaves an **Equipment Slot** to the **Situation** with the next lower **Priority**; when no active Situation sets it, the slot is a **Free Slot**.
_Avoid_: Empty, none, any

**Priority**:
The order of the **Situations**, set per character by the player (Up / Down on the BetaCarrot tab, Reset brings back the **Default Priority** for the **Presets**, with the **Own Situations** on top in their order). When several are active, the highest one decides each **Equipment Slot** that it does not set to **Unchanged**.

**Default Priority**:
The **Priority** BetaCarrot starts with (see the list at the end).
_Avoid_: Weighting, rank

**Equipment Slot**:
One of the player's equipment positions the AddOn manages: Head, Hands, Feet, Main Hand, Off Hand, Trinket 1, Trinket 2.
_Avoid_: Inventory slot, gear slot

**Trinket Slot**:
One of the player's two trinket positions (Trinket 1 = upper, Trinket 2 = lower). Two **Equipment Slots** that can trade items with each other, like Main Hand and Off Hand.

**Pending Swap**:
An equipment change that is required but cannot happen yet because the player is in combat. It is carried out as soon as combat ends.
_Avoid_: Queue, deferred

**Paused**:
The state in which BetaCarrot stays loaded and keeps detecting **Situations** but swaps nothing (and drops a **Pending Swap**). The player pauses and resumes it with the switch on the BetaCarrot tab or `/carrot off|on`; it takes effect at once, without a reload, and is saved per character. Not to be confused with the Omny Forever Core's **Disabled Module** (unticked, not loaded since the last reload).
_Avoid_: Off, disabled, inactive

**Free Slot**:
An **Equipment Slot** that no active **Situation** decides (all of them leave it **Unchanged**, or none is active). BetaCarrot leaves it to the player: what they put on there by hand stays (since 3.0.0; before, **Open World** decided it). What the player puts on there becomes its **Baseline**; the only thing BetaCarrot does in a Free Slot is bring its Baseline item back.
_Avoid_: Empty slot, base slot, unmanaged slot

**Baseline**:
What the player wears in each **Equipment Slot** when no **Situation** decides it: one entry per slot (an item, empty, or not known yet), saved per character and shown read-only in the tab. BetaCarrot never forces it (unlike **Open World**): when a slot becomes a **Free Slot** again and holds something else (the Situation's item), its Baseline item comes back (out of combat; in combat as a **Pending Swap**). It learns only from the player: a Free Slot without an entry takes what it holds; an item put on by hand in a Free Slot becomes its Baseline; taking the Baseline item off by hand makes it empty (nothing comes back, a Situation's item then stays); a **Blizzard Equipment Set** sets it in every slot it put an item into; and before BetaCarrot changes a slot without an entry, what was there becomes the entry. Moving the Baseline item into the partner slot by hand gives the old slot the item it pushed out. It does not change by a Situation's swap, a **Hand Override**, its item coming back, **Loading**, **Paused** or `/carrot reset`. An item that is in neither bags nor equipment stays in the Baseline, marked missing (one chat line), and comes back once it is there again. The **Fishing Pole** rule: a fishing pole that an active Situation keeps in the Main Hand never becomes its Baseline, so the weapons from before come back when the pole goes into the bags. Until 3.1.0 the entries were **Remembered Items**, forgotten once back.
_Avoid_: Remembered Item (until 3.1.0), saved gear, snapshot, Open World, default set

**Loading**:
The moments in which the game state cannot be read reliably: the loading screen and the first 1.5 s after it, a backpack without slots, or no map outside an instance (for at most 5 s: a place that never has one is decided without it). BetaCarrot decides nothing while Loading (no swap, nothing remembered or forgotten) and looks again afterwards (since 3.0.2).
_Avoid_: Zoning, lag

**Blizzard Equipment Set**:
A set the player puts on with the game's own Equipment Manager (character window). The server moves it in slot by slot (in the code: the set swap, `setSwap` running / done); BetaCarrot waits until it has finished (`EQUIPMENT_SWAP_FINISHED`, at most 3 s), compares nothing in between and then treats every changed **Equipment Slot** as changed by hand: a **Free Slot** keeps the set's item, a slot a **Situation** decides gets a **Hand Override**. In every slot the set put an item into, the set's item becomes the **Baseline** (decided slots too, unlike a single item put on by hand), so the whole set stays when the Situation ends (since 3.0.1).
_Avoid_: Gear set, outfit

**Hand Override**:
When the player changes an item by hand in an **Equipment Slot** that a **Situation** decides, BetaCarrot keeps that item there for as long as the same **Situation** decides the slot with the same item. No **Assignment** and no **Baseline** changes: when the Situation ends, the Baseline item comes back (not after a **Blizzard Equipment Set**: it sets the Baseline, so its item stays). It ends when another **Situation** takes over the slot, the slot becomes a **Free Slot**, the **Assignment** changes, the player puts on something else, BetaCarrot is **Paused**, or with `/carrot reset`. A change made while Paused counts as a change by hand when BetaCarrot resumes.
_Avoid_: Lock, pin, manual mode

## Presets

**Fishing**:
The player holds a fishing pole in the Main Hand (equipped by hand): a Fishing Pole **Condition**. Highest **Default Priority**. While active, the Main Hand stays on the fishing pole unless **Fishing** assigns a different one (the Fishing Pole rule).

**Gathering Situation**:
**Mining**, **Herbalism** or **Skinning** (a Gathering **Condition** with that value). Becomes active when the mouse is over something the player can gather (ore vein, herb, skinnable corpse) out of combat, and stays active for a short **Gathering Hold** afterwards.

**Gathering Hold**:
The time (10 seconds) a Gathering **Condition** keeps holding after the last mouseover, so the gathering itself and the looting happen with the gathering gear on.

**Battleground**:
The player is inside a battleground instance (Warsong Gulch, Arathi Basin, Alterac Valley; the game reports the instance type `pvp`): Instance Type Battleground. Arenas do not count. Always placed directly above the higher of **Desert** and **Mounted** when it is added to a saved **Priority**, so its **Unchanged** slots fall through to **Mounted**: leave a **Trinket Slot** Unchanged and the Carrot on a Stick still comes while riding in a battleground; set both and it never does.
_Avoid_: PvP, BG zone

**Desert**:
The player is **Mounted** in a Desert area: Mounted and the **Places** Durotar, The Barrens, Thousand Needles, Desolace, Tanaris, Silithus, Badlands, Blasted Lands and the Zul'Farrak instance. By default directly above **Mounted**, so its **Unchanged** slots fall through to **Mounted** (e.g. The Desert Rose in Trinket 2 next to the Carrot on a Stick in Trinket 1).
_Avoid_: Desert zone, sand

**Mounted**:
The player is sitting on a mount. Flight paths do not count.

**Undead Area**:
The player is in Stratholme, Scholomance or Naxxramas (three instance **Places**). The Western and Eastern Plaguelands are two zone Places the player can add (the former Plaguelands switch; characters who had it on got them with 2.0.0).
_Avoid_: Scourge zone, AD zone

**Raid**:
The player is inside a raid instance (Instance Type Raid).

**Dungeon**:
The player is inside a 5-player instance (Instance Type Dungeon).

**Open World** (gone since 3.0.0):
Until 2.4.0 a fixed Situation, always active and last, whose **Assignment** was the player's base equipment and followed manual changes (Adopting). It forced its items into every slot no other Situation decided, so a trinket put on by hand was swapped back when another Situation assigned it. Replaced by **Free Slots** and the **Baseline**; "Open World" is now only a value of the Instance Type **Building Block** and a name the player may give an **Own Situation**.
_Avoid_: as a Situation: Default set, base equipment

## Default Priority (high → low)
Fishing > Mining > Herbalism > Skinning > Battleground > Desert > Mounted > Undead Area > Raid > Dungeon
