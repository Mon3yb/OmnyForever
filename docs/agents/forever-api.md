# WoW: Forever addon notes

Forever (launched 2026-11-04) is Classic Era content on the **retail (Midnight, 12.x) API**.
Learned in game across this user's addons, Dec 2026. Check here before writing client code.
The same list is in each of the user's addon repos (RealCostAH, LootRuleWatch, AuctionatorOwnedCount, OmnyForever fork); keep them in step.

- **TOC:** `## Interface: 16001` (client 1.60.1). Classic Era addons (11509) don't load.
  Detect Forever with `local i = select(4, GetBuildInfo()); isForever = i >= 16000 and i < 17000`
  (`WOW_PROJECT_ID` is 18 since build 70170, 1 before).
- **Retail API, not Classic:** `GetItemInfo`, `GetItemQualityColor`, `GetItemIcon`, `EasyMenu`,
  `GetMouseFocus`, `InterfaceOptionsFrame_OpenToCategory` are gone; use `C_Item.*`, `MenuUtil`,
  `C_AddOns.*`. Classic craft APIs (`GetNumCrafts`, `GetNumTradeSkills`) are missing.
  `COMBAT_LOG_EVENT_UNFILTERED` is restricted. Some events don't exist: check
  `C_EventUtils.IsEventValid(event)` before `RegisterEvent` (an unknown event errors).
- **Items and spells** keep their Classic Era IDs; Forever adds new ones on top (e.g. 250336
  Elixir of Wicked Regeneration).
- **No realms.** `UnitName("player")` returns the surname as its second result; key a character
  by "First Surname".
- **Secret values:** the client hides some values from addons. Turning one into a string,
  concatenating, comparing or doing arithmetic on it raises an error. Check with
  `issecretvalue(v)` (guard that the function exists, call it in `pcall`) before using any value from
  auras, loot, loot rolls or units.
  - Aura data (`C_UnitAuras.GetAuraDataByIndex`) can be secret in combat. Keep counting down the
    timers read before combat, show an estimate, and read again on `PLAYER_REGEN_ENABLED`.
  - Loot source GUIDs (`GetLootSourceInfo`) can be secret inside instances: check each GUID with
    `issecretvalue` and treat only the secret ones as unknown.
  - In instances `C_Map.GetBestMapForUnit` can return the continent; skip continent/world map types.
- **Taint:** never `hooksecurefunc` chat functions (e.g. `ChatEdit_InsertLink`). It tainted the chat
  edit box, and sending a whisper then failed with a secret-value error. Take shift-clicked links
  through a slash command instead.
- **Combat lockdown:** a frame holding secure buttons (`SecureActionButtonTemplate`, e.g. click to use
  an item) can't `StartMoving`, be re-anchored, resized, shown or hidden in combat
  (`ADDON_ACTION_BLOCKED`). Check `InCombatLockdown()` first and apply layout changes on
  `PLAYER_REGEN_ENABLED`.
- **Protected calls:** purchases (`PlaceBid`, `StartCommoditiesPurchase`) need a real click and must
  be called directly in the click handler; wrapped in `pcall` they were silently blocked.
  `C_UI.Reload()` is blocked for addons: call `ReloadUI()` first thing inside a click or keypress.
- **AddOn enable state:** per-character enable doesn't stick on Forever (tested 2026-12-05:
  `DisableAddOn(name, character)` + reload left the addon loaded), although the retail API docs offer it.
  Switch for all characters: `C_AddOns.DisableAddOn(name)` / `EnableAddOn(name)` without a character,
  then `SaveAddOns()`. `GetAddOnEnableState` shows the old state until the reload.
- **Testing in game:** `/reload` picks up changed files. On Forever it also loads new files that a changed TOC
  lists, in an addon that was already there (Marco, 2026-12-31); no client restart. Not confirmed: a whole new
  addon folder, and retail. SavedVariables are only written on logout or `/reload`.
  The installed copies use CRLF line endings (Windows client run through Wine); keep them CRLF
  when copying a build over.
