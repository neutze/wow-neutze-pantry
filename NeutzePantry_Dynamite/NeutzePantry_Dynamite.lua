local BF = NeutzePantry
-- Translations: the texts this module shows, by their English wording; a language without an entry shows English.
local L = setmetatable({}, { __index = function(_, k) return k end })
if GetLocale() == "deDE" then
  L["Explosives"] = "Sprengstoffe"
  L["Engineering explosives"] = "Ingenieurssprengstoffe"
  L["explosive"] = "Sprengstoff"
  L["Stun bomb"] = "Betäubungsbombe"
  L["Dynamite"] = "Dynamit"
  L["Bomb / other"] = "Bombe / anderes"
end
BF.RegisterSection({ page=L["Explosives"], display=6, kind="explosive", title=L["Engineering explosives"], noun=L["explosive"], order=10, useMax=true,
  classify = function(name, text, use, deals)
    if deals and BF.has(name, "dynamite", "bomb", "grenade", "sapper", "explosive", "land mine", "charge") then return use end
  end,
  cats = {
    { key="grenade",  macro="NPexStun",  label=L["Stun bomb"], words={"stun"} },
    { key="dynamite", macro="NPexDyn", label=L["Dynamite"],       words={"dynamite"}, byName=true },
    { key="bomb",     macro="NPexBomb",     label=L["Bomb / other"],   words={"damage"} },
  }})
