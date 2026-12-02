-- Translations. Every text the player sees is looked up here by its English wording; a language without an entry
-- shows the English text. To add a language, copy the deDE block, change the locale code and translate the right side.
-- Spell names are not here: they come from the game in its own language (by spell ID).
local _, ns = ...
local L = setmetatable({}, { __index = function(_, k) return k end })
ns.L = L

local locale = GetLocale()
if locale == "deDE" then
  L["In combat or with an enemy targeted"] = "Im Kampf oder mit einem Gegner im Ziel"
  L["Only in combat"] = "Nur im Kampf"
  L["Always"] = "Immer"
  L["Cooldowns"] = "Abklingzeiten"
  L["Cooldowns: glow when ready"] = "Abklingzeiten: leuchten, wenn bereit"
  L["Your class cooldowns and your race's abilities glow golden on your bar when they are ready (as set below). Interrupts (Pummel, Shield Bash, Earth Shock) only while your target casts. Switch single spells on or off on the Glow page, under Race and Class. /np cooldowns shows what the game says about each. They glow:"] =
    "Die Abklingzeiten deiner Klasse und die Fähigkeiten deines Volkes leuchten golden auf deiner Leiste, wenn sie bereit sind (wie unten eingestellt). Unterbrechungen (Zuschlagen, Schildhieb, Erdschock) nur, solange dein Ziel zaubert. Einzelne Zauber schaltest du auf der Seite Leuchten unter Volk und Klasse an oder aus. /np cooldowns zeigt, was das Spiel zu jedem sagt. Sie leuchten:"
  L["Race abilities (Shadowmeld, Stoneform ...) glow always when ready"] = "Volksfähigkeiten (Schattenmimik, Steingestalt ...) leuchten immer, wenn bereit"
  L["For this character (only the ones you have learned glow): %s."] = "Für diesen Charakter (nur erlernte leuchten): %s."
end
