-- Weapon buffs: sharpening stones, weightstones, oils and rogue poisons.
-- Each macro uses the item, then puts it on your main hand (left-click) or off hand (right-click).
local BF = NeutzePantry
-- Translations: the texts this module shows, by their English wording; a language without an entry shows English.
local L = setmetatable({}, { __index = function(_, k) return k end })
if GetLocale() == "deDE" then
  L["Weapon Buffs"] = "Waffenbuffs"
  L["Weapon buffs (left-click: main hand, right-click: off hand)"] = "Waffenbuffs (Linksklick: Waffenhand, Rechtsklick: Schildhand)"
  L["weapon buff"] = "Waffenbuff"
  L["Auto (spec + weapon)"] = "Auto (Spezialisierung + Waffe)"
  L["Casters: wizard oil (healers: mana oil). Others: weightstone on maces and staves, sharpening stone on edged weapons, Elemental stone if you have neither. Left-click main hand, right-click off hand."] = "Zauberwirker: Zauberöl (Heiler: Manaöl). Andere: Gewichtsstein auf Streitkolben und Stäben, Wetzstein auf Klingenwaffen, Elementarwetzstein, wenn du keins von beiden hast. Linksklick Waffenhand, Rechtsklick Schildhand."
  L["Sharpening stone"] = "Wetzstein"
  L["Elemental stone"] = "Elementarwetzstein"
  L["Weightstone"] = "Gewichtsstein"
  L["Wizard oil"] = "Zauberöl"
  L["Mana oil"] = "Manaöl"
  L["Vs. undead"] = "Gegen Untote"
  L["Frost/Shadow oil"] = "Frost-/Schattenöl"
  L["Instant poison"] = "Sofort wirkendes Gift"
  L["Deadly poison"] = "Tödliches Gift"
  L["Wound poison"] = "Wundgift"
  L["Crippling poison"] = "Verkrüppelndes Gift"
  L["Mind-numbing poison"] = "Gedankenbenebelndes Gift"
end
local GetItemInfo = BF.API.GetItemInfo

-- name -> tag, most specific first. "max" = rank by the biggest number in the text (poisons), else the first one.
local KINDS = {
  { tag="undead",    names={"consecrated sharpening", "blessed wizard oil"} },
  { tag="sharpcrit", names={"elemental sharpening"} },
  { tag="sharp",     names={"sharpening stone"} },
  { tag="weight",    names={"weightstone"} },
  { tag="manaoil",   names={"mana oil"} },
  { tag="wizard",    names={"wizard oil"} },
  { tag="proc",      names={"frost oil", "shadow oil"} },
  { tag="instant",   names={"instant poison"},      max=true },
  { tag="deadly",    names={"deadly poison"},       max=true },
  { tag="wound",     names={"wound poison"},        max=true },
  { tag="crippling", names={"crippling poison"},    max=true },
  { tag="mind",      names={"mind-numbing poison"}, max=true },
}

local function Number(s, max)
  local first, best = nil, 0
  for d in (s:gsub(",", "")):gmatch("(%d+)") do
    local n = tonumber(d); first = first or n; if n > best then best = n end
  end
  return max and best or (first or 0)
end

-- Auto: casters (spell power or healing on top of the spec priority) get wizard oil (healers: mana oil first),
-- everyone else a weightstone on blunt weapons and a sharpening stone on edged ones; Elemental stone as fallback.
local CASTER = { sp=true, heal=true, int=true, spi=true, mp5=true }
-- Blunt weapons by item subclass (4 one-hand mace, 5 two-hand mace, 10 staff), in every language of the game.
local BLUNT_SUB = { [4] = true, [5] = true, [10] = true }
local function AutoPick(best, slot)
  local id = GetInventoryItemID("player", slot)
  if not id then return nil end
  local class, sub = BF.ItemClass(id)
  if class ~= 2 then return nil end                 -- not a weapon: shield, held in off hand, ...
  local order
  local top = BF.Priority()[1]
  if CASTER[top] then order = (top == "heal" or top == "mp5") and {"manaoil", "wizard"} or {"wizard", "manaoil"}
  elseif BLUNT_SUB[sub] then order = {"weight", "sharpcrit"}
  else order = {"sharp", "sharpcrit"} end
  for _, k in ipairs(order) do if best[k] then return best[k].id end end
