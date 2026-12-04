-- Translations. Every text the player sees is looked up here by its English wording; a language without an entry
-- shows the English text. To add a language, copy the deDE block, change the locale code and translate the right side.
local _, ns = ...
local L = setmetatable({}, { __index = function(_, k) return k end })
ns.L = L

local locale = GetLocale()
if locale == "deDE" then
  L["Macro updates after combat."] = "Das Makro wird nach dem Kampf aktualisiert."
  L["|cffff5555Character macro tab is full|r - free a slot for the \"NPcoPet\" macro."] =
    "|cffff5555Der Charakter-Makroreiter ist voll|r - mach einen Platz für das Makro \"NPcoPet\" frei."
  L["Macro |cffffd200NPcoPet|r created on the character tab - drag it to your bar."] =
    "Makro |cffffd200NPcoPet|r im Charakterreiter angelegt - zieh es auf deine Leiste."
  L["No companion set for this character."] = "Für diesen Charakter ist kein Begleiter eingestellt."
  L["|cff33ff33Found:|r %s - it will be summoned whenever no pet is out."] =
    "|cff33ff33Gefunden:|r %s - wird immer gerufen, wenn kein Haustier draußen ist."
  L["|cffff5555Not found|r in your pet journal. Check the spelling (the pet's name as shown in the journal)."] =
    "|cffff5555Nicht gefunden|r in deinem Haustierführer. Prüfe die Schreibweise (der Name, wie er im Haustierführer steht)."
  L["Type the companion pet for THIS character. Whenever you have no pet out, it is summoned again (after login, loading screens, landing, dismounting, reviving, eating). A pet you call by hand is left alone."] =
    "Gib das Haustier für DIESEN Charakter ein. Immer wenn kein Haustier draußen ist, wird es wieder gerufen (nach dem Einloggen, Ladebildschirmen, Landen, Absitzen, Wiederbeleben, Essen). Ein Haustier, das du selbst rufst, bleibt unberührt."
  L["Companion for this character:"] = "Begleiter für diesen Charakter:"
  L["Use current pet"] = "Aktuelles Haustier"
  L["Summon a pet first, then click this."] = "Ruf zuerst ein Haustier, dann klick hier."
  L["Put the pet away while stealthed or feigning death"] = "Haustier wegschicken, solange du verstohlen oder totgestellt bist"
  L["So it doesn't give you away."] = "Damit es dich nicht verrät."
  L["Pause in dungeons, raids and battlegrounds"] = "In Dungeons, Schlachtzügen und auf Schlachtfeldern pausieren"
  L["No automatic summoning inside instances."] = "Kein automatisches Rufen in Instanzen."
  L["companion set to %s."] = "Begleiter auf %s gesetzt."
  L["no pet called \"%s\" in your pet journal."] = "kein Haustier namens \"%s\" in deinem Haustierführer."
end
