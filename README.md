<img src="art/logo-400.png" width="128" align="right" alt="Neutze's logo">

# wow-neutze-pantry

Small add-ons for World of Warcraft: Forever, one job each and one repository each, so you install only what you need. This repository is **Neutze's Pantry**, the consumable modules. All of them need **Neutze's Core** (folder `NeutzePantry`; the CurseForge app installs it with them). Copy the folders into `World of Warcraft/_forever_/Interface/AddOns/`.

| Add-on | Repository | Its one job |
|---|---|---|
| **Neutze's Core** | [wow-neutze-core](https://github.com/neutze/wow-neutze-core) | Shared base (folder `NeutzePantry`): options window, saved settings, bag scan, stock counts. Required by all. |
| **Neutze's Pantry** | this one | Macro buttons that always use the best consumable in your bags (below). |
| **Neutze's Glow** | [wow-neutze-glow](https://github.com/neutze/wow-neutze-glow) | Lights up buttons when a buff runs out, a spell is ready or a consumable runs low. |
| **Neutze's Restock** | [wow-neutze-restock](https://github.com/neutze/wow-neutze-restock) | Buys drinks, food, ammunition and pet food at vendors; shopping list. |
| **Neutze's Best Buys** | [wow-neutze-bestbuys](https://github.com/neutze/wow-neutze-bestbuys) | The best and cheapest item for every Pantry macro, with prices; shop for any of your characters. |
| **Neutze's Self Buffs** | [wow-neutze-selfbuffs](https://github.com/neutze/wow-neutze-selfbuffs) | Sleeping bag, campfire, shouts, tracking, shaman weapon enchants and totems. |
| **Neutze's Debuffs** | [wow-neutze-debuffs](https://github.com/neutze/wow-neutze-debuffs) | Warriors: Thunder Clap, Sunder Armor and Demoralizing Shout on your target. |
| **Neutze's Cooldowns** | [wow-neutze-cooldowns](https://github.com/neutze/wow-neutze-cooldowns) | Class cooldowns and racials glow when ready. |
| **Neutze's Repair** | [wow-neutze-repair](https://github.com/neutze/wow-neutze-repair) | Auto repair at vendors, from your money or the guild bank. |
| **Neutze's Junk** | [wow-neutze-junk](https://github.com/neutze/wow-neutze-junk) | Sells grey items (and plain food and drink if you like); keeps a bag slot free. |
| **Neutze's Hush** | [wow-neutze-hush](https://github.com/neutze/wow-neutze-hush) | Hides red error messages that only repeat what you know. |
| **Neutze's Cursor Fix** | [wow-neutze-cursorfix](https://github.com/neutze/wow-neutze-cursorfix) | Brings back a stuck or vanished mouse cursor. |
| **Neutze's Suite** | [wow-neutze-suite](https://github.com/neutze/wow-neutze-suite) | Installs all of them in one go. |

## Neutze's Pantry

One macro button per job, always using the **best item in your bags**. Built for World of Warcraft: Forever.

Type `/np` (or `/pantry`, `/neutze`) and pick your spec. Each enabled module has its own page under Neutze's in the options: click a button there to create its macro, then drop it on your bar. When you carry better items, the macro updates itself (out of combat). Every macro uses the empty "?" icon, so the button shows the item it will use.

