-- Translations. Every text the player sees is looked up here by its English wording; a language without an entry
-- shows the English text. To add a language, copy the deDE block, change the locale code and translate the right side.
local _, ns = ...
local L = setmetatable({}, { __index = function(_, k) return k end })
ns.L = L
local locale = GetLocale()
if locale == "deDE" then
  L["Guild bank first, then my money"] = "Erst die Gildenbank, dann mein Geld"
  L["My money first, then the guild bank"] = "Erst mein Geld, dann die Gildenbank"
  L["Only my money"] = "Nur mein Geld"
  L["Only the guild bank"] = "Nur die Gildenbank"
  L["not repaired: the guild bank didn't pay."] = "nicht repariert: die Gildenbank hat nicht bezahlt."
  L["not repaired."] = "nicht repariert."
  L["repaired for %s from the guild bank."] = "für %s aus der Gildenbank repariert."
  L["repaired for %s."] = "für %s repariert."
  L["not repaired: it costs %s and the guild bank can't pay it."] = "nicht repariert: es kostet %s und die Gildenbank kann es nicht bezahlen."
  L["not repaired: it costs %s and you can't pay it."] = "nicht repariert: es kostet %s und du kannst es nicht bezahlen."
  L["Repair"] = "Reparieren"
  L["Repair: fix your gear at the vendor"] = "Reparieren: Ausrüstung beim Händler reparieren"
  L["Repair automatically when I open a vendor that can repair (hold Shift to skip)"] = "Automatisch reparieren, wenn ich einen Händler öffne, der reparieren kann (Umschalt halten zum Überspringen)"
  L["Say in chat what it cost"] = "Im Chat sagen, was es gekostet hat"
  L["Who pays:"] = "Wer bezahlt:"
  L["This client has no guild bank repairs, so your own money pays."] = "Dieser Client kennt keine Reparaturen aus der Gildenbank, also bezahlt dein eigenes Geld."
  L["The guild bank pays only if your guild rank allows repairs and today's limit covers the whole bill."] = "Die Gildenbank bezahlt nur, wenn dein Gildenrang Reparaturen erlaubt und das heutige Limit die ganze Rechnung deckt."
end
