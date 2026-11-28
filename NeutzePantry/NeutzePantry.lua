-- Neutze's Core (folder NeutzePantry): the shared base of every Neutze add-on. It owns the saved settings
-- (NeutzePantryDB, NeutzePantryCharDB), the options window, the bag scan, the stock counts and the helpers for the
-- Forever client. It does nothing visible on its own; the add-ons that need it are:
--  * Neutze's Pantry (NeutzePantry_Basics, _WellFed, _Elixirs, _Flasks, _Potions, _Protection, _Scrolls, _Juju,
--    _Runes, _WeaponBuffs, _Ammo, _Dynamite, _Alchemy, _PetFood): sections of macro buttons, each macro always using
--    the strongest matching item in your bags.
--  * Neutze's Glow, Restock, Best Buys, Self Buffs, Repair, Hush, Companion, Stable, Macros: one job each.
NeutzePantry = NeutzePantry or {}
local BF = NeutzePantry

-- The Forever client is built on a newer client that dropped many old globals (GetItemInfo, GetItemCount,
-- GetItemInfoInstant, UnitBuff, GetSpellInfo, ...) in favour of C_Item / C_Spell / C_UnitAuras. Every module
-- takes these from BF.API, which uses the old global where it exists and the C_ version otherwise.
local API = {}
BF.API = API
API.GetItemInfo = GetItemInfo or (C_Item and C_Item.GetItemInfo) or function() end
API.GetItemCount = GetItemCount or (C_Item and C_Item.GetItemCount) or function() return 0 end
API.GetItemSpell = GetItemSpell or (C_Item and C_Item.GetItemSpell) or function() end
API.GetSpellInfo = GetSpellInfo or function(s)
  local i = C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(s)
  if i then return i.name, nil, i.iconID, i.castTime, i.minRange, i.maxRange, i.spellID end
end
API.GetSpellCooldown = GetSpellCooldown or function(s)
  local c = C_Spell and C_Spell.GetSpellCooldown and C_Spell.GetSpellCooldown(s)
  if c then return c.startTime, c.duration, c.isEnabled end
end
API.IsUsableSpell = IsUsableSpell or (C_Spell and C_Spell.IsSpellUsable) or function() end
API.GetSpellTexture = GetSpellTexture or (C_Spell and C_Spell.GetSpellTexture) or function() end
local GetItemInfo = API.GetItemInfo

-- Version of what Core offers the other add-ons. An add-on that needs more calls BF.Needs and stays off with a
-- one-line notice instead of failing with Lua errors when Core is older than it.
BF.VERSION = 2
function BF.Needs(title, version)
  if (BF.VERSION or 1) >= version then return true end
  print("|cff66ccffNeutze's|r: " .. title .. " needs a newer Neutze's Core (" .. version .. ", you have " .. (BF.VERSION or 1) .. "). Update Neutze's Core.")
  return false
end
-- Add-ons that used to be Pantry modules: if the old folder is still loaded, the new one stays off so the two never
-- run (or buy) twice, and says which folder to remove.
local IsLoaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
function BF.Replaces(title, old)
  if IsLoaded and IsLoaded(old) then
    print("|cff66ccffNeutze's|r: " .. title .. " is off because the old folder " .. old .. " is still in Interface/AddOns. Remove that folder (it is replaced by " .. title .. ").")
    return true
  end
  return false
end
BF.sections = {}
BF.ICON = 134400        -- the empty "?" macro icon: with #showtooltip the button shows the item itself
BF.SP_WORDS   = {"spell damage", "damage done by", "magical spells", "spell power"}
BF.HEAL_WORDS = {"healing done", "healing by", "healing spells"}

function BF.has(s, ...) for _, w in ipairs({...}) do if s:find(w, 1, true) then return true end end end

