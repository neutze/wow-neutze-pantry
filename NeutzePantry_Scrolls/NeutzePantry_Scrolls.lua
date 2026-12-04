-- Scrolls: Scroll of Agility/Strength/Stamina/Intellect/Spirit/Protection, highest rank first.
local BF = NeutzePantry
-- Translations: the texts this module shows, by their English wording; a language without an entry shows English.
local L = setmetatable({}, { __index = function(_, k) return k end })
if GetLocale() == "deDE" then
  L["Scrolls"] = "Rollen"
  L["scroll"] = "Rolle"
  L["Agility"] = "Beweglichkeit"
  L["Strength"] = "Stärke"
  L["Stamina"] = "Ausdauer"
  L["Intellect"] = "Intelligenz"
  L["Spirit"] = "Willenskraft"
  L["Protection (armor)"] = "Schutz (Rüstung)"
end
BF.RegisterSection({ page=L["Scrolls"], sortBySpec=true, display=3.5, kind="scroll", title=L["Scrolls"], noun=L["scroll"], order=45,
  classify = function(name, text, use, deals)
    if BF.has(name, "scroll of") and use ~= "" and not deals then return use end
  end,
  body = function(c, best)
    local b = best[c.key]
    return b and ("#showtooltip\n/use [@player] item:" .. b.id)
  end,
  cats = {
    { key="agi",   macro="NPscAgi",   label=L["Agility"],          words={"agility"} },
    { key="str",   macro="NPscStr",  label=L["Strength"],         words={"strength"} },
    { key="sta",   macro="NPscSta",   label=L["Stamina"],          words={"stamina"} },
    { key="int",   macro="NPscInt", label=L["Intellect"],        words={"intellect"} },
    { key="spi",   macro="NPscSpi",    label=L["Spirit"],           words={"spirit"} },
    { key="armor", macro="NPscArmor",     label=L["Protection (armor)"], words={"armor"} },
  }})
