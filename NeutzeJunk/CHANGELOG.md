# Changelog

## Unreleased
- New: Junk, Repair and Restock each ask once, in their own small window, what your standard is (what Junk sells and whether destroying asks first; whether Repair runs and who pays; what Restock buys, or nothing). The answer counts for the whole account: every character takes it over at its next login. Each options page has a Setup window button; /np setup opens them again, /np setup off stops them asking.
- Fixed: on new characters, "every drink on a character without mana" and "Mild Spices" no longer count as junk to destroy until you switch them on. Characters that used Junk before keep their settings.
- Fixed: after selling, Junk lets Neutze's Repair go before Neutze's Restock, so the money from the sale can pay the repair.
- New: on a character without mana, plain drinks can be sold at the vendor too (a switch on the Junk page, off by default).
- New: with "worth the least of everything", a switch for spare potions: only your best healing potion stays, and your best mana potion on a character with mana. Elixirs, flasks, scrolls and other consumables are never destroyed.
- New: the README shows in a chart how Junk picks what to destroy.
- New: "Destroy what is worth the least of everything" (a switch on the Junk page, off by default): greys, white gear, white trade goods and spare plain food and drink, by total stack value (the Auctionator price when it knows one, or the vendor price if higher). Your best food stack stays, and your best drink stack on a character with mana. Never green or better, quest items, ammunition, reagents, bags, potions, profession tools, campfire wood and flint, raw fish or Well Fed food.
- Fixed: "Destroy one now" said "couldn't destroy": the game does not let add-ons delete items. Junk now puts the cheapest junk stack on your cursor; click the ground and confirm in the game's own box to destroy it, right-click to keep it.
- New: when your bags are full, the confirm box suggests the cheapest junk stack (a switch on the Junk page, off by default). Nothing goes without your click, never in combat, a capital or a rest area, at most once every 30 seconds.
- New: `/np junk debug` says at every vendor how many stacks Junk will sell (again to switch it off).
- New: nothing is destroyed while you are in a capital city or a rest area such as an inn, where a bank character may stand (a switch on the Junk page, on by default).
- Fixed: buff food is never sold or destroyed as plain food. Food whose tooltip has a second effect ("Also restores 8 Mana every 5 seconds") or a buff that lasts minutes now counts as buff food, not only food that names Well Fed.
- New: its own icon in the AddOns list and next to its page in the options, in the same style as the other Neutze add-ons.

## v0.2.0 — 2026-12-01
- New: menus, buttons and chat messages in German on a German client; every other language shows English. The texts sit in `Locales.lua`, so another language is one more block there.
- New: raw fish and cooking ingredients are recognized on a German client (needs Neutze's Core v0.2.0 for the German word list).
- New: your own lists. `/np junk keep` and a Shift-clicked item: never sold or destroyed, even a grey. `/np junk sell` and an item: always sold at a vendor (only sold, never destroyed for being on the list). Again to take it off; `/np junk lists` shows both, and so does the Junk page.
- New: sells at most 12 stacks per vendor visit, the most valuable first, so the vendor can still buy back every one (a switch on the Junk page, on by default). The chat line says how many are left for next time.
- Fixed: selling stops at once when a trade, the mailbox, the bank or the auction house opens, so a junk item can never go anywhere but to the vendor.
- Fixed: only trade goods a vendor has in unlimited supply are remembered as "a vendor sells this"; the remembered list starts again once.
- Fixed: "Also herbs and trade goods a vendor sells" is off for new installs (it only ever applied to "Destroy one now", after its confirm box). Your own choice stays.
- Fixed: code comments cleaned up; nothing changes in the game.

## v0.1.0 — 2026-11-30
- "0: always ask" now really asks before destroying, also for items with no sell price.
- For WoW Forever only: the TOC lists Interface 16001 (Classic Era's 11509 is gone).
- "Destroy one now", `/np junk free` and its key ask before destroying anything. The automatic "keep a bag slot free" option is gone: Junk never destroys on its own.
- Every Neutze add-on now sits in one group and one category (**Neutze's**) in the AddOns list.
- First release as its own add-on (before, part of the Neutze's Pantry download).
- Every price shows as gold, silver and copper, each in its coin's colour with its coin icon (Best Buys, Junk, Repair, Restock), never as a bare copper number.
- Junk: one choice for plain food and drinks (no Well Fed), used for selling and for destroying: None, Low (all but the strongest food and drink) or All.
- New add-on **Neutze's Junk** : sells your grey items when you open a vendor. Optional, off by default: also plain food and drinks that give no Well Fed, with "keep the strongest food and the strongest drink" on by default. Shift skips; prints what it sold. With Restock installed it sells first, then Restock buys.
