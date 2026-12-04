-- Translations. Every text the player sees is looked up here by its English wording; a language without an entry
-- shows the English text. To add a language, copy the deDE block, change the locale code and translate the right side.
local _, ns = ...
local L = setmetatable({}, { __index = function(_, k) return k end })
ns.L = L
local locale = GetLocale()
if locale == "deDE" then
  L["Ticked messages are hidden, and stay silent too. Errors that aren't listed always show. Type /hush last right after an error to hide (or show) exactly that one."] = "Angehakte Meldungen werden ausgeblendet und bleiben auch stumm. Fehler, die nicht in der Liste stehen, erscheinen immer. Tippe /hush last direkt nach einem Fehler, um genau diesen auszublenden (oder wieder zu zeigen)."
  L["Hide the ticked error messages"] = "Die angehakten Fehlermeldungen ausblenden"
  L["Mute the error voice for every error (game setting \"Error speech\")"] = "Die Fehlerstimme bei jedem Fehler stumm schalten (Spieleinstellung \"Fehlersprache\")"
  L["Hidden errors are always silent. This also silences the ones that still show."] = "Ausgeblendete Fehler sind immer stumm. Das hier macht auch die stumm, die noch erscheinen."
  L["Hidden with /hush last"] = "Mit /hush last ausgeblendet"
  L["None yet."] = "Noch keine."
  L["hiding the ticked error messages."] = "blende die angehakten Fehlermeldungen aus."
  L["off: every error message shows."] = "aus: jede Fehlermeldung erscheint."
  L["no error message yet this session."] = "in dieser Sitzung noch keine Fehlermeldung."
  L["\"%s\" is now hidden."] = "\"%s\" ist jetzt ausgeblendet."
  L["\"%s\" is now shown."] = "\"%s\" wird jetzt gezeigt."
  L["hidden this session (above)."] = "in dieser Sitzung ausgeblendet (oben)."
  L["nothing hidden yet this session."] = "in dieser Sitzung noch nichts ausgeblendet."
  L["back to the default list."] = "zurück zur Standardliste."
  L["/hush (options)  /hush on|off  /hush last (hide or show the last error)  /hush stats  /hush reset"] = "/hush (Optionen)  /hush on|off  /hush last (letzten Fehler aus- oder einblenden)  /hush stats  /hush reset"
  L["Resources"] = "Ressourcen" -- dynamic
  L["Cooldowns and casting"] = "Abklingzeiten und Zaubern" -- dynamic
  L["Range and position"] = "Reichweite und Position" -- dynamic
  L["Targets"] = "Ziele" -- dynamic
  L["Stances and forms"] = "Haltungen und Gestalten" -- dynamic
  L["Worth reading (shown by default)"] = "Lesenswert (standardmäßig gezeigt)" -- dynamic
end
