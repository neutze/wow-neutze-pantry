local BF = NeutzePantry
-- Translations: the texts this module shows, by their English wording; a language without an entry shows English.
local L = setmetatable({}, { __index = function(_, k) return k end })
if GetLocale() == "deDE" then
  L["Elixirs"] = "Elixiere"
  L["elixir"] = "Elixier"
  L["Fire Power"] = "Feuermacht"
  L["Frost Power"] = "Frostmacht"
  L["Shadow Power"] = "Schattenmacht"
  L["Healing"] = "Heilung"
  L["Spell Power"] = "Zaubermacht"
  L["Attack Power"] = "Angriffskraft"
  L["Agility"] = "Beweglichkeit"
  L["Strength"] = "Stärke"
  L["Health"] = "Gesundheit"
  L["Health Regen"] = "Gesundheitsregeneration"
  L["Mana Regen"] = "Manaregeneration"
  L["Armor"] = "Rüstung"
  L["Intellect"] = "Intelligenz"
  L["Stamina"] = "Ausdauer"
  L["Spirit"] = "Willenskraft"
end
BF.RegisterSection({ page=L["Elixirs"], sortBySpec=true, display=3, kind="elixir", title=L["Elixirs"], noun=L["elixir"], order=40,
  classify = function(name, text, use, deals)
    if BF.has(name, "elixir") and use ~= "" and not deals then return use end
  end,
  cats = {
    { key="fire",   macro="NPelFire",       label=L["Fire Power"],   words={"fire damage", "fire spell"} },
    { key="frost",  macro="NPelFrost",      label=L["Frost Power"],  words={"frost damage", "frost spell"} },
    { key="shadow", macro="NPelShadow",     label=L["Shadow Power"], words={"shadow damage", "shadow spell"} },
    { key="heal",   macro="NPelHeal",    label=L["Healing"],      words=BF.HEAL_WORDS },
    { key="sp",     macro="NPelSP", label=L["Spell Power"],  words=BF.SP_WORDS },
    { key="ap",     macro="NPelAP",         label=L["Attack Power"], words={"attack power"} },
    { key="agi",    macro="NPelAgi",    label=L["Agility"],      words={"agility"} },
    { key="str",    macro="NPelStr",   label=L["Strength"],     words={"strength"} },
    { key="hp",     macro="NPelHP",     label=L["Health"],       words={"maximum health", "max health"} },
    { key="regen",  macro="NPelHP5",      label=L["Health Regen"], words={"health every 5", "health per 5", "health regeneration"} },
    { key="mp5",    macro="NPelMP5",        label=L["Mana Regen"],   words={"mana every 5", "mana per 5"} },
    { key="armor",  macro="NPelArmor",      label=L["Armor"],        words={"armor"} },
    { key="int",    macro="NPelInt",  label=L["Intellect"],    words={"intellect"} },
    { key="sta",    macro="NPelSta",    label=L["Stamina"],      words={"stamina"} },
    { key="spi",    macro="NPelSpi",     label=L["Spirit"],       words={"spirit"} },
  }})
