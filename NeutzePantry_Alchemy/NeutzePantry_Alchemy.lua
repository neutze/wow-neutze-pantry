local BF = NeutzePantry
-- Translations: the texts this module shows, by their English wording; a language without an entry shows English.
local L = setmetatable({}, { __index = function(_, k) return k end })
if GetLocale() == "deDE" then
  L["Alchemy Bombs"] = "Alchemie-Bomben"
  L["Alchemy damage items"] = "Alchemistische Schadensgegenstände"
  L["alchemy damage item"] = "alchemistischer Schadensgegenstand"
  L["Alchemy Damage"] = "Alchemieschaden"
end
BF.RegisterSection({ page=L["Alchemy Bombs"], display=7, kind="alchdmg", title=L["Alchemy damage items"], noun=L["alchemy damage item"], order=20, useMax=true,
  classify = function(name, text, use, deals)
    if deals and BF.has(name, "flask", "oil of", "alchemist", "vial", "concoction") then return use end
  end,
  cats = {
    { key="dmg", macro="NPalDmg", label=L["Alchemy Damage"], words={"damage"} },
  }})
