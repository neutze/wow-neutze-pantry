-- Basics: Buffet-style macros for normal food/drink, potions, healthstone, mana gem and bandage.
local BF = NeutzePantry
-- Translations: the texts this module shows, by their English wording; a language without an entry shows English.
local L = setmetatable({}, { __index = function(_, k) return k end })
if GetLocale() == "deDE" then
  L["Basics"] = "Grundlagen"
  L["Basics: food, drink, potions, stones"] = "Grundlagen: Essen, Trinken, Tränke, Steine"
  L["item"] = "Gegenstand"
  L["Health (auto)"] = "Gesundheit (auto)"
  L["Out of combat: best food. In combat: Healthstone, else best health potion."] = "Außerhalb des Kampfes: bestes Essen. Im Kampf: Gesundheitsstein, sonst bester Heiltrank."
  L["Mana (auto)"] = "Mana (auto)"
  L["Out of combat: best drink. In combat: mana gem, else best mana potion."] = "Außerhalb des Kampfes: bestes Getränk. Im Kampf: Manaedelstein, sonst bester Manatrank."
  L["Food only"] = "Nur Essen"
  L["Drink only"] = "Nur Trinken"
  L["Health potion"] = "Heiltrank"
  L["Mana potion"] = "Manatrank"
  L["Healthstone"] = "Gesundheitsstein"
  L["Mana gem"] = "Manaedelstein"
  L["Bandage"] = "Verband"
end
local CONJURED = 1000000   -- conjured food/water wins over bought food, like Buffet

local function pool(tag, text, conjured)
  return "pool:" .. tag .. " " .. text .. (conjured and (" " .. CONJURED) or "")
end

-- Raw fish is a cooking ingredient, never the food the macro eats, even when you can eat it.
-- Names come in lower case. Pet food still uses it.
local function Ingredient(name)
  return name:find("%f[%a]raw%f[%A]") or BF.has(name, "winter squid", "lightning eel", "darkclaw lobster")
end

