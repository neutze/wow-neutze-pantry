# Changelog

## Unreleased
- New: a setup window asks once (account-wide) what your standard is; /np setup opens it again.
- Fixed: the stuck-cursor watch missed a cursor stuck after switching away from the game while a mouse button was down (the game then still believes the button is held). With the watch on, such a camera turn now lets go after 20 seconds; `/cursor held <seconds>` changes that, `/cursor held 0` switches it off.
- New: its own icon in the AddOns list and next to its page in the options, in the same style as the other Neutze add-ons.

## v0.2.0 — 2026-12-01
- New: menus, buttons and chat messages in German on a German client; every other language shows English. The texts sit in `Locales.lua`, so another language is one more block there.
- Fixed: code comments cleaned up; nothing changes in the game.

## v0.1.0 — 2026-11-30
- The stuck-cursor watch and its chat line are off by default (`/cursor watch` switches it on).
- No longer keeps a list of your character names in its saved settings.
- Its checkboxes use the standard template.
- For WoW Forever only: the TOC lists Interface 16001 (Classic Era's 11509 is gone).
- Stuck-cursor watch: lets go when the camera turns with the mouse for a second while no button is held (`/cursor watch`, `/cursor delay`, `/cursor tell`).
- `/cursor` and the key always run, even when the game still thinks a mouse button is held.
- Also fixes the cursor after a cinematic or movie (`/cursor cinematic`); `/cursor status` lists every switch.
- Never deletes a macro or unbinds a key (an earlier build cleaned up the author's old cursorfix macro on every account).
- Options page below **Neutze's** (when Neutze's Core is installed): switch the fix after loading screens; `/cursor options`.
- Every Neutze add-on now sits in one group and one category (**Neutze's**) in the AddOns list.
- First release: "Fix cursor" key binding (no key set; a key still running the old cursorfix macro is freed once), a fix after every loading screen (`/cursor auto` to switch), and `/cursor`.
