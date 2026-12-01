local BF = NeutzePantry
-- Translations: the texts this module shows, by their English wording; a language without an entry shows English.
local L = setmetatable({}, { __index = function(_, k) return k end })
if GetLocale() == "deDE" then
  L["Battle Potions"] = "Kampftränke"
  L["Combat potions (short buffs)"] = "Kampftränke (kurze Buffs)"
  L["combat potion"] = "Kampftrank"
  L["Best for my class"] = "Am besten für meine Klasse"
  L["Drinks the best battle potion you carry for your class: warriors Rage, then Strength, Attack Power, Haste, Agility, Free Action, Armor; rogues and hunters Agility first; casters Spell Power."] = "Trinkt den besten Kampftrank, den du für deine Klasse dabeihast: Krieger Wut, dann Stärke, Angriffskraft, Tempo, Beweglichkeit, Freie Aktion, Rüstung; Schurken und Jäger zuerst Beweglichkeit; Zauberwirker Zaubermacht."
  L["Rage"] = "Wut"
  L["Free Action"] = "Freie Aktion"
  L["Invulnerability"] = "Unverwundbarkeit"
  L["Speed"] = "Tempo"
  L["Haste"] = "Tempo"
  L["Spell Power"] = "Zaubermacht"
  L["Attack Power"] = "Angriffskraft"
  L["Agility"] = "Beweglichkeit"
  L["Strength"] = "Stärke"
  L["Armor"] = "Rüstung"
  L["Absorb"] = "Absorption"
end
local MAX_SECONDS = 120   -- "combat" potion = buff of 2 minutes or less (e.g. 30 sec)

-- Which battle potion is best for your class, in order. Classes not listed go by the stats of
-- their spec, then Haste and Free Action. Best Buys uses the same order.
local ORDER = {
  WARRIOR = { "rage", "str", "ap", "haste", "agi", "free", "armor" },
  ROGUE   = { "agi", "haste", "ap", "str", "free", "speed" },
  HUNTER  = { "agi", "ap", "haste", "free" },
  MAGE    = { "sp", "haste", "free" },
  WARLOCK = { "sp", "haste", "free" },
  PRIEST  = { "sp", "haste", "free" },
}
local POTION_KEYS = { rage = true, free = true, invul = true, speed = true, haste = true, sp = true, ap = true, agi = true,
                      str = true, armor = true, absorb = true }
function BF.PotionOrder(class)              -- class: another character's (Best Buys shopping for it); default yours
  class = class or select(2, UnitClass("player"))
  if ORDER[class] then return ORDER[class] end
  local out = {}
  for i, k in ipairs(BF.Priority()) do if i <= 5 and POTION_KEYS[k] then out[#out + 1] = k end end
  out[#out + 1] = "haste"; out[#out + 1] = "free"
  return out
end
local function use(id) return "#showtooltip\n/use item:" .. id end
BF.RegisterSection({ page=L["Battle Potions"], sortBySpec=true, display=5, kind="potion", title=L["Combat potions (short buffs)"], noun=L["combat potion"], order=50,
  classify = function(name, text, use, deals)
    if BF.has(name, "potion", "draught") and use ~= "" then
      local sec = tonumber(use:match("(%d+) sec"))
      if sec and sec <= MAX_SECONDS then return use end
    end
  end,
  body = function(c, best)
    if c.key == "any" then
      for _, k in ipairs(BF.PotionOrder()) do if best[k] then return use(best[k].id) end end
      return nil
    end
    return best[c.key] and use(best[c.key].id) or nil
  end,
  cats = {
    { key="any",    macro="NPpoBest", label=L["Best for my class"], tip=L["Drinks the best battle potion you carry for your class: warriors Rage, then Strength, Attack Power, Haste, Agility, Free Action, Armor; rogues and hunters Agility first; casters Spell Power."], words={} },
    { key="rage",   macro="NPpoRage",       label=L["Rage"],            words={"rage"} },
    { key="free",   macro="NPpoFree", label=L["Free Action"],     words={"movement impairing", "stun and movement", "immune to stun"} },
    { key="invul",  macro="NPpoInvul",     label=L["Invulnerability"], words={"immune to physical", "invulnerab"} },
    { key="speed",  macro="NPpoSpeed",      label=L["Speed"],           words={"run speed", "movement speed"} },
    { key="haste",  macro="NPpoHaste",      label=L["Haste"],           words={"haste", "attack speed", "casting speed"} },
    { key="sp",     macro="NPpoSP", label=L["Spell Power"],     words=BF.SP_WORDS },
    { key="ap",     macro="NPpoAP",         label=L["Attack Power"],    words={"attack power"} },
    { key="agi",    macro="NPpoAgi",    label=L["Agility"],         words={"agility"} },
    { key="str",    macro="NPpoStr",   label=L["Strength"],        words={"strength"} },
    { key="armor",  macro="NPpoArmor",      label=L["Armor"],           words={"armor"} },
    { key="absorb", macro="NPpoAbsorb",     label=L["Absorb"],          words={"absorb"} },
  }})
