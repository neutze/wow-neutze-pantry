# Changelog

## Unreleased
- New: a setup window asks once (account-wide) what your standard is; /np setup opens it again.
- New: **Buy up to** on the options page: every row aims for at least this many of its item (a higher "Keep at least" number still wins). 0, the default, keeps the "Keep at least" numbers as before.
- Fixed: the Health elixir and Health flask rows show how many you carry instead of 0 (needs Neutze's Core from the same download).
- New: its own icon in the AddOns list and next to its page in the options, in the same style as the other Neutze add-ons.

## v0.2.0 — 2026-12-01
- New: menus, buttons and chat messages in German on a German client; every other language shows English. The texts sit in `Locales.lua`, so another language is one more block there.
- New: professions and spec labels in German; the item level check also reads a German tooltip.
- New: **To Auctionator** button in the shopping window (and `/np best ah`): the best item of every row you're short of, with how many you need, becomes Auctionator's shopping list "Neutze's Best Buys". Shown only with Auctionator installed. Needs Neutze's Core from the same download.
- Fixed: code comments cleaned up; nothing changes in the game.

## v0.1.0 — 2026-11-30
- Does not open with the auction house unless you switch that on.
- The price scan waits until you open its options page, instead of running at every login.
- For WoW Forever only: the TOC lists Interface 16001 (Classic Era's 11509 is gone).
- Shows below the one **Neutze's** options entry.
- Every Neutze add-on now sits in one group and one category (**Neutze's**) in the AddOns list.
- First release as its own add-on (before, part of the Neutze's Pantry download).
- Best Buys: "Shopping for" and "Spec" menus at the top. Pick any of your characters (they show once they have logged in with Best Buys) and one of its specs: the list then uses that character's class, professions, bags and targets.
- Every price shows as gold, silver and copper, each in its coin's colour with its coin icon (Best Buys, Junk, Repair, Restock), never as a bare copper number.
- Best Buys: only rows that fit your class and spec, even when the macro exists (no Mana or Wizard Oil, mana potions or caster elixirs on a warrior or rogue; no stones or attack power on a mage, priest or warlock). Alchemy bombs only with Alchemy, like explosives only with Engineering.
- Options open at once: every Neutze page is built in the background a few seconds after login (one every 0.1 s, never in combat), at the width the options window had last time, and kept; button tooltips use the last bag scan instead of scanning again; Best Buys fills its list in place instead of rebuilding.
- Options open faster: a page waits at most 3 frames for its size (was up to a second), only the page you're looking at is rebuilt when something changes (the others when you next open them; Best Buys used to rebuild every page after its price scan), and the price scan looks at no more than 300 items per frame.
- Battle Potions: new macro **NPpoBest, Best for my class**: drinks the best battle potion you carry for your class (warriors: Rage, then Strength, Attack Power, Haste, Agility, Free Action, Armor). Best Buys shows it with the same order.
- Best Buys window: Battle Potions start with "Best for your class" (warriors: Rage, then Strength, Attack Power, Haste, ...; rogues and hunters: Agility first; casters: Spell Power) with the next best kind as the alternative. Rage potions only show for warriors and druids.
- Best Buys window: only rows that fit your class and spec (no mana items for warriors and rogues, poisons only for rogues, stat food and elixirs only for your spec's stats), plus every macro you made. Explosives only show for engineers; plain food and drink don't show (potions and Well Fed food do). Each row shows the best item for you and a cheaper alternative. "Show what doesn't fit my class" shows everything.
- The Best Buys window is a Blizzard portrait window (like the bags or the auction house), with quality borders on the items and the buttons along the bottom.
- Best Buys has a shopping window: `/np best`, the minimap button (or any LibDataBroker bar such as HidingBar) and, if you like, it opens by itself next to the auction house. One row per Pantry macro: the best item you can use at your level, the cheapest one, their prices, how many you carry against your target and what the rest costs. Click an item to search it at the auction house (Auctionator when installed), Shift-click to link it; "Search what I'm short of" searches every missing item at once. `/np best print` still writes the list to chat.
- **Split into small add-ons, one job each** (each its own CurseForge project): Neutze's Core (the `NeutzePantry` folder, required by all), Neutze's Pantry (the consumable modules), Glow, Restock, Best Buys, Self Buffs, Repair, Hush and a Suite that installs them all. Your settings stay where they are. If an old folder (NeutzePantry_Alerts, _Repair, _BestBuys, _SelfBuffs) is still installed, the add-on that replaces it stays off and tells you which folder to remove.
- New module **Best Buys**: for every Pantry macro, the best item you can use at your level and the cheapest one, with prices from Auctionator (auction house) and from the vendors you've visited. Page Best Buys in /np, or `/np best`.
