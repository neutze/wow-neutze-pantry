-- Runes: Demonic Rune / Dark Rune (mana for health, shared cooldown), biggest first.
local BF = NeutzePantry
-- Translations: the texts this module shows, by their English wording; a language without an entry shows English.
local L = setmetatable({}, { __index = function(_, k) return k end })
if GetLocale() == "deDE" then
  L["Runes"] = "Runen"
  L["rune"] = "Rune"
  L["Mana"] = "Mana"
  L["Demonic Rune or Dark Rune: restores mana and costs health."] = "Dämonische Rune oder Dunkle Rune: stellt Mana wieder her und kostet Gesundheit."
end
BF.RegisterSection({ page=L["Runes"], display=1.5, kind="rune", title=L["Runes"], noun=L["rune"], order=65, useMax=true,
  classify = function(name, text, use, deals)
    if BF.has(name, "demonic rune", "dark rune") and use ~= "" then return use end
  end,
  cats = {
    { key="rune", macro="NPruMana", label=L["Mana"], tip=L["Demonic Rune or Dark Rune: restores mana and costs health."], words={"mana"} },
  }})
