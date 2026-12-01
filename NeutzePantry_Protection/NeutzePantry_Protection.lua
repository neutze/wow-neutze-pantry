-- Protection potions: one-hour "absorbs X fire damage" potions, strongest (Greater) first.
local BF = NeutzePantry
-- Translations: the texts this module shows, by their English wording; a language without an entry shows English.
local L = setmetatable({}, { __index = function(_, k) return k end })
if GetLocale() == "deDE" then
  L["Protection Potions"] = "Schutztränke"
  L["Protection potions"] = "Schutztränke"
  L["protection potion"] = "Schutztrank"
  L["Fire"] = "Feuer"
  L["Frost"] = "Frost"
  L["Nature"] = "Natur"
  L["Shadow"] = "Schatten"
  L["Arcane"] = "Arkan"
  L["Holy"] = "Heilig"
end
BF.RegisterSection({ page=L["Protection Potions"], display=5.5, kind="protection", title=L["Protection potions"], noun=L["protection potion"], order=55,
  classify = function(name, text, use, deals)
    if BF.has(name, "protection") and BF.has(name, "potion", "draught") and use:find("absorb", 1, true) then return use end
  end,
  cats = {
    { key="pfire",   macro="NPprFire",   label=L["Fire"],   words={"fire damage"} },
    { key="pfrost",  macro="NPprFrost",  label=L["Frost"],  words={"frost damage"} },
    { key="pnature", macro="NPprNature", label=L["Nature"], words={"nature damage"} },
    { key="pshadow", macro="NPprShadow", label=L["Shadow"], words={"shadow damage"} },
    { key="parcane", macro="NPprArcane", label=L["Arcane"], words={"arcane damage"} },
    { key="pholy",   macro="NPprHoly",   label=L["Holy"],   words={"holy damage"} },
  }})
