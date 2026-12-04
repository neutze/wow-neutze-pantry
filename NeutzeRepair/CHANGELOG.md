# Changelog

## Unreleased
- New: Junk, Repair and Restock each ask once, in their own small window, what your standard is (what Junk sells and whether destroying asks first; whether Repair runs and who pays; what Restock buys, or nothing). The answer counts for the whole account: every character takes it over at its next login. Each options page has a Setup window button; /np setup opens them again, /np setup off stops them asking.
- Fixed: with Neutze's Junk installed, Repair waits until Junk has sold, so a character short of gold is repaired with the money from the sale.
- New: its own icon in the AddOns list and next to its page in the options, in the same style as the other Neutze add-ons.

## v0.2.0 — 2026-12-01
- New: menus, buttons and chat messages in German on a German client; every other language shows English. The texts sit in `Locales.lua`, so another language is one more block there.
- New: new characters start with "Guild bank first, then my money" (was "My money first, then the guild bank"). A character that used Repair before keeps its setting.
- Fixed: closing the vendor right after a repair that didn't go through no longer prints "repaired"; with the vendor closed it looks at your worn gear instead.
- Fixed: "repaired for ..." is only said when the repair really happened; if the guild bank didn't pay, it says so.
- Fixed: a damaged "Who pays" setting falls back to your own money, never to the guild bank.
- Fixed: code comments cleaned up; nothing changes in the game.

## v0.1.0 — 2026-11-30
- For WoW Forever only: the TOC lists Interface 16001 (Classic Era's 11509 is gone).
- New installs pay with your own money first, then the guild bank; guild bank first is still one click away.
- Every Neutze add-on now sits in one group and one category (**Neutze's**) in the AddOns list.
- First release as its own add-on (before, part of the Neutze's Pantry download).
- Every price shows as gold, silver and copper, each in its coin's colour with its coin icon (Best Buys, Junk, Repair, Restock), never as a bare copper number.
- **Split into small add-ons, one job each** (each its own CurseForge project): Neutze's Core (the `NeutzePantry` folder, required by all), Neutze's Pantry (the consumable modules), Glow, Restock, Best Buys, Self Buffs, Repair, Hush and a Suite that installs them all. Your settings stay where they are. If an old folder (NeutzePantry_Alerts, _Repair, _BestBuys, _SelfBuffs) is still installed, the add-on that replaces it stays off and tells you which folder to remove.
- Options: four categories. **Neutze's Pantry** keeps food, potions and other consumables; **Neutze's Self Buffs** the sleeping bag, campfire, shout, Victory Rush and tracking buttons; **Neutze's Glow** the button highlights (Alerts: glow, stock borders, shopping list, restock); **Neutze QoL** Companion, Stable, Macros, Hush and Repair.
- New module **Repair** : repairs all your gear when you open a vendor that can repair. Who pays, per character: guild bank first, then your money (default); your money first, then the guild bank; only your money; only the guild bank. Hold Shift to skip. The guild bank pays only where the client supports guild bank repairs, your rank allows it and today's limit covers the bill.
