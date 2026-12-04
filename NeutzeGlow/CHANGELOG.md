# Changelog

## Unreleased
- New: a setup window asks once (account-wide) what your standard is; /np setup opens it again.
- Fixed: when an elixir or flask buff runs out, the Health elixir and Health flask macros light up first again when you carry them (needs Neutze's Core from the same download).
- New: its own icon in the AddOns list and next to its page in the options, in the same style as the other Neutze add-ons.

## v0.2.0 — 2026-12-01
- New: menus, buttons and chat messages in German on a German client; every other language shows English. The texts sit in `Locales.lua`, so another language is one more block there.
- New: Well Fed, elixir and flask buffs are recognized on a German client.
- New: glows on ElvUI bars and every other bar built on LibActionButton too (a switch on the Glow page, on by default).
- Fixed: code comments cleaned up; nothing changes in the game.

## v0.1.1 — 2026-12-01
- Fixed: a switch on the Glow page for the orange border when running low (on by default). Off keeps only the red border when none is left.

## v0.1.0 — 2026-11-30
- Options page: the Pantry modules heading no longer draws over the count switches.
- Weapon buff time is skipped when the game hides it in combat, instead of erroring.
- For WoW Forever only: the TOC lists Interface 16001 (Classic Era's 11509 is gone).
- Fixed: an item in one of your own macros (a /use line) never glowed, because the macro's item was never read.
- Reminders are one choice on the Glow page for everything (consumables and Self Buffs): chat, on screen, sound.
- New switch: chat line when you use your last one or run out.
- New switch on the Glow page: show how many are left on the button (on by default; off keeps only the stock border), or only a 0 when none is left.
- New switch on the Glow page: show the game's own item count on Pantry macro buttons (on by default).
- Every Neutze add-on now sits in one group and one category (**Neutze's**) in the AddOns list.
- Each elixir glows when its own buff is missing. Before, one running elixir (or none known) decided for all of them, so the Defense elixir stayed dark. An elixir on your bar with none in your bags is now recognised too.
- First release as its own add-on (before, part of the Neutze's Pantry download).
- Your own macros glow for every spell they name, not only the step a /castsequence shows right now (Thunder Clap, then Demoralizing Shout).
- Glow: an empty Pantry macro (elixir, whetstone, ...) is red straight after a /reload too; before, the golden buff glow showed until the first bag scan.
- Self Buffs, shamans: Rockbiter, Flametongue, Frostbrand or Windfury Weapon glows when your main hand has no enchant or it runs out soon; your /castsequence totem macro glows in combat (or with an enemy targeted) when one of its totems is not down. One box each under Class on the Glow page.
- Glow: when you have none left (a whetstone, an elixir, ...), the button is red instead of golden, even when the buff is missing.
- Less stutter in combat: Glow only walks your action bars again when they change (not on every rage or cooldown update) and refreshes at most five times a second, and the bag scan reads each item's tooltip once per session instead of after every loot.
- New add-on **Neutze's Cooldowns** (needs Glow): your class cooldowns and your race's ability glow golden when ready. Warriors: Bloodrage, Berserker Rage, Death Wish, Recklessness, Sweeping Strikes, Shield Wall, Retaliation, Last Stand (Shield Block, Intimidating and Challenging Shout off by default), Pummel and Shield Bash while your target casts, Overpower, Revenge and Execute whenever usable. Races: Shadowmeld and Elune's Light, Stoneform, Escape Artist, Perception, Blood Fury, Will of the Forsaken, War Stomp, Berserking. By default class cooldowns glow only in combat or with an enemy targeted; race abilities whenever ready. `/np cooldowns` shows what the game says about each spell.
- Glow page: the on/off boxes are grouped into **Pantry**, **General**, your **race** and your **class**.
- New add-on **Neutze's Debuffs** (warriors, needs Glow): Thunder Clap, Sunder Armor (until 5 stacks, adjustable) and Demoralizing Shout glow golden when your enemy target doesn't have them. If the client hides the target's debuffs in combat, it says so once in chat.
- Glow page: one on/off box per glow, under **General** (Well Fed, Elixir, Flask, Weapon buff, sleeping bag, campfire, tracking) and under your **class** (for warriors: Battle Shout, Victory Rush, Thunder Clap, Sunder Armor, Demoralizing Shout). Other classes' entries don't show.
- Glow and Self Buffs: a buff starts to glow at 1:30 left or when 5% of its full time is left, whichever is longer (was 2 minutes for food, elixirs and flasks, 15 for Self Buffs). A number of minutes set per buff still overrides it.
- **Split into small add-ons, one job each** (each its own CurseForge project): Neutze's Core (the `NeutzePantry` folder, required by all), Neutze's Pantry (the consumable modules), Glow, Restock, Best Buys, Self Buffs, Repair, Hush and a Suite that installs them all. Your settings stay where they are. If an old folder (NeutzePantry_Alerts, _Repair, _BestBuys, _SelfBuffs) is still installed, the add-on that replaces it stays off and tells you which folder to remove.
- Glow lights spells, items and your own macros on the bar too, not only Neutze macros: Battle Shout as a spell, a whetstone or your own whetstone macro. New: it glows when your main hand has no weapon buff (stone, oil, poison). Each Pantry module can be switched off for Glow.
- Options: four categories. **Neutze's Pantry** keeps food, potions and other consumables; **Neutze's Self Buffs** the sleeping bag, campfire, shout, Victory Rush and tracking buttons; **Neutze's Glow** the button highlights (Alerts: glow, stock borders, shopping list, restock); **Neutze QoL** Companion, Stable, Macros, Hush and Repair.
