local BF = NeutzePantry
-- Translations: the texts this module shows, by their English wording; a language without an entry shows English.
local L = setmetatable({}, { __index = function(_, k) return k end })
if GetLocale() == "deDE" then
  L["Flasks"] = "Fläschchen"
  L["flask"] = "Fläschchen"
  L["Spell Power"] = "Zaubermacht"
  L["Healing"] = "Heilung"
  L["Attack Power"] = "Angriffskraft"
  L["Health"] = "Gesundheit"
  L["Mana"] = "Mana"
  L["Resistance"] = "Widerstand"
  L["Petrification"] = "Versteinerung"
  L["Agility"] = "Beweglichkeit"
  L["Strength"] = "Stärke"
  L["Stamina"] = "Ausdauer"
  L["Intellect"] = "Intelligenz"
end
BF.RegisterSection({ page=L["Flasks"], sortBySpec=true, display=4, kind="flask", title=L["Flasks"], noun=L["flask"], order=30,
  classify = function(name, text, use, deals)
    if BF.has(name, "flask") and use ~= "" and not deals then return use end
  end,
  cats = {
    { key="sp",     macro="NPflSP", label=L["Spell Power"],   words=BF.SP_WORDS },
    { key="heal",   macro="NPflHeal",    label=L["Healing"],       words=BF.HEAL_WORDS },
    { key="ap",     macro="NPflAP",         label=L["Attack Power"],  words={"attack power"} },
    { key="hp",     macro="NPflHP",     label=L["Health"],        words={"maximum health", "max health"} },
    { key="mana",   macro="NPflMana",       label=L["Mana"],          words={"maximum mana", "max mana", "mana every 5", "mana per 5"} },
    { key="res",    macro="NPflResist",     label=L["Resistance"],    words={"resistance"} },
    { key="immune", macro="NPflPetrify",    label=L["Petrification"], words={"immune", "stone"} },
    { key="agi",    macro="NPflAgi",    label=L["Agility"],       words={"agility"} },
    { key="str",    macro="NPflStr",   label=L["Strength"],      words={"strength"} },
    { key="sta",    macro="NPflSta",    label=L["Stamina"],       words={"stamina"} },
    { key="int",    macro="NPflInt",  label=L["Intellect"],     words={"intellect"} },
  }})
