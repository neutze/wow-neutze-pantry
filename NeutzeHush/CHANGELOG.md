# Changelog

## v0.2.0 — 2026-12-01
- New: menus, buttons and chat messages in German on a German client; every other language shows English. The texts sit in `Locales.lua`, so another language is one more block there.
- Fixed: Hush no longer replaces the game's own error handler; it listens for the error itself and passes on what is not hidden. Nothing changes in what you see.
- Fixed: code comments cleaned up; nothing changes in the game.

## v0.1.0 — 2026-11-30
- Its checkboxes use the standard template.
- For WoW Forever only: the TOC lists Interface 16001 (Classic Era's 11509 is gone).
- If the message filter ever fails, the error is shown instead of lost.
- Every Neutze add-on now sits in one group and one category (**Neutze's**) in the AddOns list.
- First release: hides the red error messages that only repeat what you know ("Not enough mana", "Another action is in progress", "That is already being used", "Out of range", "Ability is not ready yet", "Must be in Battle Stance", ...). A hidden error is silent too.
- Keeps the ones worth reading ("Inventory is full", "You can't carry any more of those items", missing reagents, no ammo). Errors not on the list always show.
- Options page under Options > AddOns > Neutze's > Neutze's Hush: tick each message on or off, mute the error voice for every error.
- /hush last hides (or shows again) the error you just saw; /hush on|off|stats|reset.
