-- Juju & Zanza: Juju (Winterspring), Zanza (Zul'Gurub), Blasted Lands buffs and Winterfall Firewater.
local BF = NeutzePantry
-- Translations: the texts this module shows, by their English wording; a language without an entry shows English.
local L = setmetatable({}, { __index = function(_, k) return k end })
if GetLocale() == "deDE" then
  L["Juju & Zanza"] = "Juju & Zanza"
  L["Juju, Zanza & Blasted Lands"] = "Juju, Zanza & Verwüstete Lande"
  L["buff item"] = "Buffgegenstand"
  L["Strength"] = "Stärke"
  L["Agility"] = "Beweglichkeit"
  L["Attack Power"] = "Angriffskraft"
  L["Attack Speed"] = "Angriffstempo"
  L["Stamina"] = "Ausdauer"
  L["Intellect"] = "Intelligenz"
  L["Spirit"] = "Willenskraft"
  L["Speed"] = "Tempo"
end
local NAMES = { "juju ", "of zanza", "r.o.i.d.s", "ground scorpok", "lung juice", "cerebral cortex", "gizzard gum", "firewater" }
-- The same items by ID, for clients in other languages: Juju Flurry, Power, Ember, Chill, Guile, Escape, Might;
-- Spirit, Sheen and Swiftness of Zanza; R.O.I.D.S., Lung Juice Cocktail, Ground Scorpok Assay, Cerebral Cortex
-- Compound, Gizzard Gum; Winterfall Firewater.
local IDS = { [12450]=true, [12451]=true, [12455]=true, [12457]=true, [12458]=true, [12459]=true, [12460]=true,
              [20079]=true, [20080]=true, [20081]=true, [8410]=true, [8411]=true, [8412]=true, [8423]=true, [8424]=true,
              [12820]=true }
BF.RegisterSection({ page=L["Juju & Zanza"], sortBySpec=true, display=4.5, kind="juju", title=L["Juju, Zanza & Blasted Lands"], noun=L["buff item"], order=35, multi=true,
  classify = function(name, text, use, deals, id)
    if use ~= "" and not deals and (IDS[id] or BF.has(name, unpack(NAMES))) then return use end
  end,
  body = function(c, best)
    local b = best[c.key]
    return b and ("#showtooltip\n/use [@player] item:" .. b.id)   -- Juju is used on a target: always you
  end,
  cats = {
    { key="str",   macro="NPjuStr",  label=L["Strength"],     words={"strength"} },
    { key="agi",   macro="NPjuAgi",   label=L["Agility"],      words={"agility"} },
    { key="ap",    macro="NPjuAP",        label=L["Attack Power"], words={"attack power"} },
    { key="haste", macro="NPjuHaste",     label=L["Attack Speed"], words={"attack speed"} },
    { key="sta",   macro="NPjuSta",   label=L["Stamina"],      words={"stamina"} },
    { key="int",   macro="NPjuInt", label=L["Intellect"],    words={"intellect"} },
    { key="spi",   macro="NPjuSpi",    label=L["Spirit"],       words={"spirit"} },
    { key="speed", macro="NPjuSpeed",     label=L["Speed"],        words={"movement speed", "run speed"} },
  }})
