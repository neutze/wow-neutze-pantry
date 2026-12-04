# Changelog

## Unreleased
- New: a setup window asks once (account-wide) what your standard is; /np setup opens it again.
- New: its own icon in the AddOns list and next to its page in the options, in the same style as the other Neutze add-ons.

## v0.2.0 — 2026-12-01
- New: menus, buttons and chat messages in German on a German client; every other language shows English. The texts sit in `Locales.lua`, so another language is one more block there.
- New: spells are found by spell ID, so they work in every language; `/np cooldowns` marks in red any ID whose name differs from the expected spell.
- New: every class. Rogues: Adrenaline Rush, Blade Flurry, Cold Blood, Preparation, Evasion, Kick while your target casts, Riposte when usable. Mages: Arcane Power, Presence of Mind, Combustion, Cold Snap, Evocation, Counterspell. Priests: Power Infusion, Inner Focus, Desperate Prayer, Silence. Warlocks: Amplify Curse, Fel Domination. Druids: Innervate, Nature's Swiftness, Barkskin, Frenzied Regeneration, Bash. Paladins: Divine Favor, Lay on Hands, Holy Shield, Repentance, Hammer of Justice, Hammer of Wrath when usable. Escapes and crowd control (Sprint, Vanish, Ice Block, Divine Shield, ...) have their boxes off by default. Tested in the game on Warrior, Hunter and Shaman only so far; please report anything odd on the other classes.
- Fixed: code comments cleaned up; nothing changes in the game.

## v0.1.0 — 2026-11-30
- For WoW Forever only: the TOC lists Interface 16001 (Classic Era's 11509 is gone).
- Race abilities follow the same "when" setting as class cooldowns (a switch lets them glow always).
- Aimed Shot and Stormstrike are off by default (they are part of the rotation, not a cooldown); switch them on under Class on the Glow page.
- Every Neutze add-on now sits in one group and one category (**Neutze's**) in the AddOns list.
- First release as its own add-on (before, part of the Neutze's Pantry download).
- Cooldowns: hunters (Rapid Fire, Bestial Wrath, Intimidation, Aimed Shot, Scatter Shot, Deterrence; Feign Death and Disengage off by default; Mongoose Bite and Counterattack whenever usable) and shamans (Elemental Mastery, Nature's Swiftness, Stormstrike, Mana Tide Totem; Grounding Totem off by default; Earth Shock while your target casts).
- New add-on **Neutze's Cooldowns** (needs Glow): your class cooldowns and your race's ability glow golden when ready. Warriors: Bloodrage, Berserker Rage, Death Wish, Recklessness, Sweeping Strikes, Shield Wall, Retaliation, Last Stand (Shield Block, Intimidating and Challenging Shout off by default), Pummel and Shield Bash while your target casts, Overpower, Revenge and Execute whenever usable. Races: Shadowmeld and Elune's Light, Stoneform, Escape Artist, Perception, Blood Fury, Will of the Forsaken, War Stomp, Berserking. By default class cooldowns glow only in combat or with an enemy targeted; race abilities whenever ready. `/np cooldowns` shows what the game says about each spell.
