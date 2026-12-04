# Changelog

## Unreleased
- New: a setup window asks once (account-wide) what your standard is; /np setup opens it again.
- New: its own icon in the AddOns list and next to its page in the options, in the same style as the other Neutze add-ons.

## v0.2.0 — 2026-12-01
- New: menus, buttons and chat messages in German on a German client; every other language shows English. The texts sit in `Locales.lua`, so another language is one more block there.
- New: buffs, campfire and sleeping bag are found by spell and item ID, so they work in every language; `/np selfbuffs` marks in red any ID whose name differs.
- New: every class's own buffs. Hunters: Aspect (any aspect counts) and Trueshot Aura. Shamans: Lightning or Water Shield. Priests: Inner Fire and Fortitude. Mages: Frost, Ice or Mage Armor and Arcane Intellect. Warlocks: Demon Skin or Armor. Druids: Mark of the Wild and Thorns (off by default). Paladins: a Blessing and an aura. Each has its own box and glows only in combat or with an enemy targeted by default. Tested in the game on Warrior, Hunter and Shaman only so far; please report anything odd on the other classes.
- Fixed: code comments cleaned up; nothing changes in the game.

## v0.1.0 — 2026-11-30
- Skips spell and weapon-buff values the game hides in combat, instead of erroring.
- For WoW Forever only: the TOC lists Interface 16001 (Classic Era's 11509 is gone).
- Quieter for new players: reminders are off until you tick **remind me**; how they reach you is set on the Glow page.
- Per buff: **only in combat or with an enemy targeted** (Battle Shout: on by default).
- The sleeping bag reads its own buff exactly; a campfire's Cozy Fire no longer counts as the bag.
- Every Neutze add-on now sits in one group and one category (**Neutze's**) in the AddOns list.
- First release as its own add-on (before, part of the Neutze's Pantry download).
- Self Buffs, shamans: Rockbiter, Flametongue, Frostbrand or Windfury Weapon glows when your main hand has no enchant or it runs out soon; your /castsequence totem macro glows in combat (or with an enemy targeted) when one of its totems is not down. One box each under Class on the Glow page.
- Self Buffs in combat: the client hides buffs from add-ons during a fight, and the glow used to keep the picture from before the fight, so Battle Shout kept glowing after you recast it. Now it remembers when each buff runs out, restarts the time when you cast it in combat, and follows that until the fight ends.
- Self Buffs: Battle Shout glows and warns at 30 seconds left.
- Glow page: one on/off box per glow, under **General** (Well Fed, Elixir, Flask, Weapon buff, sleeping bag, campfire, tracking) and under your **class** (for warriors: Battle Shout, Victory Rush, Thunder Clap, Sunder Armor, Demoralizing Shout). Other classes' entries don't show.
- Glow and Self Buffs: a buff starts to glow at 1:30 left or when 5% of its full time is left, whichever is longer (was 2 minutes for food, elixirs and flasks, 15 for Self Buffs). A number of minutes set per buff still overrides it.
- Self Buffs warn you when a buff runs low or is gone: a line in the middle of the screen, in chat and a sound (out of combat, at most every 10 minutes; switch per buff).
- **Split into small add-ons, one job each** (each its own CurseForge project): Neutze's Core (the `NeutzePantry` folder, required by all), Neutze's Pantry (the consumable modules), Glow, Restock, Best Buys, Self Buffs, Repair, Hush and a Suite that installs them all. Your settings stay where they are. If an old folder (NeutzePantry_Alerts, _Repair, _BestBuys, _SelfBuffs) is still installed, the add-on that replaces it stays off and tells you which folder to remove.
- Glow lights spells, items and your own macros on the bar too, not only Neutze macros: Battle Shout as a spell, a whetstone or your own whetstone macro. New: it glows when your main hand has no weapon buff (stone, oil, poison). Each Pantry module can be switched off for Glow.
- Self Buffs: a threshold per buff; Battle Shout and the campfire glow when the buff is gone (15 minutes was longer than Battle Shout lasts, so it never stopped glowing). The campfire also works with the Basic Campfire spell. Only buffs that fit your class and race are listed.
- New module **Self Buffs**: macros for the Cozy Sleeping Bag (NPsbBag), the Basic Campfire Kit (NPsbCamp), Battle Shout (NPsbShout) and Find Herbs / Find Minerals / Find Treasure (NPsbHerbs, NPsbMinerals, NPsbTreasure), and Victory Rush (NPsbVictory), which glows whenever it can be used. With Alerts they glow golden when the buff is missing or has under 15 minutes left (set per buff), and the tracking buttons when no tracking is on. Shared by all characters; a character without the bag, spell or race never glows.
- Options: four categories. **Neutze's Pantry** keeps food, potions and other consumables; **Neutze's Self Buffs** the sleeping bag, campfire, shout, Victory Rush and tracking buttons; **Neutze's Glow** the button highlights (Alerts: glow, stock borders, shopping list, restock); **Neutze QoL** Companion, Stable, Macros, Hush and Repair.
