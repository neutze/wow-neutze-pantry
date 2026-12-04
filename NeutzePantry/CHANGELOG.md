# Changelog

## Unreleased
- Fixed: the Health and Mana macros (NPbaHP, NPbaMP) and Food only / Drink only got no red border when you had no food or drink left. Their "keep at least" default is now 1: red when none is left, still no orange border while some is left.

## v0.2.0 — 2026-12-04
- New: setup windows also for Glow, Self Buffs, Debuffs, Cooldowns, Best Buys, Companion and Cursor Fix, each with only the few choices that matter (how reminders reach you, when things glow, which enemies, Best Buys amounts, pet and cursor behaviour). They come one after the other in a fixed order: glows, vendor, the rest.
- New: Junk, Repair and Restock each ask once, in their own small window, what your standard is (what Junk sells and whether destroying asks first; whether Repair runs and who pays; what Restock buys, or nothing). The answer counts for the whole account: every character takes it over at its next login. Each options page has a Setup window button; /np setup opens them again, /np setup off stops them asking.
- Fixed: `/np list` no longer stops on a page that has no item category of its own (Next Missing Buff).
- Fixed: the Health elixir and Health flask macros (NPelHP, NPflHP) counted 0 with a full stack in the bags, so their buttons showed "0" and an empty border; they counted Basics' food instead of their own items.
- New: its own icon in the AddOns list and next to its page in the options, in the same style as the other Neutze add-ons.
- New: your own ignore list for the Pantry macros. `/np ignore` and Shift-click an item: no macro uses it (again to take it back); `/np ignore` alone lists them, `/np ignore clear` empties it. The Neutze's Pantry page shows the list, and a switch there turns off using Buffet's ignore list.
- New: menus, buttons and chat messages in German on a German client; every other language shows English. The texts sit in `Locales.lua`, so another language is one more block there.
- New: items are recognized on a German client too. Tooltips and item names are read through a German word list (`BF.TIP_WORDS`), so the Pantry macros, Glow, Restock, Best Buys and Junk find the same items as on an English client.
- New: spec names and roles show in German; the saved settings keep the English names.
- Fixed: an empty macro whose icon is set by name is written once, not again on every bag change.
- New: icons in the options. Every page below **Neutze's** shows its add-on's icon in the list on the left and next to the page title, and the **Neutze's** page lists the add-ons with their icons. Switch: "Show each add-on's icon in the options" on the **Neutze's** page (setting `NeutzePantryDB.optionIcons`).
- Fixed: code comments cleaned up; nothing changes in the game.

