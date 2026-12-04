-- Translations. Every text the player sees is looked up here by its English wording; a language without an entry
-- shows the English text. To add a language, copy the deDE block, change the locale code and translate the right side.
-- Spell names are not here: they come from the game in its own language (by spell ID).
local _, ns = ...
local L = setmetatable({}, { __index = function(_, k) return k end })
ns.L = L

local locale = GetLocale()
if locale == "deDE" then
  L["Campfire"] = "Lagerfeuer" -- dynamic: a buff's label
  L["%s runs out in %d:%02d"] = "%s läuft in %d:%02d ab"
  L["%s is gone"] = "%s ist weg"
  L["Tracking"] = "Aufspüren"
  L["Weapon enchant"] = "Waffenverzauberung"
  L["Totems (castsequence macro)"] = "Totems (castsequence-Makro)"
  L["your General macro tab is full."] = "dein Reiter für allgemeine Makros ist voll."
  L["Self Buffs"] = "Selbstbuffs"
  L["Self Buffs: sleeping bag, class buffs and tracking"] = "Selbstbuffs: Schlafsack, Klassenbuffs und Aufspüren"
  L["Put the spell or item on a bar yourself, or click a button to get a macro for it (General tab)."] =
    "Leg den Zauber oder Gegenstand selbst auf eine Leiste oder klick auf einen Knopf, um ein Makro dafür zu bekommen (Reiter Allgemein)."
  L["It glows golden when the buff is missing or has less than the minutes you set (0 = at 1:30 left or 5% of the buff's time, whichever is longer). Only what fits this character is listed."] =
    "Er leuchtet golden, wenn der Buff fehlt oder weniger als die eingestellten Minuten übrig hat (0 = bei 1:30 Rest oder 5 % der Buffdauer, je nachdem, was länger ist). Es steht nur da, was zu diesem Charakter passt."
  L["Enable Neutze's Glow for the golden glow."] = "Aktiviere Neutze's Glow für das goldene Leuchten."
  L["glow when no tracking is on"] = "leuchten, wenn kein Aufspüren an ist"
  L["glow when it can be used (warriors)"] = "leuchten, wenn benutzbar (Krieger)"
  L["glow under"] = "leuchten unter"
  L["(dwarves)"] = "(Zwerge)"
  L["minutes"] = "Minuten"
  L["(0 = %d sec)"] = "(0 = %d Sek.)"
  L["remind me (how: Glow page)"] = "erinnern (wie: Seite Leuchten)"
  L["only in combat or with an enemy targeted"] = "nur im Kampf oder mit einem Gegner im Ziel"
  L["Aspect"] = "Aspekt" -- dynamic
  L["Lightning Shield"] = "Blitzschlagschild" -- dynamic
  L["Fortitude"] = "Seelenstärke" -- dynamic
  L["Mage armor"] = "Magierrüstung" -- dynamic
  L["Arcane Intellect"] = "Arkane Intelligenz" -- dynamic
  L["Demon Skin / Armor"] = "Dämonenhaut / Dämonenrüstung" -- dynamic
  L["Mark of the Wild"] = "Mal der Wildnis" -- dynamic
  L["Blessing"] = "Segen" -- dynamic
  L["Paladin aura"] = "Paladinaura" -- dynamic
end