-- Icons for the side of an auto macro you have nothing for: Minor Healing / Mana Potion, Tough Hunk of Bread,
-- Refreshing Spring Water (an item you don't carry still shows its icon).
local RANK1_HP, RANK1_MP, BREAD, WATER = 118, 2455, 4540, 159

local function item(best, key) return best[key] and ("item:" .. best[key].id) end
-- A macro can't be changed in combat. When your best potion runs out mid-fight, a second /use line still drinks the
-- other potion you carry (they share one cooldown, so never both). Returns that extra line or "".
local POTS = { hppot = true, mppot = true }
local function backup(best, key, cond)
  local e = POTS[key] and best[key]
  if e and e.loId and e.loId ~= e.id then   -- the second line's "Item is not ready yet" is wiped right away
    return "\n/use " .. (cond and ("[" .. cond .. "] ") or "") .. "item:" .. e.loId .. "\n/run UIErrorsFrame:Clear()"
  end
  return ""
end

BF.RegisterSection({ page=L["Basics"], display=1, kind="basic", title=L["Basics: food, drink, potions, stones"], noun=L["item"], order=70, useMax=true,
  classify = function(name, text, use, deals)
    if use == "" then return nil end
    local conjured = text:find("conjured item", 1, true)
    if BF.has(name, "healthstone") then return pool("stone", use) end
    if BF.has(name, "bandage") or BF.has(text, "first aid") then return pool("bandage", use) end
    if BF.has(name, "mana ") and BF.has(name, "agate", "jade", "citrine", "ruby", "emerald", "gem") then return pool("gem", use) end
    if BF.has(name, "potion", "draught") then
      if use:find("health", 1, true) and use:find("restore", 1, true) then return pool("hppot", use) end
      if use:find("mana", 1, true) and use:find("restore", 1, true) then return pool("mppot", use) end
      return nil
    end
    if text:find("remain seated", 1, true) or text:find("must remain seated", 1, true) then
      if use:find("health", 1, true) then
        if Ingredient(name) then return nil end
        return pool("food", use, conjured)
      end
      if use:find("mana", 1, true) then return pool("drink", use, conjured) end
    end
  end,
  body = function(c, best)
    -- No Hearthstone any more. The auto macros say which "empty" icon fits; Core sets it as
    -- the macro's own icon, which the button shows whenever no line of the macro applies:
    --  * no potion / stone / gem: the food runs out of combat only, so in combat the button shows a Minor Healing / Mana Potion;
    --  * no food / drink: the potion runs in combat only, so out of combat it shows the Well Fed / drink icon;
    --  * neither: the Well Fed / drink icon, and in combat the empty vial (an item you don't carry still shows).
    if c.key == "hp" or c.key == "mp" then
      local combatKey = c.key == "hp" and { "stone", "hppot" } or { "gem", "mppot" }
      local eat = c.key == "hp" and "food" or "drink"
      local fight = item(best, combatKey[1]) or item(best, combatKey[2])
      local extra = item(best, combatKey[1]) and "" or backup(best, combatKey[2], "combat")   -- a stone: no second line
      local rest = item(best, eat)
      if fight and rest then return "#showtooltip\n/use [combat] " .. fight .. "; " .. rest .. extra end
      -- Only one side: the other side's icon comes from the #showtooltip line, not from the macro's own icon. The
      -- client shows the item a #showtooltip names only while the macro keeps the "?" icon, so a potion icon set on
      -- the macro covered the drink you have (a mana potion showed instead of water).
      -- The real item comes first: Core reads the first item: in a body as the item the macro uses.
      if rest then return "#showtooltip [nocombat] " .. rest .. "; item:" .. (c.key == "hp" and RANK1_HP or RANK1_MP) .. "\n/use [nocombat] " .. rest end
      if fight then return "#showtooltip [combat] " .. fight .. "; item:" .. (c.key == "hp" and BREAD or WATER) .. "\n/use [combat] " .. fight .. extra end
      return "#showtooltip\n/use [combat] item:3371", eat
    end
    local parts = {}
    local function add(cond, key) local i = item(best, key); if i then parts[#parts+1] = (cond and ("[" .. cond .. "] ") or "") .. i; return true end end
    if c.key == "food" or c.key == "drink" then
      add(nil, c.key)
    elseif c.key == "bandage" then
      local i = item(best, "bandage"); if i then return "#showtooltip\n/use [@player] " .. i end
    else
      add(nil, c.key)
    end
    if #parts == 0 then return nil end
    return "#showtooltip\n/use " .. table.concat(parts, "; ") .. backup(best, c.key)
  end,
  cats = {
    { key="hp",      macro="NPbaHP",      label=L["Health (auto)"], tip=L["Out of combat: best food. In combat: Healthstone, else best health potion."],  words={"pool:hp-never"} },
    { key="mp",      macro="NPbaMP",      label=L["Mana (auto)"], tip=L["Out of combat: best drink. In combat: mana gem, else best mana potion."],   words={"pool:mp-never"} },
    { key="food",    macro="NPbaFood",    label=L["Food only"],          words={"pool:food"} },
    { key="drink",   macro="NPbaDrink",   label=L["Drink only"],         words={"pool:drink"} },
    { key="hppot",   macro="NPbaHPPot",   label=L["Health potion"],      words={"pool:hppot"} },
    { key="mppot",   macro="NPbaMPPot",   label=L["Mana potion"],        words={"pool:mppot"} },
    { key="stone",   macro="NPbaStone",   label=L["Healthstone"],        words={"pool:stone"} },
    { key="gem",     macro="NPbaGem",     label=L["Mana gem"],           words={"pool:gem"} },
    { key="bandage", macro="NPbaBandage", label=L["Bandage"],            words={"pool:bandage"} },
  }})