## v0.1.0 — 2026-11-30
- Core no longer renames macros from before v0.0.2 by name: a macro of yours called Dynamite or Bomb is never touched.
- Each add-on prints in chat under its own name (Repair's line no longer says Pantry).
- Glow chat reminders and hunter ammo buying are off by default (switch them on in Glow and Restock).
- For WoW Forever only: the TOC lists Interface 16001 (Classic Era's 11509 is gone).
- First login: one chat line says where the options are (`/np`, Options > AddOns > Neutze's).
- One entry in the options, **Neutze's**: every Neutze add-on's page sits below it (Pantry pages first, then Glow, Self Buffs and the quality-of-life ones). Before, there were four top-level entries.
- `/np order` sets the order of the Pantry pages in the options (`/np order reset` goes back); a page can be shown only for one class (`NeutzePantryDB.pageClass`, e.g. Ammunition for hunters), its macros keep working.
- Macros pick only items you can use: an item whose tooltip says "Requires Level N" above your level is skipped (setting `NeutzePantryDB.usableOnly`), and they update on level-up.
- Macros update the next frame after your bags change (at most 5 times a second), at once when a fight ends, 1 second after loading.
- Empty-macro icons: Major Mageblood for the Mana Regen elixir, Draenic Wisdom for the Spirit elixir.
- Safety: no more one-time clean-up of old macros; Core never deletes a macro of yours.
- The "last one" chat line has its own switch on the Glow page.
- Every Neutze add-on now sits in one group and one category (**Neutze's**) in the AddOns list.
- First release as its own add-on (before, part of the Neutze's Pantry download).
- Recipes, quest items and keys are never picked for a macro (a "Recipe: Mudjaw Snapper" was taken for Well Fed food).
- Every price shows as gold, silver and copper, each in its coin's colour with its coin icon (Best Buys, Junk, Repair, Restock), never as a bare copper number.
- Glow: an empty Pantry macro (elixir, whetstone, ...) is red straight after a /reload too; before, the golden buff glow showed until the first bag scan.
- Options open at once: every Neutze page is built in the background a few seconds after login (one every 0.1 s, never in combat), at the width the options window had last time, and kept; button tooltips use the last bag scan instead of scanning again; Best Buys fills its list in place instead of rebuilding.
- Options open faster: a page waits at most 3 frames for its size (was up to a second), only the page you're looking at is rebuilt when something changes (the others when you next open them; Best Buys used to rebuild every page after its price scan), and the price scan looks at no more than 300 items per frame.
- Basics: no more Hearthstone when you're out of food or drink. Health (auto) and Mana (auto) show what's missing: in combat with no healthstone, potion or gem, the empty vial; out of combat with no food, a loaf of bread (no drink: the drink icon).
- Pantry macros with nothing left no longer show the "?" icon: potions, elixirs, flasks, oils and poisons show an empty vial, weapon stones a plain stone, Well Fed food the Well Fed icon, plain food a loaf of bread, the rest the item they used last (or one that fits the module).
- Options: check boxes and radio buttons work like Blizzard's: clicking the label ticks them, and they make the options click sound.
- Best Buys has a shopping window: `/np best`, the minimap button (or any LibDataBroker bar such as HidingBar) and, if you like, it opens by itself next to the auction house. One row per Pantry macro: the best item you can use at your level, the cheapest one, their prices, how many you carry against your target and what the rest costs. Click an item to search it at the auction house (Auctionator when installed), Shift-click to link it; "Search what I'm short of" searches every missing item at once. `/np best print` still writes the list to chat.
- Options pages draw on the first open: a page now waits until the options window has given it its size before it builds, and every Neutze page (also Companion, Stable, Macros, Hush) refreshes its scroll area right after it shows. Before, some pages stayed blank until you went to another page and back.
- **Split into small add-ons, one job each** (each its own CurseForge project): Neutze's Core (the `NeutzePantry` folder, required by all), Neutze's Pantry (the consumable modules), Glow, Restock, Best Buys, Self Buffs, Repair, Hush and a Suite that installs them all. Your settings stay where they are. If an old folder (NeutzePantry_Alerts, _Repair, _BestBuys, _SelfBuffs) is still installed, the add-on that replaces it stays off and tells you which folder to remove.
- Fixed for the Forever client: GetItemInfo, GetItemCount, GetSpellInfo and other old globals are missing there, which broke the Alerts stock check ("attempt to call a nil value", Alerts line 173), the macro button tooltips in /np and the weapon Auto macro. Every module now takes them from the core (C_Item / C_Spell where the old ones are gone). Alerts no longer reads buffs in combat (the client hides them then and raised an error every refresh); the glows keep their last state until combat ends. /np in combat opens the options when combat ends instead of being blocked.
- New module **Best Buys**: for every Pantry macro, the best item you can use at your level and the cheapest one, with prices from Auctionator (auction house) and from the vendors you've visited. Page Best Buys in /np, or `/np best`.
- Options: four categories. **Neutze's Pantry** keeps food, potions and other consumables; **Neutze's Self Buffs** the sleeping bag, campfire, shout, Victory Rush and tracking buttons; **Neutze's Glow** the button highlights (Alerts: glow, stock borders, shopping list, restock); **Neutze QoL** Companion, Stable, Macros, Hush and Repair.
- Options pages no longer stay blank sometimes. They build one frame after they open, rebuild when they get their real width, and if a page fails to build, the error is printed in chat and it tries again the next time you open it.
- Options: every enabled module has its own page under Neutze's Pantry (Basics, Well Fed, Elixirs, ..., Alerts), followed by Companion, Stable and Macros. The first page only holds the spec picker and your role (Tank, Healer or Damage, from the spec). Disabled modules have no page.
- Pantry is now the parent of the suite: Neutze's Companion, Stable and Macros require it and put their options pages under Neutze's Pantry (`NeutzePantry.AddSubPage`).
- Core: bag scan now counts how many items each category holds; `/np <word>` commands and update hooks for modules.
