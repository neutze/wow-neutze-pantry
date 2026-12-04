# Changelog

## Unreleased
- New: Junk, Repair and Restock each ask once, in their own small window, what your standard is (what Junk sells and whether destroying asks first; whether Repair runs and who pays; what Restock buys, or nothing). The answer counts for the whole account: every character takes it over at its next login. Each options page has a Setup window button; /np setup opens them again, /np setup off stops them asking.
- New: its own icon in the AddOns list and next to its page in the options, in the same style as the other Neutze add-ons.

## v0.2.0 — 2026-12-01
- New: menus, buttons and chat messages in German on a German client; every other language shows English. The texts sit in `Locales.lua`, so another language is one more block there.
- Fixed: hunters with ammunition and pet food both on: ammunition that goes into the quiver no longer counts against the normal bag slots, so pet food is still bought when the bags have room.
- Fixed: with drinks, food and ammunition all on, each no longer counts the same free bag slots; it buys only what fits.
- Fixed: "spent ..." is what really left your purse, not what was planned.
- Fixed: code comments cleaned up; nothing changes in the game.

## v0.1.0 — 2026-11-30
- Buying is off until you switch it on, for hunters too (the ammo target stays quiver plus one stack).
- For WoW Forever only: the TOC lists Interface 16001 (Classic Era's 11509 is gone).
- With **Auctionator** installed, the shopping list becomes Auctionator's "Neutze's Pantry" shopping list: when the auction house opens (a switch), with the **Send to Auctionator** button, or `/np shop ah`. Only that one list is replaced.
- Optional: spend at most N gold per vendor visit (0 = no limit, the default).
- Switches for the "this vendor sells" chat line and the low-ammo warning.
- Every Neutze add-on now sits in one group and one category (**Neutze's**) in the AddOns list.
- First release as its own add-on (before, part of the Neutze's Pantry download).
- Every price shows as gold, silver and copper, each in its coin's colour with its coin icon (Best Buys, Junk, Repair, Restock), never as a bare copper number.
- Restock, hunters: ammunition buying is on, and the target is your quiver or ammo pouch plus one stack. Typing a number in the box sets a fixed count instead.
- New add-on **Neutze's Junk** : sells your grey items when you open a vendor. Optional, off by default: also plain food and drinks that give no Well Fed, with "keep the strongest food and the strongest drink" on by default. Shift skips; prints what it sold. With Restock installed it sells first, then Restock buys.
- **Split into small add-ons, one job each** (each its own CurseForge project): Neutze's Core (the `NeutzePantry` folder, required by all), Neutze's Pantry (the consumable modules), Glow, Restock, Best Buys, Self Buffs, Repair, Hush and a Suite that installs them all. Your settings stay where they are. If an old folder (NeutzePantry_Alerts, _Repair, _BestBuys, _SelfBuffs) is still installed, the add-on that replaces it stays off and tells you which folder to remove.
- Restock does all vendor buying, including pet food (Pet Food no longer buys by itself).
