# Changelog

## Unreleased
- New: a setup window asks once (account-wide) what your standard is; /np setup opens it again.

## v0.2.0 — 2026-12-01
- New: menus, buttons and chat messages in German on a German client; every other language shows English. The texts sit in `Locales.lua`, so another language is one more block there.
- New: eating and drinking are recognized in every language (the game's own names of Food and Drink).
- Fixed: the NPcoPet macro can be created when you have 18 or more character macros (WoW Forever allows 30).
- Fixed: after three summons that bring no pet out it stops trying until you change zone, leave a fight or dismount, instead of trying every 5 seconds.
- Fixed: a buff the game still hides right after a fight can no longer cause an error; the check waits for the next round.
- Fixed: the options and the README no longer say "invisible"; it reacts to stealth and Feign Death.

## v0.1.0 — 2026-11-30
- Opening the options page no longer summons your chosen pet over one you called by hand.
- The old "Companion" macro is no longer renamed. Its checkboxes use the standard template.
- For WoW Forever only: the TOC lists Interface 16001 (Classic Era's 11509 is gone).
- Sits in the **Neutze's** group and category in the AddOns list, and its page under the one **Neutze's** options entry (Options > AddOns > Neutze's).
- The pet field is no longer repeated in Pantry's panel. Its page under Neutze's is the place for it.
- The character macro is now called **NPcoPet** (NP + module code, like the Pantry macros). Your old "Companion" macro is renamed on login and stays on your bars.
- Now requires Neutze's Pantry. The options page moved under Options > AddOns > Neutze's Pantry.

## v0.0.1 — 2026-11-27
- First release: one companion pet per character, summoned again whenever no pet is out (never in combat, stealth, mounted, on a taxi, casting or eating).
- Options panel and /nc; character macro "Companion" with the pet's icon.
- Field at the bottom of /np when Neutze's Pantry is installed.
