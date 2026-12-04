<img src="art/logo-400.png" width="128" align="right" alt="Neutze's Hush logo">

# Neutze's Hush

Fewer red error messages for **World of Warcraft: Forever**, without missing the ones that matter.

Spamming a wand, a stance switch or an ability that isn't ready fills the middle of your screen with red text and the "Not enough mana!" voice. Hush hides the errors that only repeat what you already know, and keeps the ones that tell you something.

- **Hidden by default:** not enough mana, rage, energy or focus; combo points; ability, spell or item not ready; another action is in progress; that is already being used; can't do that yet; out of range, too far away, too close, facing the wrong way, not in front, not behind, line of sight; no target, invalid target, nothing to attack; must be in a stance or form.
- **Shown by default:** inventory or bag full, can't carry any more, can't do that in combat, can't equip, missing reagent, requires a spell focus, no ammo, no fish hooked.
- Errors that aren't on the list always show. A hidden error stays silent too.
- `/hush last` (or `/nh last`) right after an error hides exactly that one (or shows it again). `/hush on`, `/hush off`, `/hush stats` (what was hidden this session), `/hush reset`.
- Options: Options > AddOns > Neutze's > Neutze's Hush, or `/hush`. Tick each message on or off, and mute the error voice for every error.
- **Requires [Neutze's Core](https://github.com/neutze/wow-neutze-pantry/tree/main/NeutzePantry)** (folder `NeutzePantry`; it comes in the same download). This add-on's options page sits under Neutze's.
- Matches the game's own error texts, so it works in any client language. The one exception is "That is already being used", which it only recognizes on an English client.

## Install
On CurseForge it comes in the one Neutze download, **Neutze's Pantry**, with Core and the other add-ons. By hand: download the Neutze's Pantry zip from [Releases](https://github.com/neutze/wow-neutze-pantry/releases), which holds every add-on, into `World of Warcraft/_forever_/Interface/AddOns/`.

Part of the Neutze add-ons for WoW Forever; the [Neutze's Pantry](https://github.com/neutze/wow-neutze-pantry) README lists them all.

## Feedback and wishes

Feedback and wishes are welcome. Leave a comment on the Neutze's Pantry page on CurseForge or open an issue on GitHub. I read every one, and they decide what goes into the next version.

## License
MIT
