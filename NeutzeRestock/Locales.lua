-- Translations. Every text the player sees is looked up here by its English wording; a language without an entry
-- shows the English text. To add a language, copy the deDE block, change the locale code and translate the right side.
local _, ns = ...
local L = setmetatable({}, { __index = function(_, k) return k end })
ns.L = L
local locale = GetLocale()
if locale == "deDE" then
  L["Drinks"] = "Getränke"
  L["Food (plain)"] = "Essen (einfach)"
  L["Ammunition"] = "Munition"
  L["bags full, no %s bought."] = "Taschen voll, nichts gekauft (%s)."
  L["spending limit reached, no %s bought."] = "Ausgabenlimit erreicht, kein %s gekauft."
  L["not enough money for %s."] = "nicht genug Geld für %s."
  L["buying %d x %s."] = "kaufe %d x %s."
  L["spent %s."] = "%s ausgegeben."
  L["this vendor sells %s (you have %d of %d)."] = "dieser Händler verkauft %s (du hast %d von %d)."
  L["%s (%d left)."] = "%s (noch %d)."
  L["ammunition low"] = "Munition knapp"
  L["Auctionator is not installed."] = "Auctionator ist nicht installiert."
  L["nothing to buy, so no Auctionator list."] = "nichts zu kaufen, also keine Auctionator-Liste."
  L["Auctionator list \"%s\" updated (%d items)."] = "Auctionator-Liste \"%s\" aktualisiert (%d Gegenstände)."
  L["Auctionator said: %s"] = "Auctionator meldet: %s"
  L["install Neutze's Pantry for a shopping list."] = "installiere Neutze's Pantry für eine Einkaufsliste."
  L["nothing to buy, everything is above its target."] = "nichts zu kaufen, alles liegt über dem Ziel."
  L["shopping list:"] = "Einkaufsliste:"
  L["Restock"] = "Nachkaufen"
  L["Restock: vendor buying and shopping list"] = "Nachkaufen: beim Händler kaufen und Einkaufsliste"
  L["At a vendor, keep this many stacks of the best one you can use (hold Shift when you open the vendor to skip):"] = "Beim Händler so viele Stapel vom Besten, das du benutzen kannst, vorrätig halten (Umschalt beim Öffnen des Händlers halten zum Überspringen):"
  L["Shopping list: keep at least this many of each Pantry macro (0 = not on the list):"] = "Einkaufsliste: von jedem Pantry-Makro mindestens so viele behalten (0 = nicht auf der Liste):"
  L["Say in chat when a vendor sells something on the list"] = "Im Chat sagen, wenn ein Händler etwas von der Liste verkauft"
  L["Warn when ammunition is low (hunters)"] = "Warnen, wenn die Munition knapp wird (Jäger)"
  L["Update Auctionator's \"Neutze's Pantry\" list when the auction house opens"] = "Die Auctionator-Liste \"Neutze's Pantry\" aktualisieren, wenn das Auktionshaus öffnet"
  L["Send to Auctionator"] = "An Auctionator senden"
  L["Spend at most this much gold per vendor visit (0 = no limit):"] = "Höchstens so viel Gold pro Händlerbesuch ausgeben (0 = kein Limit):"
  L["Shopping list now (also /np shop; /np shop ah sends it to Auctionator):"] = "Einkaufsliste jetzt (auch /np shop; /np shop ah schickt sie an Auctionator):"
  L["Nothing to buy."] = "Nichts zu kaufen."
  L["Install Neutze's Pantry for a shopping list."] = "Installiere Neutze's Pantry für eine Einkaufsliste."
end