-- ---------- class / spec: one stat priority per character, shared by all modules ----------
local DEFAULTS = {
  WARRIOR = {"str","ap","breath","sta","agi","armor"},  ROGUE  = {"agi","ap","breath","str","sta"},
  HUNTER  = {"agi","ap","breath","int","sta"},  MAGE   = {"sp","breath","int","spi","sta"},
  WARLOCK = {"sp","breath","sta","int","spi"},
}
BF.ALL = {"str","agi","sta","int","spi","ap","sp","heal","hit","crit","mp5","hp5","armor","breath","speed"}
BF.SPECS = {
  WARRIOR = { {"Arms / Fury", DEFAULTS.WARRIOR}, {"Protection", {"sta","armor","str","agi"}} },
  ROGUE   = { {"All specs", DEFAULTS.ROGUE} },
  HUNTER  = { {"All specs", DEFAULTS.HUNTER} },
  PALADIN = { {"Holy", {"heal","int","mp5","spi","sta"}}, {"Protection", {"sta","armor","str","sp"}}, {"Retribution", {"str","ap","breath","agi","sta","int"}} },
  SHAMAN  = { {"Elemental", {"sp","breath","int","mp5","sta"}}, {"Enhancement", {"str","agi","ap","breath","sta","int"}}, {"Restoration", {"heal","int","mp5","sta"}} },
  DRUID   = { {"Balance", {"sp","breath","int","mp5","spi","sta"}}, {"Feral (Cat)", {"agi","str","ap","breath","sta"}}, {"Feral (Bear)", {"sta","agi","armor","str"}}, {"Restoration", {"heal","int","mp5","spi","sta"}} },
  PRIEST  = { {"Holy / Discipline", {"heal","int","spi","mp5","sta"}}, {"Shadow", {"sp","breath","int","sta","spi"}} },
  MAGE    = { {"All specs", DEFAULTS.MAGE} },
  WARLOCK = { {"All specs", DEFAULTS.WARLOCK} },
}
function BF.Specs() local _, class = UnitClass("player"); return BF.SPECS[class] or {} end
local function Fill(first)
  local list, seen = {}, {}
  for _, k in ipairs(first or {}) do if not seen[k] then list[#list+1] = k; seen[k] = true end end
  for _, k in ipairs(BF.ALL) do if not seen[k] then list[#list+1] = k end end
  return list
end
-- Stat priority for this character (spec preset first, every other stat after).
function BF.Priority()
  NeutzePantryCharDB = NeutzePantryCharDB or {}
  local db = NeutzePantryCharDB
  if not db.priority then local s = BF.Specs()[1]; db.priority = Fill(s and s[2]); db.spec = s and s[1] end
  local seen = {}
  for _, k in ipairs(db.priority) do seen[k] = true end
  for _, k in ipairs(BF.ALL) do if not seen[k] then db.priority[#db.priority+1] = k end end   -- stats added later
  return db.priority
end
function BF.ApplySpec(i)
  local spec = BF.Specs()[i]
  if not spec then return end
  NeutzePantryCharDB = NeutzePantryCharDB or {}
  NeutzePantryCharDB.priority, NeutzePantryCharDB.spec = Fill(spec[2]), spec[1]
end
function BF.SpecName()
  local db = NeutzePantryCharDB
  if db and db.spec then return db.spec end
  if db and db.priority then return "Custom" end   -- saved before specs existed
  BF.Priority()
  return NeutzePantryCharDB.spec or "-"
end
-- Buttons whose key is not a plain stat borrow the rank of a related stat.
local ALIAS = { fire="sp", frost="sp", shadow="sp", hp="sta", regen="hp5", mana="mp5" }
function BF.Rank(key)
  if key == "any" then return -1 end
  if key == "fish" then return 9999 end
  local extra = (key == "fire" or key == "frost" or key == "shadow") and 0.5 or 0   -- school power after plain spell power
  key = ALIAS[key] or key
  for i, k in ipairs(BF.Priority()) do if k == key then return i + extra end end
  return 500                                    -- not a stat (rage, free action, ...): after the stats
end

-- sec = { kind, title, noun, order, cats, classify(name, text, use, deals) -> part or nil, useMax }
function BF.RegisterSection(sec)
  table.insert(BF.sections, sec)
  table.sort(BF.sections, function(a, b) return a.order < b.order end)
end

local tip = CreateFrame("GameTooltip", "NeutzePantryScanTip", nil, "GameTooltipTemplate")
tip:SetOwner(WorldFrame, "ANCHOR_NONE")

local GetNumSlots = (C_Container and C_Container.GetContainerNumSlots) or GetContainerNumSlots
local function GetItemID(bag, slot)
  if C_Container and C_Container.GetContainerItemID then return C_Container.GetContainerItemID(bag, slot) end
  if C_Container and C_Container.GetContainerItemInfo then local i = C_Container.GetContainerItemInfo(bag, slot); return i and i.itemID end
  return GetContainerItemID and GetContainerItemID(bag, slot)
end

local function ReadTip()
  local first = _G["NeutzePantryScanTipTextLeft1"]
  local name = first and first:GetText() or ""
  local t = {}
  for i = 2, tip:NumLines() do
    local fs = _G["NeutzePantryScanTipTextLeft"..i]
    local s = fs and fs:GetText()
    if s then t[#t+1] = s:lower() end
  end
  return name:lower(), table.concat(t, " ")
end
local function TooltipText(bag, slot)
  tip:ClearLines(); tip:SetOwner(WorldFrame, "ANCHOR_NONE"); tip:SetBagItem(bag, slot)
  return ReadTip()
end
-- Shared helpers for modules (Alerts): tooltip text of a bag slot or a vendor item, lowercased.
BF.BagText = TooltipText
function BF.MerchantText(i)
  tip:ClearLines(); tip:SetOwner(WorldFrame, "ANCHOR_NONE"); tip:SetMerchantItem(i)
  return ReadTip()
end
BF.GetItemID, BF.GetNumSlots = GetItemID, GetNumSlots
-- classID, subclassID of an item. GetItemInfoInstant is not a global in the Forever client, so try
-- C_Item, then GetItemInfo (returns 12 and 13; nil until the item is cached).
local Instant = GetItemInfoInstant or (C_Item and C_Item.GetItemInfoInstant)
function BF.ItemClass(id)
  if not id then return end
  if Instant then
    local _, _, _, _, _, classID, sub = Instant(id)
    if classID then return classID, sub end
  end
  local r = { GetItemInfo(id) }
  return r[12], r[13]
end
function BF.SlotCount(bag, slot)
  if C_Container and C_Container.GetContainerItemInfo then
    local i = C_Container.GetContainerItemInfo(bag, slot); return i and i.stackCount or 0
  end
  local _, n = GetContainerItemInfo(bag, slot); return n or 0
end
-- Makes a check box or radio button behave like Blizzard's own: its label is part of the click area, and it plays
-- the options click sound. Call after its OnClick is set.
function BF.Native(cb, label)
  if label and cb.SetHitRectInsets and label.GetStringWidth then
    cb:SetHitRectInsets(0, -math.min((label:GetStringWidth() or 0) + 6, 120), 0, 0)   -- 120: never over the next column
  end
  if cb.HookScript then
    cb:HookScript("OnClick", function(self)
      if PlaySound and SOUNDKIT then
        pcall(PlaySound, self:GetChecked() and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
      end
    end)
  end
end
function BF.Print(msg) print("|cff66ccffNeutze's Pantry|r: " .. msg) end
-- Money as gold, silver and copper, each number in its coin's colour and with its coin icon ("1g 23s 45c"), never a bare copper number (Johannes, 2026-11-28).
-- Our own: GetCoinTextureString is missing on some clients, and then the add-ons fell back to "12345c".
local COIN = { "Interface\\MoneyFrame\\UI-GoldIcon", "Interface\\MoneyFrame\\UI-SilverIcon", "Interface\\MoneyFrame\\UI-CopperIcon" }
local HUE = { "ffd700", "c7c7cf", "eda55f" }   -- each part also in its coin's colour
function BF.Money(c)
  c = math.floor(tonumber(c) or 0)
  local neg = c < 0 and "-" or ""
  c = math.abs(c)
  local parts, vals = {}, { math.floor(c / 10000), math.floor(c / 100) % 100, c % 100 }
  for i, v in ipairs(vals) do
    if v > 0 or (i == 3 and #parts == 0) then parts[#parts + 1] = "|cff" .. HUE[i] .. v .. "|r|T" .. COIN[i] .. ":0:0:2:0|t" end
  end
  return neg .. table.concat(parts, " ")
end

local function Ignored(id)
  return BuffetDB and BuffetDB.ignoredItems and BuffetDB.ignoredItems[id]
end

local function Numbers(part)
  local first, maxv = nil, 0
  for s in (part:gsub(",", "")):gmatch("(%d+)") do
    local n = tonumber(s); first = first or n; if n > maxv then maxv = n end
  end
  return first or 0, maxv
end

local function Match(sec, part, name, id, best, count)
  local first, maxv = Numbers(part)
  local num = sec.useMax and maxv or first
  for _, c in ipairs(sec.cats) do
    for _, w in ipairs(c.words) do
      if (c.byName and name:find(w, 1, true)) or part:find(w, 1, true) then
        local e = best[c.key]
        if not e then best[c.key] = { id=id, v=num, loId=id, loV=num, n=count }
        else
          e.n = e.n + count                -- n: how many items of this category are in your bags
          if num > e.v then e.id, e.v = id, num end
          if num < e.loV then e.loId, e.loV = id, num end
        end
        if not sec.multi then return end   -- usually: first (most specific) category only
        break                               -- multi (Well Fed): e.g. Stamina AND Spirit food counts for both
      end
    end
  end
end

-- Any item by ID (cached or not, it needn't be in your bags): its tooltip text, and which section and categories it
-- falls in. Returns nil while the game hasn't loaded the item yet. Used by Best Buys.
function BF.ItemText(id)
  tip:ClearLines(); tip:SetOwner(WorldFrame, "ANCHOR_NONE"); tip:SetHyperlink("item:" .. id)
  return ReadTip()
end
function BF.Classify(id)
  local name, text = BF.ItemText(id)
  if not name or name == "" or Ignored(id) then return end
  local p = text:find("use:", 1, true)
  local use = p and text:sub(p) or ""
  local deals = BF.has(use, "inflict", "damage to", "deals ")
  for _, sec in ipairs(BF.sections) do
    local part = sec.kind and sec.classify and sec.classify(name, text, use, deals)
    if part then local t = {}; Match(sec, part, name, id, t, 1); return sec, t, text end
  end
end

-- Reading a tooltip is the slow part of a bag scan, and the bags are scanned after every loot or purchase. The text
-- of an item doesn't change, so it is read once per item ID per session.
local textCache = {}
local function CachedText(id, bag, slot)
  local c = textCache[id]
  if c then return c[1], c[2] end
  local name, text = TooltipText(bag, slot)
  if name ~= "" and text ~= "" then textCache[id] = { name, text } end
  return name, text
end
function BF.Scan()
  local best = {}
  for _, sec in ipairs(BF.sections) do if sec.kind then best[sec.kind] = {} end end
  for bag = 0, 4 do
    for slot = 1, (GetNumSlots(bag) or 0) do
      local id = GetItemID(bag, slot)
      if id and not Ignored(id) then
        local name, text = CachedText(id, bag, slot)
        local p = text:find("use:", 1, true)
        local use = p and text:sub(p) or ""
        local deals = BF.has(use, "inflict", "damage to", "deals ")
        for _, sec in ipairs(BF.sections) do
          local part = sec.classify and sec.classify(name, text, use, deals)
          if part then Match(sec, part, name, id, best[sec.kind], BF.SlotCount(bag, slot)); break end
        end
      end
    end
  end
  return best
end

local function BodyFor(sec, c, best)
  if sec.body then
    local body, icon = sec.body(c, best)      -- icon: an empty icon the module asks for ("vial", "food", "drink")
    if body then return body, icon end
    return "#showtooltip\n/run print(\"|cff66ccffNeutze's Pantry|r: nothing for " .. c.label .. " in your bags\")"
  end
  local b = best[c.key]
  return b and ("#showtooltip\n/use item:" .. b.id)
           or ("#showtooltip\n/run print(\"|cff66ccffNeutze's Pantry|r: no " .. c.label .. " " .. sec.noun .. " in your bags\")")
end

-- When a macro has nothing left to use, it shows an "empty" icon instead of the "?": an empty vial for potions,
-- elixirs, flasks and oils, a plain stone for weapon stones, the Well Fed icon for food, else the icon of the item it used last, else one that
-- fits the module. The body then drops #showtooltip (which would bring the "?" back).
local GetItemIcon = GetItemIcon or (C_Item and C_Item.GetItemIconByID) or function() end
local function Tex(name)
  local path = "Interface\\Icons\\" .. name
  local id = GetFileIDFromPath and GetFileIDFromPath(path)
  return (id and id > 0) and id or name
end
local EMPTY_VIAL, ROUGH_STONE, BREAD = 3371, 2835, 4540   -- item IDs: Empty Vial, Rough Stone, Tough Hunk of Bread
local VIAL_KINDS = { potion = true, elixir = true, flask = true, protection = true, alchdmg = true }
local STONE_KEYS = { sharp = true, sharpcrit = true, weight = true, auto = true }
local KIND_ICON = { food = "Spell_Misc_Food", ammo = "INV_Ammo_Arrow_01", explosive = "INV_Misc_Bomb_01",
                    scroll = "INV_Scroll_03", juju = "INV_Misc_Bag_08", rune = "INV_Misc_Bag_08", petfood = "Spell_Misc_Food" }
local BASIC_ICON = { hp = "Spell_Misc_Food", food = "Spell_Misc_Food", mp = "INV_Drink_07", drink = "INV_Drink_07",
                     bandage = "INV_Misc_Bandage_15" }
function BF.NamedIcon(name)
  if name == "vial" then return GetItemIcon(EMPTY_VIAL) or Tex("INV_Drink_06") end
  if name == "food" then return GetItemIcon(BREAD) or Tex("INV_Misc_Food_11") end   -- plain food: bread
  if name == "drink" then return Tex("INV_Drink_07") end
  return BF.ICON
end
function BF.IsEmptyBody(body)
  return type(body) == "string" and body:find("/run print", 1, true) ~= nil and not body:find("\n/use") and not body:find("\n/cast")
end
function BF.EmptyIcon(sec, c)
  local k = c.key
  if VIAL_KINDS[sec.kind] or k == "hppot" or k == "mppot" or (sec.kind == "weapon" and not STONE_KEYS[k]) then
    return GetItemIcon(EMPTY_VIAL) or Tex("INV_Drink_06")
  end
  if sec.kind == "weapon" then return GetItemIcon(ROUGH_STONE) or Tex("INV_Stone_01") end
  -- Well Fed food: the Well Fed buff icon; plain food: bread (Johannes, 2026-11-28)
  if sec.kind == "food" then return Tex("Spell_Misc_Food") end
  if sec.kind == "basic" and (k == "hp" or k == "food") then return BF.NamedIcon("food") end
  local last = BF.StockDB().last[c.macro]
  if last and GetItemIcon(last) then return GetItemIcon(last) end
  local name = (sec.kind == "basic" and BASIC_ICON[k]) or KIND_ICON[sec.kind] or "INV_Misc_Bag_08"
  return Tex(name)
end

-- Macro names are NP + module code + item (NPwfAP = Well Fed, Attack Power), so they sort by module.
-- Cats carry their pre-0.0.2 name in c.old (PantryHP, AutoAP, ...): a Pantry macro still under that name is
-- renamed in place (it stays on your bars); if both names exist, the old one is deleted.
-- Renames macro `old` to `new` when `old` exists on the right tab (General, or this character's tab when
-- perCharacter) and isOurs(body) says we wrote it. If `new` already exists, the old copy is deleted instead.
function BF.RenameMacro(old, new, isOurs, perCharacter)
  local oi = GetMacroIndexByName(old)
  if not oi or oi == 0 then return end
  local isChar = oi > (MAX_ACCOUNT_MACROS or 120)
  if isChar ~= (perCharacter and true or false) then return end
  local _, icon, body = GetMacroInfo(oi)
  if not body or not isOurs(body) then return end
  local ni = GetMacroIndexByName(new)
  if ni and ni > 0 then DeleteMacro(oi) else EditMacro(oi, new, icon, body) end
end
local function IsPantryBody(body) return body:find("item:%d") or body:find("Neutze's Pantry", 1, true) end
local function MigrateNames()
  local alerts = NeutzePantryCharDB and NeutzePantryCharDB.alerts
  for _, sec in ipairs(BF.sections) do
    for _, c in ipairs(sec.cats or {}) do
      if c.old then
        BF.RenameMacro(c.old, c.macro, IsPantryBody)
        if alerts then                                                  -- Alerts settings are keyed by macro name
          for _, t in ipairs({ alerts.targets or {}, alerts.last or {} }) do
            if t[c.old] ~= nil and t[c.macro] == nil then t[c.macro], t[c.old] = t[c.old], nil end
          end
        end
      end
    end
  end
end
-- Older names from before the Pantry modules (the Autopilot era) that have no NP equivalent to rename to.
-- They are deleted, but only from the General tab and only if the macro is nothing but #showtooltip,
-- /use and /run print lines, so a hand-written macro that happens to share a name is left alone.
BF.LEGACY = { "FoodAuto", "DrinkAuto", "HealthAuto", "ManaAuto", "BandageAuto", "BuffAuto",
              "Food+", "Drink+", "HP+", "MP+", "Bandage+", "Buff+" }
local function IsItemOnlyBody(body)
  local any = false
  for line in body:gmatch("[^\n]+") do
    line = line:gsub("^%s+", "")
    if line ~= "" then
      if not (line:find("^#show") or line:find("^/use ") or line:find("^/run print%(")) then return false end
      any = true
    end
  end
  return any
end
local function CleanLegacy()
  for _, name in ipairs(BF.LEGACY) do
    local i = GetMacroIndexByName(name)
    if i and i > 0 and i <= (MAX_ACCOUNT_MACROS or 120) then
      local _, _, body = GetMacroInfo(i)
      if body and IsItemOnlyBody(body) then DeleteMacro(i) end
    end
  end
end
local migrated = false
local function MigrateAll()
  MigrateNames()                    -- cheap, and catches macros made on another character later
  if not migrated then migrated = true; CleanLegacy() end
end
BF.MigrateNames = MigrateAll

-- Like Buffet: only macros you created (from the panel) are kept up to date.
function BF.Update()
  if InCombatLockdown() then return end
  MigrateAll()
  local best = BF.Scan()
  BF.lastScan = best                         -- kept for tooltips and pages: they don't scan the bags again
  for _, sec in ipairs(BF.sections) do
    for _, c in ipairs(sec.cats or {}) do
      local idx = GetMacroIndexByName(c.macro)
      if idx and idx > 0 then
        local body, wants = BodyFor(sec, c, best[sec.kind])
        local icon = wants and BF.NamedIcon(wants) or BF.ICON
        if BF.IsEmptyBody(body) then          -- nothing left: no "?" icon, an empty one (Johannes, 2026-11-28)
          body = body:gsub("^#showtooltip[^\n]*\n", "")
          icon = BF.EmptyIcon(sec, c)
        end
        local _, oldIcon, oldBody = GetMacroInfo(idx)
        -- pcall: one macro the client refuses to edit must not stop the stock counts below (red borders)
        if oldBody ~= body or (icon ~= BF.ICON and oldIcon ~= icon) then pcall(EditMacro, idx, c.macro, icon, body) end
      end
    end
  end
  BF.UpdateStock(best)
  for _, f in ipairs(BF.onUpdate) do f(best) end
end
-- Modules can hook in: BF.onUpdate (called with the scan after macros are updated) and BF.commands (/np <word>).
BF.onUpdate, BF.commands = BF.onUpdate or {}, BF.commands or {}
BF.commands.timing = function()
  local list = {}
  for name, t in pairs(BF.timing or {}) do list[#list + 1] = { name = name, t = t } end
  table.sort(list, function(a, b) return a.t.max > b.t.max end)
  BF.Print(#list == 0 and "no page built yet: open some options pages first." or "page build times (slowest first):")
  for _, e in ipairs(list) do
    print(string.format("  %s: last %.0f ms, slowest %.0f ms, built %d times, waited %s frames", e.name, e.t.last, e.t.max, e.t.n, tostring(e.t.wait or 0)))
  end
  local t0 = debugprofilestop(); BF.Scan(); local scan = debugprofilestop() - t0
  print(string.format("  bag scan: %.0f ms", scan))
end
BF.BodyFor = function(sec, c, best) return BodyFor(sec, c, best) end

local pending = false
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("BAG_UPDATE_DELAYED")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")   -- weapon buffs and ammo depend on what you wield
ev:SetScript("OnEvent", function(_, e)
  if pending then return end
  pending = true
  C_Timer.After(e == "PLAYER_ENTERING_WORLD" and 4 or 2, function() pending = false; BF.Update() end)
end)

-- ---------- stock ----------
-- How many of each Pantry macro's item you carry against a "keep at least" target, for Glow (border and count)
-- and Restock (shopping list). Per character, in NeutzePantryCharDB.alerts (the name from when this was Alerts).
local DEFAULT_TARGET = {           -- by section kind, then by category key; 0 = no stock alert
  basic  = { hp=20, mp=20, food=20, drink=20, hppot=5, mppot=5, stone=1, gem=1, bandage=10 },
  food   = 10, elixir = 5, flask = 2, ammo = 200, petfood = 10, scroll = 0, rune = 0, juju = 0, protection = 0, weapon = 1,
}
function BF.StockDB()
  NeutzePantryCharDB = NeutzePantryCharDB or {}
  local d = NeutzePantryCharDB.alerts
  if not d then
    local _, class = UnitClass("player")
    d = { buff = { food=true, elixir=true, flask=false }, minutes = 0, glowV = 3, chat = true, sound = false, resting = false,
          restock = { drink = { on=false, stacks=2 }, food = { on=false, stacks=1 }, ammo = { on=(class == "HUNTER"), stacks=3 } },
          targets = {}, last = {} }
    NeutzePantryCharDB.alerts = d
  end
  d.targets, d.last, d.off = d.targets or {}, d.last or {}, d.off or {}
  return d
end
function BF.Target(sec, c)
  local t = BF.StockDB().targets[c.macro]
  if t then return t end
  local def = DEFAULT_TARGET[sec.kind]
  if type(def) == "table" then return def[c.key] or 0 end
  return def or 5
end
local function HasMacro(name) local i = GetMacroIndexByName(name); return i and i > 0 end
BF.HasMacro = HasMacro

local STOCK_KEY = { hp="food", mp="drink" }    -- Basics auto macros run on food / drink
BF.STOCK_KEY = STOCK_KEY
local warned, firstStock = {}, true            -- macro -> count at the last check (no warning on the first one)
BF.stock, BF.shopping = {}, {}                 -- macro -> { stock = "low"|"empty"|nil, n }; list of { macro, label, have, want, id }

local function ItemName(id) return id and ((GetItemInfo(id)) or ("item " .. id)) or "?" end
BF.ItemName = ItemName

local function MacroItem(name)
  local i = GetMacroIndexByName(name)
  if not i or i == 0 then return end
  local _, _, body = GetMacroInfo(i)
  -- The first item the macro uses, on any line. Before, only an item on the LAST line counted, so the weapon
  -- macro (its last line is "/click StaticPopup1Button1") was red with 15 stones in the bags (Johannes, 2026-11-28).
  local id = body and tonumber(body:match("item:(%d+)"))
  if id ~= 6948 and id ~= 3371 then return id end   -- Hearthstone (old Basics fallback), Empty Vial: nothing left
end

function BF.UpdateStock(scan)
  local d = BF.StockDB()
  local state, shopping = BF.stock, BF.shopping
  wipe(state); wipe(shopping)
  for _, sec in ipairs(BF.sections) do
    local best = sec.kind and scan[sec.kind]
    for _, c in ipairs(best and sec.cats or {}) do
      local want = BF.Target(sec, c)
      if want > 0 and HasMacro(c.macro) then
        local key = STOCK_KEY[c.key] or c.key
        local e = best[key]
        -- have = how many of the item this macro is FOR; a fallback item (other Well Fed food, ...) doesn't count
        local have, kind, fallback = 0, nil, nil
        if e then
          have = e.n or 0
          d.last[c.macro] = e.id
        else
          local used = MacroItem(c.macro)
          if (c.key == "any" or c.key == "auto") and used then   -- Well Fed "Best", weapon "Auto"
            -- "Best for my spec": its main food is the one it ate before. When that is gone and it falls back to
            -- another food, the button turns red until you have the main food again, or a full target of the new one.
            local main = d.last[c.macro]
            have = API.GetItemCount(used)
            if main and main ~= used and API.GetItemCount(main) == 0 and have < want then
              kind, fallback, have = "empty", used, 0
            else d.last[c.macro] = used end
          elseif used and not STOCK_KEY[c.key] then kind, fallback = "empty", used end   -- eating another stat's food
        end
        if not kind and have < want then kind = (have == 0) and "empty" or "low" end
        state[c.macro] = { stock = kind, n = have, sec = sec }
        if have < want then
          shopping[#shopping + 1] = { macro=c.macro, label=c.label, have=have, want=want, id=d.last[c.macro], fallback=fallback }
        end
        -- chat warning when you use the last one / run out
        if d.chat and e and have <= 1 and not firstStock and (warned[c.macro] or 99) > have and not InCombatLockdown() then
          BF.Print((have == 1 and "last " or "out of ") .. "|cffffd100" .. ItemName(e.id) .. "|r (" .. c.macro .. ").")
        end
        warned[c.macro] = have
      end
    end
  end
  firstStock = false
  table.sort(shopping, function(x, y) return (x.have / x.want) < (y.have / y.want) end)
end

function BF.ShoppingLines()
  local lines = {}
  for _, s in ipairs(BF.shopping) do
    local what = s.id and (" " .. ItemName(s.id)) or ""
    local note = s.fallback and ("  (using " .. ItemName(s.fallback) .. " meanwhile)") or ""
    lines[#lines + 1] = string.format("%s %s: %d / %d, buy %d%s%s", s.macro, s.label, s.have, s.want, s.want - s.have, what, note)
  end
  return lines
end

-- Vendor buyers: Restock buys for each of these (Pet Food adds one). r = { key, label, on(), stacks(), set(on, stacks),
-- match(merchantIndex, itemID, name, text) -> value or nil, carried(pick) -> count }.
BF.restockProviders = BF.restockProviders or {}

-- Options panel (Options > AddOns > NeutzePantry): one button per macro, like Buffet.
local panel = CreateFrame("Frame")
panel.name = "Neutze's Pantry"
local category

local function MakeOrPickup(c)
  if InCombatLockdown() then return end
  local id = GetMacroIndexByName(c.macro)
  if not id or id == 0 then
    if GetNumMacros() >= (MAX_ACCOUNT_MACROS or 120) then print("|cff66ccffNeutze's Pantry|r: your General macro tab is full."); return end
    id = CreateMacro(c.macro, BF.ICON, "#showtooltip", nil)
    BF.Update()
  end
  PickupMacro(id)
end

-- Buttons size themselves to their label; rows wrap to the panel width.
local CONTENT_W = 600
local function TextWidth(b)
  local fs = b.GetFontString and b:GetFontString()
  local w = fs and fs.GetStringWidth and fs:GetStringWidth()
  return (type(w) == "number" and w > 0) and w or 90
end
BF.TextWidth = TextWidth
BF.CONTENT_W = function() return CONTENT_W end

-- Lays out a list of buttons in rows. Returns the last row's first button and the number of rows.
function BF.LayoutButtons(buttons, anchor, yOff)
  local w = 90
  for _, b in ipairs(buttons) do w = math.max(w, TextWidth(b) + 26) end
  local perRow = math.max(1, math.floor((CONTENT_W + 3) / (w + 3)))
  local rowStart, last
  for i, b in ipairs(buttons) do
    b:SetSize(w, 22)
    b:ClearAllPoints()
    if i == 1 then b:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, yOff); rowStart = b
    elseif (i - 1) % perRow == 0 then b:SetPoint("TOPLEFT", rowStart, "BOTTOMLEFT", 0, -3); rowStart = b
    else b:SetPoint("LEFT", last, "RIGHT", 3, 0) end
    last = b
  end
  return rowStart, math.ceil(#buttons / perRow)
end

local content, usedHeight = nil, 0

local function Section(sec, anchor, yOff)
  local h = content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  h:SetText(sec.heading or "")              -- the page title already names the module
  h:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, yOff)
  local buttons, cats = {}, {}
  for i, c in ipairs(sec.cats) do cats[i] = c end
  if sec.sortBySpec then                       -- best for your class/spec first
    local pos = {}
    for i, c in ipairs(cats) do pos[c] = i end
    table.sort(cats, function(x, y)
      local rx, ry = BF.Rank(x.key), BF.Rank(y.key)
      if rx ~= ry then return rx < ry end
      return pos[x] < pos[y]
    end)
  end
  for _, c in ipairs(cats) do
    local b = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
    b:SetText(c.label)
    b:SetScript("OnClick", function() MakeOrPickup(c) end)
    b:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      GameTooltip:AddLine(c.macro)
      if c.tip then GameTooltip:AddLine(c.tip, .9, .9, .9, true) end
      local all = (BF.lastScan or BF.Scan())[sec.kind] or {}
      local pick = all[c.key]
      if sec.body and not pick then
        local body = sec.body(c, all)
        local id = body and tonumber(body:match("item:(%d+)[^\n]*$") or body:match("item:(%d+)"))
        pick = id and { id = id, v = 0 }
      end
      GameTooltip:AddLine(pick and ("Uses: " .. ((GetItemInfo(pick.id)) or ("item " .. pick.id)) .. (pick.v > 0 and (" (" .. pick.v .. ")") or "")) or ("No " .. c.label .. " " .. sec.noun .. " in your bags"), 1, 1, 1, true)
      local id = GetMacroIndexByName(c.macro)
      GameTooltip:AddLine((id and id > 0) and "Click to pick it up and drop it on a bar." or "Click to create it in your General macros and pick it up.", .7, .7, .7, true)
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    buttons[#buttons + 1] = b
  end
  local last, rows = BF.LayoutButtons(buttons, h, -4)
  usedHeight = usedHeight + 18 + rows * 25 + 12
  return last
end

-- A labelled text field with a status line and an optional button; used by Companion and Stable.
function BF.FieldRow(parent, anchor, opts)
  local label = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  label:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -6)
  label:SetText(opts.label)
  local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
  box:SetSize(240, 22)
  box:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 6, -4)
  box:SetAutoFocus(false)
  local status = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  status:SetPoint("TOPLEFT", box, "BOTTOMLEFT", -6, -4)
  status:SetWidth(CONTENT_W); status:SetJustifyH("LEFT")
  local function apply(text) status:SetText(opts.set(text) or "") end
  box:SetText(opts.get() or "")
  box:SetScript("OnEnterPressed", function(b) apply(b:GetText()); b:ClearFocus() end)
  box:SetScript("OnEditFocusLost", function(b) apply(b:GetText()) end)
  box:SetScript("OnEscapePressed", function(b) b:SetText(opts.get() or ""); b:ClearFocus() end)
  if opts.button then
    local btn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    btn:SetSize(140, 22)
    btn:SetPoint("LEFT", box, "RIGHT", 8, 0)
    btn:SetText(opts.button)
    btn:SetScript("OnClick", function() local v = opts.current(); if v then box:SetText(v); apply(v) else status:SetText(opts.noCurrent or "") end end)
  end
  status:SetText(opts.status and opts.status() or "")
  return status
end

function BF.AddHeight(px) usedHeight = usedHeight + px end
-- The "keep at least" numbers, one box per Pantry macro you have (Glow and Restock both show it).
-- Returns the last row and the height it took.
function BF.TargetGrid(p, anchor, onChange)
  local d = BF.StockDB()
  local rows, col, rowStart = 0, 0, nil
  local W = 190                                                   -- label 120 + box 40 + gap
  local perRow = math.max(1, math.floor(CONTENT_W / W))
  for _, sec in ipairs(BF.sections) do
    for _, c in ipairs(sec.kind and sec.cats or {}) do
      if HasMacro(c.macro) then
        local lbl = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        if not rowStart or col >= perRow then
          lbl:SetPoint("TOPLEFT", rowStart or anchor, "BOTTOMLEFT", 0, rowStart and -6 or -8)
          rowStart, col, rows = lbl, 0, rows + 1
        else
          lbl:SetPoint("TOPLEFT", rowStart, "TOPLEFT", col * W, 0)
        end
        lbl:SetWidth(120); lbl:SetJustifyH("LEFT"); lbl:SetText(c.macro)
        local box = CreateFrame("EditBox", nil, p, "InputBoxTemplate")
        box:SetSize(32, 20); box:SetAutoFocus(false); box:SetNumeric(true); box:SetMaxLetters(3)
        box:SetPoint("LEFT", lbl, 124, 0)
        box:SetText(tostring(BF.Target(sec, c)))
        local function apply(b) local n = tonumber(b:GetText()); if n then d.targets[c.macro] = n end; b:SetText(tostring(BF.Target(sec, c))); BF.Update(); if onChange then onChange() end end
        box:SetScript("OnEnterPressed", function(b) apply(b); b:ClearFocus() end)
        box:SetScript("OnEditFocusLost", apply)
        col = col + 1
      end
    end
  end
  if rows == 0 then
    rowStart = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    rowStart:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -6)
    rowStart:SetText("Create some Neutze's Pantry macros first (Neutze's Pantry needs to be installed).")
    rows = 1
  end
  return rowStart, rows * 22 + 8
end
-- True when some Pantry consumable module is installed (Glow, Restock and Best Buys work on them).
function BF.HasPantry()
  for _, sec in ipairs(BF.sections) do if sec.kind and sec.cats then return true end end
  return false
end


local specDD

-- Role shown next to the spec (derived from it, so there is only one thing to pick).
function BF.Role()
  local n = BF.SpecName()
  if n:find("Protection") or n:find("Bear") then return "Tank" end
  if n:find("Holy") or n:find("Restoration") or n:find("Discipline") then return "Healer" end
  return "Damage"
end

-- Each options page gets its own scroll frame; content/usedHeight are the page being built right now.
local function NewCanvas(frame)
  if not frame.scroll then
    frame.scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    frame.scroll:SetPoint("TOPLEFT", 0, -4)
    frame.scroll:SetPoint("BOTTOMRIGHT", -28, 4)
  end
  if frame.content then frame.content:Hide() end
  content = CreateFrame("Frame", nil, frame.scroll)
  frame.content = content
  local sw = frame.scroll.GetWidth and frame.scroll:GetWidth()
  NeutzePantryDB = NeutzePantryDB or {}
  if type(sw) == "number" and sw > 200 then CONTENT_W = math.floor(sw) - 40; NeutzePantryDB.optW = CONTENT_W end
  local fw = frame.GetWidth and frame:GetWidth()
  if type(fw) == "number" and fw > 200 then frame.builtW = fw; NeutzePantryDB.optFW = fw
  else frame.builtW = NeutzePantryDB.optFW end   -- built ahead (hidden): the width the options window had last time
  content:SetSize(CONTENT_W + 32, 1)
  frame.scroll:SetScrollChild(content)
  usedHeight = 70
end

local function Header(titleText, subText)
  local title = content:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
  title:SetPoint("TOPLEFT", 16, -12)
  title:SetText(titleText)
  local sub = content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
  sub:SetWidth(CONTENT_W); sub:SetJustifyH("LEFT")
  sub:SetText(subText)
  return sub
end

-- Class / spec dropdown (main page); picking a spec re-sorts every module page.
local function SpecRow(anchor)
  local sl = content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  sl:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -16)
  local _, cname = UnitClass("player")
  sl:SetText((UnitClass("player") or cname or "Class") .. " spec:")
  local role = content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  local function pick(i) BF.ApplySpec(i); BF.Update(); BF.Rebuild() end
  if UIDropDownMenu_Initialize then
    if not specDD then
      specDD = CreateFrame("Frame", "NeutzePantrySpecDropDown", content, "UIDropDownMenuTemplate")
      UIDropDownMenu_SetWidth(specDD, 160)
      UIDropDownMenu_Initialize(specDD, function()
        for i, sp in ipairs(BF.Specs()) do
          local info = UIDropDownMenu_CreateInfo()
          info.text, info.checked = sp[1], (sp[1] == BF.SpecName())
          info.func = function() CloseDropDownMenus(); pick(i) end
          UIDropDownMenu_AddButton(info)
        end
      end)
    end
    specDD:SetParent(content); specDD:Show()
    specDD:ClearAllPoints(); specDD:SetPoint("LEFT", sl, "RIGHT", -8, -2)
    UIDropDownMenu_SetText(specDD, BF.SpecName())
    role:SetPoint("LEFT", specDD, "RIGHT", 120, 2)
  else
    local b = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
    b:SetSize(170, 22); b:SetPoint("LEFT", sl, "RIGHT", 8, 0); b:SetText(BF.SpecName())
    b:SetScript("OnClick", function()
      local specs, cur = BF.Specs(), 0
      for i, sp in ipairs(specs) do if sp[1] == BF.SpecName() then cur = i end end
      pick(cur % math.max(1, #specs) + 1)
    end)
    role:SetPoint("LEFT", b, "RIGHT", 16, 0)
  end
  role:SetText("Role: |cffffffff" .. BF.Role() .. "|r")
  local note = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  note:SetPoint("TOPLEFT", sl, "BOTTOMLEFT", 0, -12)
  note:SetWidth(CONTENT_W); note:SetJustifyH("LEFT")
  note:SetText("Food, elixir, flask, potion, scroll and juju buttons are sorted best-first for this spec, \"Best for my spec\" eats the right food, and Weapon Buffs picks wizard oil for casters.")
  usedHeight = usedHeight + 60
  return note
end

local function SortedSections()
  local list = {}
  for _, sec in ipairs(BF.sections) do list[#list + 1] = sec end
  table.sort(list, function(a, b) return (a.display or a.order) < (b.display or b.order) end)
  return list
end
local function PageName(sec) return sec.page or sec.title end

-- First page: spec and role, and which module pages you have.
local function BuildMain(frame)
  NewCanvas(frame)
  local sub = Header("Neutze's Pantry", "Pick your spec here. Every module you have enabled has its own page below Neutze's Pantry on the left: click a button there to create its macro (General tab) and drop it on a bar. Turn modules on or off in the AddOns list.")
  local anchor = SpecRow(sub)
  local names = {}
  for _, sec in ipairs(SortedSections()) do if not sec.group then names[#names + 1] = PageName(sec) end end
  local l = content:CreateFontString(nil, "OVERLAY", #names > 0 and "GameFontHighlightSmall" or "GameFontRed")
  l:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -16)
  l:SetWidth(CONTENT_W); l:SetJustifyH("LEFT")
  l:SetText(#names > 0 and ("Your modules: " .. table.concat(names, ", ") .. ".") or "No Neutze's Pantry modules are enabled.")
  usedHeight = usedHeight + 40
  content:SetHeight(usedHeight + 40)
end

-- One page per module (section).
local function BuildSection(frame, sec)
  NewCanvas(frame)
  local text = sec.custom and "" or "Click a button to create its macro (General tab) and pick it up. Each macro always uses the best matching item in your bags; hover a button to see which."
  if sec.sortBySpec then text = text .. " Sorted best-first for |cffffffff" .. BF.SpecName() .. "|r (change it on the Neutze's Pantry page)." end
  local sub = Header(PageName(sec), text)
  local anchor
  if sec.custom then
    anchor = sec.custom(content, sub) or sub
    usedHeight = usedHeight + (sec.height or 70) + 12
  else
    anchor = Section(sec, sub, -14)
    if sec.extraUI then sec.extraUI(content, anchor) end
  end
  content:SetHeight(usedHeight + 40)
end

-- Pages build the first time they are shown. The options window can show a page before it has its final
-- size (the scroll area is then 0 px and stays blank), and a Lua error mid-build used to leave a page empty
-- for good. So: build one frame later, catch errors (report once, try again next time the page is shown),
-- and rebuild when the page gets its real width.
local built = {}            -- frame -> rebuild function, for pages that have been shown
-- How long each page took to build (ms), to find slow pages: /np timing.
BF.timing = {}
local function SafeBuild(frame, build)
  local t0 = debugprofilestop and debugprofilestop()
  local ok, err = pcall(build, frame)
  if t0 then
    local name = tostring(frame.name or "?")
    local t = BF.timing[name] or { n = 0, last = 0, max = 0 }
    t.n, t.last = t.n + 1, debugprofilestop() - t0
    t.max = math.max(t.max, t.last)
    t.wait = frame.waitedFrames
    BF.timing[name] = t
  end
  if ok then
    frame.built = true
    built[frame] = function() SafeBuild(frame, build) end
    if frame.scroll and frame.scroll.UpdateScrollChildRect then frame.scroll:UpdateScrollChildRect() end
  else
    frame.built = false
    if not frame.reported then
      frame.reported = true
      print("|cff66ccffNeutze's Pantry|r: the page \"" .. tostring(frame.name) .. "\" could not be built: " .. tostring(err))
    end
  end
end
local lazyPages = {}
local function Lazy(frame, build)
  frame.neutzeLazy = true
  lazyPages[#lazyPages + 1] = { frame = frame, build = build }
  -- The new options window shows a page before it has its size: build once the frame is wider than 200 px
  -- (checked every frame, for at most 3 frames), then refresh the scroll area a frame later so it draws at once.
  local function settle(self)
    C_Timer.After(0, function()
      if self.scroll then
        if self.scroll.UpdateScrollChildRect then self.scroll:UpdateScrollChildRect() end
        if self.scroll.SetVerticalScroll then self.scroll:SetVerticalScroll(0) end
      end
      if self.content then self.content:Show() end
    end)
  end
  local function try(self, n)
    local w = self.GetWidth and self:GetWidth()
    -- wait at most 3 frames for the real width (it used to be up to 60, a second of blank page); if it comes
    -- later, OnSizeChanged rebuilds the page once
    if (type(w) ~= "number" or w <= 200) and n < 3 then
      C_Timer.After(0, function() try(self, n + 1) end)
      return
    end
    self.pending = false
    self.waitedFrames = n
    SafeBuild(self, build)
    settle(self)
  end
  frame:SetScript("OnShow", function(self)
    if self.built and self.dirty then self.dirty = false; SafeBuild(self, build) end   -- changed while hidden
    if self.built then settle(self); return end
    if self.pending then return end
    self.pending = true
    C_Timer.After(0, function() try(self, 0) end)
  end)
  frame:SetScript("OnSizeChanged", function(self, w)
    if self.built and type(w) == "number" and w > 200 and math.abs(w - (self.builtW or 0)) > 20 then
      self.builtW = w
      SafeBuild(self, build)
      settle(self)
    end
  end)
end
Lazy(panel, BuildMain)
-- Rebuild the page you are looking at now; every other page rebuilds the next time it is shown. Rebuilding all
-- pages at once (Best Buys did that after each price scan) made opening the options stutter.
BF.Rebuild = function()
  for f, rebuild in pairs(built) do
    if f.IsVisible and f:IsVisible() then rebuild() else f.dirty = true end
  end
end

-- The Neutze's Pantry category only appears when something goes under it (a consumable module, Restock, Best
-- Buys), so a player with only Repair or Hush doesn't see an empty Pantry.
local mainRegistered = false
local function MainCategory()
  if mainRegistered then return category end
  mainRegistered = true
  if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
    category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
    Settings.RegisterAddOnCategory(category)
  elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(panel)
  end
  return category
end

-- More top-level categories beside Neutze's Pantry (the consumables), each registered at login only if it gets
-- a page: Self Buffs (sleeping bag, campfire, shouts, tracking), Glow (Alerts: button highlights, stock, restock)
-- and Neutze QoL (Companion, Stable, Macros, Hush, Repair). A section picks one with sec.group.
local GROUPS = {
  selfbuffs = { title = "Neutze's Self Buffs", text = "Buttons for the buffs you put on yourself. Each page is below Neutze's Self Buffs on the left." },
  glow      = { title = "Neutze's Glow", text = "How your buttons light up: golden when a buff runs out or a spell is ready, a border and a count when stock is low." },
  qol       = { title = "Neutze QoL", text = "Quality-of-life add-ons by Neutze (Repair, Hush, Companion, Stable, Macros). Each one has its own page below Neutze QoL on the left. Turn them on or off in the AddOns list." },
}
for _, g in pairs(GROUPS) do
  g.panel, g.names = CreateFrame("Frame"), {}
  g.panel.name = g.title
  Lazy(g.panel, function(frame)
    NewCanvas(frame)
    local sub = Header(g.title, g.text .. (BF.HasPantry() and " Food, potions and other consumables are under Neutze's Pantry." or ""))
    local l = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    l:SetPoint("TOPLEFT", sub, "BOTTOMLEFT", 0, -16)
    l:SetWidth(CONTENT_W); l:SetJustifyH("LEFT")
    l:SetText("Pages: " .. table.concat(g.names, ", ") .. ".")
    usedHeight = usedHeight + 40
    content:SetHeight(usedHeight + 40)
  end)
end
local function GroupCategory(g)
  if g.category ~= nil then return g.category end
  if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
    g.category = Settings.RegisterCanvasLayoutCategory(g.panel, g.panel.name)
    Settings.RegisterAddOnCategory(g.category)
  else
    g.category = false
    if InterfaceOptions_AddCategory then InterfaceOptions_AddCategory(g.panel) end
  end
  return g.category
end

SLASH_NEUTZEPANTRY1 = "/pantry"
SLASH_NEUTZEPANTRY2 = "/np"
SLASH_NEUTZEPANTRY3 = "/neutze"
SlashCmdList.NEUTZEPANTRY = function(msg)
  local word, rest = (msg or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
  if word ~= "" and BF.commands[word] then BF.commands[word](rest); return end
  if msg and msg:lower():find("list") then
    BF.Update()
    local best = BF.Scan()
    for _, sec in ipairs(BF.sections) do
      if sec.cats then print("|cff66ccffNeutze's Pantry|r — " .. sec.title .. ":") end
      for _, c in ipairs(sec.cats or {}) do
        local b = best[sec.kind][c.key]
        if b then print(string.format("  %s: %s (%d)", c.macro, (GetItemInfo(b.id)) or ("item "..b.id), b.v)) end
      end
    end
    return
  end
  BF.Open()
end

local openAfterCombat
function BF.Open()
  if InCombatLockdown() then                     -- the settings window is protected in combat
    if not openAfterCombat then
      openAfterCombat = CreateFrame("Frame")
      openAfterCombat:SetScript("OnEvent", function(self) self:UnregisterEvent("PLAYER_REGEN_ENABLED"); BF.Open() end)
    end
    openAfterCombat:RegisterEvent("PLAYER_REGEN_ENABLED")
    BF.Print("opens when you leave combat.")
    return
  end
  local cat, frame = mainRegistered and category, panel
  if not mainRegistered then                       -- no Pantry: open the first Neutze category there is
    for _, k in ipairs({ "glow", "selfbuffs", "qol" }) do
      local g = GROUPS[k]
      if g.category ~= nil then cat, frame = g.category, g.panel; break end
    end
  end
  if cat and Settings and Settings.OpenToCategory then Settings.OpenToCategory(cat:GetID())
  elseif InterfaceOptionsFrame_OpenToCategory then InterfaceOptionsFrame_OpenToCategory(frame); InterfaceOptionsFrame_OpenToCategory(frame) end
end

-- Sub-pages under "Neutze's Pantry": one per consumable module. Under the other categories (GROUPS): the Pantry
-- modules marked sec.group, and under "Neutze QoL" also Companion, Stable, Macros, Hush (BF.AddSubPage).
-- They are registered together at login, so the list is in module order whatever order the add-ons load in.
local queued, registered = {}, false
-- Every page (also those of Companion, Stable, Macros, Hush, which build themselves on first show): a frame and a
-- tenth of a second after it shows, tell its scroll areas their content changed, so a page draws on the first
-- open instead of only after going to another page and back.
local function SettleScrolls(frame)
  for _, child in ipairs({ frame:GetChildren() }) do
    if child.UpdateScrollChildRect then pcall(child.UpdateScrollChildRect, child) end
  end
end
local function Settle(frame)
  if frame.settleHooked then return end
  frame.settleHooked = true
  frame:HookScript("OnShow", function(self)
    C_Timer.After(0, function() SettleScrolls(self) end)
    C_Timer.After(0.1, function() SettleScrolls(self) end)
  end)
end
local function Timed(page)       -- pages that build themselves (Companion, Stable, Macros, Hush): time their OnShow
  local orig = page.GetScript and page:GetScript("OnShow")
  if not orig or page.neutzeTimed or not debugprofilestop then return end
  page.neutzeTimed = true
  page:SetScript("OnShow", function(self, ...)
    local t0 = debugprofilestop()
    orig(self, ...)
    local name = tostring(self.name or "?")
    local t = BF.timing[name] or { n = 0, last = 0, max = 0 }
    t.n, t.last = t.n + 1, debugprofilestop() - t0
    t.max = math.max(t.max, t.last)
    BF.timing[name] = t
  end)
end
local function Register(q)
  local page = q.page
  if not page.neutzeLazy then Timed(page) end
  Settle(page)
  local parent, cat = panel, nil
  local g = q.group and GROUPS[q.group]
  if g then
    parent, cat = g.panel, GroupCategory(g)
    g.names[#g.names + 1] = page.name
  else
    cat = MainCategory()
  end
  page.parent = parent.name                      -- old options window: nest under its category
  if cat and Settings and Settings.RegisterCanvasLayoutSubcategory then
    q.sub = Settings.RegisterCanvasLayoutSubcategory(cat, page, page.name)
  elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(page)
  end
end
local function Opener(q)
  return function()
    if q.sub and Settings and Settings.OpenToCategory then Settings.OpenToCategory(q.sub:GetID())
    elseif InterfaceOptionsFrame_OpenToCategory then InterfaceOptionsFrame_OpenToCategory(q.page); InterfaceOptionsFrame_OpenToCategory(q.page) end
  end
end
-- Returns a function that opens the page. The add-ons that call this are the QoL ones, so their pages go under
-- "Neutze QoL"; pass group "pantry" to put a page under Neutze's Pantry instead.
function BF.AddSubPage(page, order, group)
  local q = { page = page, order = order or 1000 + #queued, group = group ~= "pantry" and (group or "qol") or nil }
  if registered then Register(q) else queued[#queued + 1] = q end
  return Opener(q)
end
local function RegisterAll()
  if registered then return end
  for _, sec in ipairs(SortedSections()) do
    local f = CreateFrame("Frame")
    f.name = PageName(sec)
    Lazy(f, function(self) BuildSection(self, sec) end)
    queued[#queued + 1] = { page = f, order = sec.display or sec.order, group = sec.group }
  end
  table.sort(queued, function(x, y) return x.order < y.order end)
  for _, q in ipairs(queued) do Register(q) end
  registered = true
  -- Build every page ahead, one every 0.1 s some seconds after login and out of combat, at the width the options
  -- window had last time: opening a page then only shows it (Johannes: "can we cache so it's faster?").
  NeutzePantryDB = NeutzePantryDB or {}
  if NeutzePantryDB.optW then CONTENT_W = NeutzePantryDB.optW end
  local i = 0
  local function nextPage()
    i = i + 1
    local e = lazyPages[i]
    if not e then return end
    if InCombatLockdown() then i = i - 1; C_Timer.After(2, nextPage); return end
    if not e.frame.built and not e.frame.pending then SafeBuild(e.frame, e.build) end
    C_Timer.After(0.1, nextPage)
  end
  C_Timer.After(5, nextPage)
end
local login = CreateFrame("Frame")
login:RegisterEvent("PLAYER_LOGIN")
login:SetScript("OnEvent", RegisterAll)
