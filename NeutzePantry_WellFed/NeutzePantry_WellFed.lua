-- Neutze's Well Fed: buff food per stat, with a fallback.
-- Every stat macro eats your best food for that stat. If you have none, it eats another Well Fed food
-- (Forever: every Well Fed food also gives +5% kill XP): it walks your stat priority and takes the
-- LOWEST food of the first stat you carry, so leftovers get used up and good food is kept.
-- NPwfBest ("Best for my spec"): one button that eats the best food of your top stat. Fishing food is always last.
local BF = NeutzePantry
-- Translations: the texts this module shows, by their English wording; a language without an entry shows English.
local L = setmetatable({}, { __index = function(_, k) return k end })
if GetLocale() == "deDE" then
  L["Best for my spec"] = "Am besten für meine Spezialisierung"
  L["Eats the best food for your class and spec (the Spec dropdown below): your top stat first, then down the list."] = "Isst das beste Essen für deine Klasse und Spezialisierung (das Auswahlmenü unten): zuerst dein wichtigster Wert, dann die Liste hinunter."
  L["Fishing"] = "Angeln"
  L["Attack Power"] = "Angriffskraft"
  L["Healing"] = "Heilung"
  L["Spell Power"] = "Zaubermacht"
  L["Mana Regen"] = "Manaregeneration"
  L["Health Regen"] = "Gesundheitsregeneration"
  L["Hit"] = "Trefferchance"
  L["Crit"] = "Kritisch"
  L["Fire Breath"] = "Feueratem"
  L["Dragonbreath Chili and similar damage-proc food."] = "Drachenodem-Chili und ähnliches Essen, das Schaden auslöst."
  L["Fallback order for this character (the spec at the top sets it; click a stat to move it up). Fishing is always last:"] = "Ersatzreihenfolge für diesen Charakter (die Spezialisierung oben legt sie fest; klick auf einen Wert, um ihn nach oben zu schieben). Angeln ist immer zuletzt:"
  L["Speed"] = "Tempo"
  L["Armor"] = "Rüstung"
  L["Strength"] = "Stärke"
  L["Agility"] = "Beweglichkeit"
  L["Intellect"] = "Intelligenz"
  L["Stamina"] = "Ausdauer"
  L["Spirit"] = "Willenskraft"
  L["Well Fed"] = "Satt"
  L["Well Fed food"] = "Essen mit Satt-Buff"
  L["food"] = "Essen"
end
local FED = {"well fed", "also increase", "nutritious"}

local CATS = {
  { key="any",   macro="NPwfBest",    label=L["Best for my spec"], tip=L["Eats the best food for your class and spec (the Spec dropdown below): your top stat first, then down the list."], words={"pool:never"} },
  { key="fish",  macro="NPwfFish",    label=L["Fishing"],      words={"fishing"} },
  { key="ap",    macro="NPwfAP",         label=L["Attack Power"], words={"attack power"} },
  { key="heal",  macro="NPwfHeal",    label=L["Healing"],      words=BF.HEAL_WORDS },
  { key="sp",    macro="NPwfSP", label=L["Spell Power"],  words=BF.SP_WORDS },
  { key="mp5",   macro="NPwfMP5",        label=L["Mana Regen"],   words={"mana every 5", "mana per 5"} },
  { key="hp5",   macro="NPwfHP5",        label=L["Health Regen"], words={"health every 5", "health per 5"} },
  { key="hit",   macro="NPwfHit",        label=L["Hit"],          words={"hit rating", "chance to hit"} },
  { key="crit",  macro="NPwfCrit",       label=L["Crit"],         words={"critical strike"} },
  { key="breath",macro="NPwfBreath", label=L["Fire Breath"],  tip=L["Dragonbreath Chili and similar damage-proc food."], words={"belch"} },
  { key="speed", macro="NPwfSpeed",      label=L["Speed"],        words={"movement speed", "run speed"} },
  { key="armor", macro="NPwfArmor",      label=L["Armor"],        words={"armor"} },
  { key="str",   macro="NPwfStr",   label=L["Strength"],     words={"strength"} },
  { key="agi",   macro="NPwfAgi",    label=L["Agility"],      words={"agility"} },
  { key="int",   macro="NPwfInt",  label=L["Intellect"],    words={"intellect"} },
  { key="sta",   macro="NPwfSta",    label=L["Stamina"],      words={"stamina"} },
  { key="spi",   macro="NPwfSpi",     label=L["Spirit"],       words={"spirit"} },
}
local LABEL = {}; for _, c in ipairs(CATS) do LABEL[c.key] = c.label end

local ALL = BF.ALL
local Priority = BF.Priority

local function use(id) return "#showtooltip\n/use item:" .. id end

BF.RegisterSection({ page=L["Well Fed"], display=2, kind="food", title=L["Well Fed food"], noun=L["food"], order=60, multi=true, sortBySpec=true,
  classify = function(name, text)
    local pos
    for _, w in ipairs(FED) do local q = text:find(w, 1, true); if q and (not pos or q < pos) then pos = q end end
    return pos and text:sub(pos) or nil
  end,
  body = function(c, best)
    local prio = Priority()
    if c.key == "any" then                                  -- best food of your top stat
      for _, k in ipairs(prio) do if best[k] then return use(best[k].id) end end
      if best.fish then return use(best.fish.id) end
      return nil
    end
    if best[c.key] then return use(best[c.key].id) end      -- the stat you asked for
    for _, k in ipairs(prio) do                             -- fallback: lowest leftover, by priority
      if k ~= c.key and best[k] then return use(best[k].loId) end
    end
    if c.key ~= "fish" and best.fish then return use(best.fish.loId) end
    return nil
  end,
  extraUI = function(parent, anchor)
    local row = {}
    local function refresh()
      for i, k in ipairs(Priority()) do row[i]:SetText(i .. ". " .. LABEL[k]); row[i].key = k end
    end
    local h = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    h:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -10)
    h:SetText(L["Fallback order for this character (the spec at the top sets it; click a stat to move it up). Fishing is always last:"])
    for i = 1, #ALL do
      local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
      b:SetScript("OnClick", function(self)
        local p = Priority()
        for j, k in ipairs(p) do
          if k == self.key and j > 1 then p[j], p[j-1] = p[j-1], p[j]; NeutzePantryCharDB.spec = "Custom"; break end
        end
        BF.Update(); BF.Rebuild()
      end)
      row[i] = b
    end
    -- size every button for the longest possible label, then lay them out
    local longest = ""
    for _, c in ipairs(CATS) do if #c.label > #longest then longest = c.label end end
    for i, b in ipairs(row) do b:SetText("11. " .. longest) end
    local last, rows = BF.LayoutButtons(row, h, -4)
    refresh()
    BF.AddHeight(26 + rows * 25)
    return last
  end,
  cats = CATS })
