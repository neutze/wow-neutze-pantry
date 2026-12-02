-- Translations. Every text the player sees is looked up here by its English wording; a language without an entry
-- shows the English text. To add a language, copy the deDE block, change the locale code and translate the right side.
-- "Elixir" and "Flask" are also the words a buff's name starts with in that language ("Elixier der ...").
local _, ns = ...
local L = setmetatable({}, { __index = function(_, k) return k end })
ns.L = L

local locale = GetLocale()
if locale == "deDE" then
  L["Well Fed"] = "Satt"
  L["Elixir"] = "Elixier"
  L["Flask"] = "Fläschchen"
  L["Weapon buff"] = "Waffenbuff"
  L["%s runs out in %d:%02d."] = "%s läuft in %d:%02d ab."
  L["%s is missing."] = "%s fehlt."
  L["%s runs out soon"] = "%s läuft bald ab"
  L["%s is missing"] = "%s fehlt"
  L["Glow"] = "Leuchten"
  L["Glow: buffs, ready spells and stock"] = "Leuchten: Buffs, bereite Zauber und Vorrat"
  L["Nothing to light up yet: install Neutze's Pantry (food, elixirs, weapon buffs, ...) or Neutze's Self Buffs."] =
    "Noch nichts zum Leuchten: installiere Neutze's Pantry (Essen, Elixiere, Waffenbuffs, ...) oder Neutze's Self Buffs."
  L["Glow golden (and a chat line out of combat) when one is missing or has less than (0 = 1:30 or 5% of its time)"] =
    "Golden leuchten (und eine Chatzeile außerhalb des Kampfes), wenn einer fehlt oder weniger hat als (0 = 1:30 oder 5 % seiner Dauer)"
  L["minutes left:"] = "Minuten übrig:"
  L["Pantry"] = "Vorräte"
  L["General"] = "Allgemein"
  L["Race"] = "Volk"
  L["Class"] = "Klasse"
  L["Reminders (here and on the Self Buffs page) reach you by:"] = "Erinnerungen (hier und auf der Seite Selbstbuffs) erreichen dich per:"
  L["Chat message"] = "Chatnachricht"
  L["On screen"] = "Auf dem Bildschirm"
  L["Sound"] = "Ton"
  L["Also in cities and inns"] = "Auch in Städten und Gasthäusern"
  L["Chat line when you use your last one or run out"] = "Chatzeile, wenn du den letzten benutzt oder keiner mehr da ist"
  L["Show how many are left on the button (with the stock border)"] = "Anzeigen, wie viele noch übrig sind (mit dem Vorratsrahmen)"
  L["... but only a 0 when none is left"] = "... aber nur eine 0, wenn keiner mehr da ist"
  L["Show the game's own item count on Pantry macro buttons"] = "Die Anzahl des Spiels auf den Pantry-Makroknöpfen anzeigen"
  L["Orange border when running low (below \"keep at least\"; red when none is left stays)"] =
    "Orangefarbener Rahmen, wenn es knapp wird (unter \"mindestens behalten\"; rot, wenn nichts mehr da ist, bleibt)"
  L["Light up these Pantry modules at all (buff glow and stock border):"] = "Diese Pantry-Module überhaupt hervorheben (Buffleuchten und Vorratsrahmen):"
  L["Keep at least (0 = no border). Below it the button gets a steady border (and the count, if on above): orange low, red empty or main item gone:"] =
    "Mindestens behalten (0 = kein Rahmen). Darunter bekommt der Knopf einen festen Rahmen (und die Anzahl, wenn oben an): orange knapp, rot leer oder Hauptgegenstand weg:"
  L["Works on Neutze macros and on spells, items and your own macros on the Blizzard bars, Bartender4, Dominos and ElvUI (and other bars built on LibActionButton)."] =
    "Wirkt auf Neutze-Makros und auf Zauber, Gegenstände und eigene Makros auf den Blizzard-Leisten, Bartender4, Dominos und ElvUI (und anderen Leisten auf Basis von LibActionButton)."
  L["Also ElvUI and other bars built on LibActionButton"] = "Auch ElvUI und andere Leisten auf Basis von LibActionButton"
end
