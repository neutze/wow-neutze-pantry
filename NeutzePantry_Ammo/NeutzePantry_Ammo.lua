-- Ammunition: the best arrows or bullets for the ranged weapon you have equipped.
local BF = NeutzePantry
-- Translations: the texts this module shows, by their English wording; a language without an entry shows English.
local L = setmetatable({}, { __index = function(_, k) return k end })
if GetLocale() == "deDE" then
  L["Ammunition"] = "Munition"
  L["ammunition"] = "Munition"
  L["Ammo for my weapon"] = "Munition für meine Waffe"
  L["Loads your best arrows if you have a bow or crossbow equipped, your best bullets if you have a gun."] = "Legt deine besten Pfeile ein, wenn du einen Bogen oder eine Armbrust trägst, deine besten Kugeln, wenn du ein Gewehr trägst."
  L["Arrows"] = "Pfeile"
  L["Bullets"] = "Kugeln"
end
local GetItemInfo = BF.API.GetItemInfo
local RANGED_SLOT = 18

-- "arrow", "bullet" or nil, from the equipped ranged weapon's type: by its item subclass (2 bow, 18 crossbow,
-- 3 gun), so it works in every language of the game.
local function WantedAmmo()
  local id = GetInventoryItemID("player", RANGED_SLOT)
  local class, sub = BF.ItemClass(id)
  if class == 2 then
    if sub == 2 or sub == 18 then return "arrow" end
    if sub == 3 then return "bullet" end
    return nil
  end
  sub = id and select(7, GetItemInfo(id))           -- the item isn't loaded yet: its type name (English)
  sub = sub and sub:lower() or ""
  if sub:find("bow", 1, true) then return "arrow" end    -- Bows, Crossbows
  if sub:find("gun", 1, true) then return "bullet" end
end

BF.RegisterSection({ page=L["Ammunition"], display=6.2, kind="ammo", title=L["Ammunition"], noun=L["ammunition"], order=75,
  classify = function(name, text, use, deals)
    local dps = text:match("adds ([%d%.]+) damage per second")
    if not dps then return nil end
    -- tenths, so 13.5 beats 13; the tag tells arrows from bullets
    return (BF.has(name, "arrow") and "ammo:arrow " or "ammo:bullet ") .. math.floor(tonumber(dps) * 10 + 0.5)
  end,
  body = function(c, best)
    local want = c.key == "auto" and WantedAmmo() or c.key
    local b = want and best[want] or (c.key == "auto" and (best.arrow or best.bullet))
    return b and ("#showtooltip\n/use item:" .. b.id)    -- using ammo in your bags loads it
  end,
  cats = {
    { key="auto",   macro="NPamAuto",   label=L["Ammo for my weapon"], tip=L["Loads your best arrows if you have a bow or crossbow equipped, your best bullets if you have a gun."], words={"ammo:auto-never"} },
    { key="arrow",  macro="NPamArrow", label=L["Arrows"],  words={"ammo:arrow "} },
    { key="bullet", macro="NPamBullet",label=L["Bullets"], words={"ammo:bullet "} },
  }})