end
BF.WeaponAutoPick = AutoPick

-- Confirms "Replace the current enchantment?" when a buff is already on the weapon, and nothing else: it used to be
-- "/click StaticPopup1Button1", which pressed Accept on whatever popup was first on screen.
local CONFIRM = '\n/run local p=StaticPopup_FindVisible and StaticPopup_FindVisible("REPLACE_ENCHANT") local b=p and(p.button1 or _G[p:GetName().."Button1"])if b then b:Click()end'
BF.RegisterSection({ page=L["Weapon Buffs"], display=6.5, kind="weapon", title=L["Weapon buffs (left-click: main hand, right-click: off hand)"], noun=L["weapon buff"], order=15,
  classify = function(name, text, use, deals)
    if use == "" then return nil end
    for _, k in ipairs(KINDS) do
      if BF.has(name, unpack(k.names)) then return "wb:" .. k.tag .. " " .. Number(use, k.max) end
    end
  end,
  body = function(c, best)
    if c.key == "auto" then
      local mh, oh = AutoPick(best, 16), AutoPick(best, 17)
      if not mh and not oh then return nil end
      local use = (mh and oh) and ("[btn:2] item:" .. oh .. "; item:" .. mh)
               or mh and ("[nobtn:2] item:" .. mh) or ("[btn:2] item:" .. oh)
      return "#showtooltip\n/use " .. use .. "\n/use [btn:2] 17; 16" .. CONFIRM
    end
    local b = best[c.key]
    -- /click confirms "replace the current enchantment?" if one is already on the weapon
    return b and ("#showtooltip\n/use item:" .. b.id .. "\n/use [btn:2] 17; 16" .. CONFIRM)
  end,
  cats = {
    { key="auto",      macro="NPwbAuto",     label=L["Auto (spec + weapon)"], tip=L["Casters: wizard oil (healers: mana oil). Others: weightstone on maces and staves, sharpening stone on edged weapons, Elemental stone if you have neither. Left-click main hand, right-click off hand."], words={"wb:auto-never"} },
    { key="sharp",     macro="NPwbSharp",  label=L["Sharpening stone"], words={"wb:sharp "} },
    { key="sharpcrit", macro="NPwbElem",     label=L["Elemental stone"],  words={"wb:sharpcrit "} },
    { key="weight",    macro="NPwbWeight",   label=L["Weightstone"],      words={"wb:weight "} },
    { key="wizard",    macro="NPwbWizard",   label=L["Wizard oil"],       words={"wb:wizard "} },
    { key="manaoil",   macro="NPwbManaOil",  label=L["Mana oil"],         words={"wb:manaoil "} },
    { key="undead",    macro="NPwbUndead",   label=L["Vs. undead"],       words={"wb:undead "} },
    { key="proc",      macro="NPwbProcOil",  label=L["Frost/Shadow oil"], words={"wb:proc "} },
    { key="instant",   macro="NPwbInstant",  label=L["Instant poison"],   words={"wb:instant "} },
    { key="deadly",    macro="NPwbDeadly",   label=L["Deadly poison"],    words={"wb:deadly "} },
    { key="wound",     macro="NPwbWound",    label=L["Wound poison"],     words={"wb:wound "} },
    { key="crippling", macro="NPwbCrip",label=L["Crippling poison"], words={"wb:crippling "} },
    { key="mind",      macro="NPwbMind", label=L["Mind-numbing poison"], words={"wb:mind "} },
  }})