| Add-on | What you get |
|---|---|
| **Neutze's Basics** | Buffet-style buttons: NPbaHP (food out of combat; healthstone, then health potion in combat; Hearthstone if no food), NPbaMP (drink; mana gem, then mana potion), food only, drink only, potions, healthstone, mana gem, bandage. |
| **Neutze's Well Fed** | Buff food per stat (NPwfSta, NPwfAgi, ...), Mana/Health Regen, Hit, Crit, Fire Breath (Dragonbreath Chili), Speed, Armor; NPwfBest ("Best for my spec": the best food for your class and spec) and NPwfFish. Pick your class spec in `/np` (right under the Basics) (e.g. Shaman: Elemental / Enhancement / Restoration): food, elixir, flask and potion buttons are then sorted best-first for that spec, and "Best for my spec" eats the right food. When a stat runs out it falls back to your other Well Fed food, lowest leftover first, following that per-character priority. |
| **Neutze's Elixirs** | Elixirs per stat: NPelAgi, NPelFire, NPelHP, ... |
| **Neutze's Flasks** | Flasks per stat: NPflHP, NPflSP, NPflMana, ... |
| **Neutze's Battle Potions** | Short combat potions: NPpoRage, NPpoFree, NPpoSpeed, ... |
| **Neutze's Dynamite** | Engineering explosives: NPexDyn, NPexStun (stun bombs), NPexBomb — highest tier first. |
| **Neutze's Alchemy Bombs** | Your strongest alchemy damage item. |
| **Neutze's Protection Potions** | Fire, Frost, Nature, Shadow, Arcane and Holy Protection, Greater first. |
| **Neutze's Scrolls** | Scroll of Agility, Strength, Stamina, Intellect, Spirit and Protection, sorted for your spec. |
| **Neutze's Juju & Zanza** | Juju, Zanza, the Blasted Lands buffs (R.O.I.D.S., Scorpok, ...) and Winterfall Firewater per stat, sorted for your spec. |
| **Neutze's Runes** | Demonic Rune / Dark Rune. |
| **Neutze's Weapon Buffs** | Sharpening stones, weightstones, wizard and mana oils, rogue poisons. Left-click puts it on the main hand, right-click on the off hand. **Auto** picks by spec and weapon: casters get wizard oil (healers mana oil), everyone else a weightstone on maces and staves and a sharpening stone on edged weapons. |
| **Neutze's Ammunition** | Loads your best arrows (bow, crossbow) or bullets (gun). |
| **Neutze's Pet Food** | Hunters: Feed Pet with the right food for your pet's diet (or a food you pick); with Neutze's Restock the vendor keeps N stacks of it. Reminds you when your pet is not happy. |

**Macro names** all start with NP and a two-letter module code, so they sort by module in your General tab: ba Basics, wf Well Fed, el Elixirs, fl Flasks, po Battle Potions, pr Protection, sc Scrolls, ju Juju & Zanza, ru Runes, wb Weapon Buffs, am Ammunition, pf Pet Food, ex Explosives, al Alchemy (Companion: NPcoPet, Stable: NPstMount). Macros from before v0.0.2 (PantryHP, AutoAP, ElixirAgility, ...) are renamed automatically the first time you log in, and they stay on your bars.

Download the one release zip and turn modules on or off in the AddOns list. `/np list` prints what every macro would use.
Respects Buffet's ignore list if you also run Buffet, but doesn't need it.

Items are recognised from their tooltip text (English client), so new Forever recipes work without an item list.

![The /np panel: basics, Well Fed food and the spec dropdown](screenshots/pantry-panel.png)

![Flasks, combat potions, explosives and alchemy items](screenshots/potions-explosives.png)

## More from Neutze's
These need Neutze's Core installed; their options pages sit under Neutze's.

- [Neutze's Companion](https://github.com/neutze/wow-neutze-companion): one pet per character, always out. Its field also shows at the bottom of `/np`.
- [Neutze's Stable](https://github.com/neutze/wow-neutze-stable): one mount per character, on a Mount macro. Its field also shows at the bottom of `/np`.

## Install
With the CurseForge app: search for **Neutze's** and install it for World of Warcraft: Forever.

By hand: download the zips you want from [Releases](https://github.com/neutze/wow-neutze-pantry/releases) (always Neutze's Core too) and put their folders into `World of Warcraft/_forever_/Interface/AddOns/`. Turn off the Pantry modules you don't want in the AddOns list.

## Known limits
- English game client only: items are recognised by their tooltip text.
- No ignore list of its own yet; if Buffet is installed, its ignored items are skipped.
- Macros are only changed out of combat.

Bugs and ideas: [GitHub issues](https://github.com/neutze/wow-neutze-pantry/issues).

## Feedback and wishes

Feedback, ideas and wishes are very welcome. Leave a comment on the add-on's CurseForge page or open an issue on GitHub; every one is read and helps make the next version better.

## License
MIT
