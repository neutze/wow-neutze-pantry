-- Neutze's Core (folder NeutzePantry): the shared base of every Neutze add-on. It owns the saved settings
-- (NeutzePantryDB, NeutzePantryCharDB), the options window, the bag scan, the stock counts and the helpers for the
-- Forever client. It does nothing visible on its own; the add-ons that need it are:
--  * Neutze's Pantry (NeutzePantry_Basics, _WellFed, _Elixirs, _Flasks, _Potions, _Protection, _Scrolls, _Juju,
--    _Runes, _WeaponBuffs, _Ammo, _Dynamite, _Alchemy, _PetFood): sections of macro buttons, each macro always using
--    the strongest matching item in your bags.
--  * Neutze's Glow, Restock, Best Buys, Self Buffs, Debuffs, Cooldowns, Repair, Junk, Hush, Cursor Fix, Companion, Stable: one job each.
NeutzePantry = NeutzePantry or {}
local BF = NeutzePantry
local _, ns = ...
local L = ns.L
-- Spec names stay English in the saved settings (they are keys); this shows them in the player's language.
function BF.SpecLabel(name) return L[name] end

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
  print("|cff66ccffNeutze's|r: " .. L["%s needs a newer Neutze's Core (%d, you have %d). Update Neutze's Core."]:format(title, version, BF.VERSION or 1))
  return false
end
-- Add-ons that used to be Pantry modules: if the old folder is still loaded, the new one stays off so the two never
-- run (or buy) twice, and says which folder to remove.
local IsLoaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
function BF.Replaces(title, old)
  if IsLoaded and IsLoaded(old) then
    print("|cff66ccffNeutze's|r: " .. L["%s is off because the old folder %s is still in Interface/AddOns. Remove that folder (it is replaced by %s)."]:format(title, old, title))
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
  sec.addon = sec.addon or BF.Caller()
  table.insert(BF.sections, sec)
  table.sort(BF.sections, function(a, b) return a.order < b.order end)
end

-- Icons in the options: every page below "Neutze's" shows the icon of the add-on it belongs to, in the list on the
-- left and next to the page title. The icon is the IconTexture of that add-on's TOC (the one the AddOns list shows);
-- a section or page can set its own with sec.icon / page.icon. Setting: NeutzePantryDB.optionIcons (default on;
-- false = names only), takes effect after /reload.
local GetMeta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
-- The add-on folder whose file called into Core, read from the call stack ("Interface/AddOns/<folder>/...").
function BF.Caller()
  local stack = debugstack and debugstack(1, 12, 0) or ""
  for folder in stack:gmatch("AddOns[/\\]([^/\\]+)[/\\]") do
    if folder ~= "NeutzePantry" then return folder end
  end
end
function BF.AddOnIcon(addon)
  if not addon or not GetMeta then return nil end
  local ok, tex = pcall(GetMeta, addon, "IconTexture")
  if ok and type(tex) == "string" and tex ~= "" then return tex end
end
function BF.IconsOn() return not (NeutzePantryDB and NeutzePantryDB.optionIcons == false) end
-- "|T...|t text". size 0 = the height of the text. Game icons (Interface\Icons) lose their border, like on a
-- button; add-on logos show whole.
function BF.IconText(tex, text, size)
  if type(tex) ~= "string" or tex == "" or not BF.IconsOn() then return text end
  size = size or 0
  local crop = tex:lower():find("interface[/\\]icons[/\\]") and ":0:0:64:64:5:59:5:59" or ""
  return "|T" .. tex .. ":" .. size .. ":" .. size .. crop .. "|t " .. text
end

local tip = CreateFrame("GameTooltip", "NeutzePantryScanTip", nil, "GameTooltipTemplate")
tip:SetOwner(WorldFrame, "ANCHOR_NONE")

local GetNumSlots = (C_Container and C_Container.GetContainerNumSlots) or GetContainerNumSlots
local function GetItemID(bag, slot)
  if C_Container and C_Container.GetContainerItemID then return C_Container.GetContainerItemID(bag, slot) end
  if C_Container and C_Container.GetContainerItemInfo then local i = C_Container.GetContainerItemInfo(bag, slot); return i and i.itemID end
  return GetContainerItemID and GetContainerItemID(bag, slot)
end

-- Every add-on recognizes items by English tooltip words ("use:", "requires level", "stamina", "elixir", ...). On a
-- client in another language the tooltip (and the item name) is first rewritten into those English words, so one set
-- of rules serves every language. Lua patterns, applied in order to the lowercased text: longer phrases first.
-- A language without a list is read as it is. To add one, copy the deDE list and translate the left side.
BF.TIP_WORDS = {
  deDE = {
    {"benutzen:", "use:"}, {"benötigt stufe", "requires level"}, {"herbeigezauberter gegenstand", "conjured item"},
    {"beim essen sitzen bleiben", "must remain seated while eating"}, {"beim trinken sitzen bleiben", "must remain seated while drinking"},
    {"sitzen bleiben", "remain seated"}, {"gut gesättigt", "well fed"}, {"%f[%a]satt%f[%A]", "well fed"},
    {"fügt ([%d%.]+) schaden pro sekunde hinzu", "adds %1 damage per second"}, {"schaden pro sekunde", "damage per second"},
    {"verursachte heilung", "healing done"}, {"heilzauber", "healing spells"}, {"magische effekte", "magical spells"},
    {"zauberschaden", "spell damage"},
    {"feuerzauber", "fire spell"}, {"frostzauber", "frost spell"}, {"schattenzauber", "shadow spell"},
    {"feuerschaden", "fire damage"}, {"frostschaden", "frost damage"}, {"schattenschaden", "shadow damage"},
    {"naturschaden", "nature damage"}, {"arkanschaden", "arcane damage"}, {"heiligschaden", "holy damage"},
    {"immun gegen betäubung", "immune to stun"}, {"immun gegen physisch", "immune to physical"}, {"immun", "immune"},
    {"unverwundbar", "invulnerable"}, {"bewegungseinschränkend", "movement impairing"}, {"betäub", "stun"},
    {"absorbiert", "absorbs"}, {"widerstand", "resistance"},
    {"gesundheitsstein", "healthstone"}, {"gesundheitsregeneration", "health regeneration"},
    {"maximale gesundheit", "maximum health"}, {"maximales mana", "maximum mana"}, {"gesundheit", "health"},
    {"alle 5 sek", "every 5 sec"}, {"(%d) sek%.", "%1 sec"}, {"stellt", "restores"},
    {"zugefügte[nr]?", "done"}, {"verursachte[nr]?%f[%A]", "done"}, {"verursacht", "deals "}, {"%f[%a]fügt", "inflicts"}, {"schaden", "damage"},
    {"angriffskraft", "attack power"}, {"stärke", "strength"}, {"beweglichkeit", "agility"}, {"ausdauer", "stamina"},
    {"intelligenz", "intellect"}, {"willenskraft", "spirit"}, {"rüstung", "armor"},
    {"angriffsgeschwindigkeit", "attack speed"}, {"angriffstempo", "attack speed"},
    {"zaubergeschwindigkeit", "casting speed"}, {"zaubertempo", "casting speed"},
    {"bewegungsgeschwindigkeit", "movement speed"}, {"bewegungstempo", "movement speed"}, {"lauftempo", "run speed"},
    {"kritische treffer", "critical strike"}, {"trefferwertung", "hit rating"}, {"trefferchance", "chance to hit"},
    {"%f[%a]wut", "rage"}, {"rülps", "belch"}, {"angeln", "fishing"}, {"erste hilfe", "first aid"},
    -- item names
    {"rolle de[rs]", "scroll of"}, {"elixier", "elixir"}, {"fläschchen", "flask"}, {"phiole", "vial"},
    {"öl de[rs]", "oil of"}, {"gebräu", "concoction"}, {"alchimist", "alchemist"}, {"schutz", "protection"},
    {"trank", "potion"}, {"verband", "bandage"}, {"pfeil", "arrow"},
    {"manaachat", "mana agate"}, {"manajade", "mana jade"}, {"manacitrin", "mana citrine"}, {"manarubin", "mana ruby"},
    {"manasmaragd", "mana emerald"},
    {"geweihter wetzstein", "consecrated sharpening stone"}, {"elementarwetzstein", "elemental sharpening stone"},
    {"wetzstein", "sharpening stone"}, {"gewichtsstein", "weightstone"},
    {"gesegnetes zauberöl", "blessed wizard oil"}, {"zauberöl", "wizard oil"}, {"manaöl", "mana oil"},
    {"frostöl", "frost oil"}, {"schattenöl", "shadow oil"},
    {"sofort wirkendes gift", "instant poison"}, {"tödliches gift", "deadly poison"}, {"wundgift", "wound poison"},
    {"verkrüppelndes gift", "crippling poison"}, {"gedankenbenebelndes gift", "mind-numbing poison"},
    {"dynamit", "dynamite"}, {"bombe", "bomb"}, {"granate", "grenade"}, {"pionier", "sapper"},
    {"sprengstoff", "explosive"}, {"landmine", "land mine"}, {"ladung", "charge"},
    {"dämonische rune", "demonic rune"}, {"dunkle rune", "dark rune"},
    {"juju%-", "juju "}, {"von zanza", "of zanza"}, {"feuerwasser", "firewater"}, {"winterkalmar", "winter squid"},
    {"%f[%a]roh[ers]*%f[%A]", "raw"}, {"gewürz", "spice"}, {"salz", "salt"}, {"mehl", "flour"},
  },
}
local tipWords = BF.TIP_WORDS[GetLocale()]
-- Lowercases a tooltip line or item name and, on a translated client, rewrites it into the English words above.
function BF.Normalize(s)
  s = s:lower()
  if not tipWords then return s end
  s = s:gsub("Ä", "ä"):gsub("Ö", "ö"):gsub("Ü", "ü")
  s = s:gsub("(%d)%.(%d%d%d)", "%1%2"):gsub("(%d),(%d)", "%1.%2")     -- 1.500 -> 1500, 4,5 -> 4.5
  for _, w in ipairs(tipWords) do s = s:gsub(w[1], w[2]) end
  return s
end
local Normalize = BF.Normalize

local function ReadTip()
  local first = _G["NeutzePantryScanTipTextLeft1"]
  local name = first and first:GetText() or ""
  local t = {}
  for i = 2, tip:NumLines() do
    local fs = _G["NeutzePantryScanTipTextLeft"..i]
    local s = fs and fs:GetText()
    if s then t[#t+1] = Normalize(s) end
  end
  return Normalize(name), table.concat(t, " ")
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
-- True for a value the client hides from add-ons in combat (Forever): compare or index none of those.
function BF.Secret(x) return issecretvalue ~= nil and x ~= nil and issecretvalue(x) or false end
function BF.Print(msg) print("|cff66ccffNeutze's Pantry|r: " .. msg) end
-- Each add-on prints under its own name, so Repair's line doesn't say Pantry.
function BF.Printer(title) return function(msg) print("|cff66ccff" .. title .. "|r: " .. msg) end end
-- Money as gold, silver and copper, each number in its coin's colour and with its coin icon ("1g 23s 45c"), never a bare copper number.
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

-- Never a consumable: recipes (their tooltip quotes the food they teach, "Recipe: Mudjaw Snapper" landed in the
-- Well Fed slot), quest items and keys. By item class, not by name.
local NOT_CONSUMABLE = { [9] = true, [12] = true, [13] = true }
-- Items the Pantry macros never use: your own list (/np ignore <item>, account-wide, NeutzePantryDB.ignore) and, if
-- you run Buffet, its ignore list too (setting NeutzePantryDB.useBuffetIgnore, default on).
function BF.IgnoreList()
  NeutzePantryDB = NeutzePantryDB or {}
  NeutzePantryDB.ignore = NeutzePantryDB.ignore or {}
  return NeutzePantryDB.ignore
end
local function Ignored(id)
  if BF.IgnoreList()[id] then return true end
  if NeutzePantryDB.useBuffetIgnore ~= false and BuffetDB and BuffetDB.ignoredItems and BuffetDB.ignoredItems[id] then return true end
  local class = BF.ItemClass(id)
  return class and NOT_CONSUMABLE[class] or false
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
    local part = sec.kind and sec.classify and sec.classify(name, text, use, deals, id)
    if part then local t = {}; Match(sec, part, name, id, t, 1); return sec, t, text end
  end
end

-- Reading a tooltip is the slow part of a bag scan, and the bags are scanned after every loot or purchase. The text
-- of an item doesn't change, so it is read once per item ID per session.
local textCache = {}
-- An item from what you typed after a slash command: a Shift-clicked link, an item ID, or a name (exact name of an
-- item in your bags, or one the game knows). Returns the item ID or nil. Shared by every list that takes items
-- (Pantry ignore list, Junk keep and sell lists), so they all take an item the same way.
function BF.ItemFromText(text)
  text = (text or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if text == "" then return end
  local id = tonumber(text:match("item:(%d+)")) or tonumber(text:match("^(%d+)$"))
  if id then return id end
  local name = text:lower():gsub("^%[", ""):gsub("%]$", "")
  for bag = 0, 4 do
    for slot = 1, (BF.GetNumSlots(bag) or 0) do
      local bid = GetItemID(bag, slot)
      local n = bid and GetItemInfo(bid)
      if n and n:lower() == name then return bid end
    end
  end
  local _, link = GetItemInfo(name)
  return link and tonumber(link:match("item:(%d+)")) or nil
end
-- One line per item of an { [id] = true } list, for chat: "Linen Cloth, Light Leather".
function BF.ItemListText(list)
  local names = {}
  for id in pairs(list or {}) do names[#names + 1] = (select(2, GetItemInfo(id))) or L["item %d"]:format(id) end
  table.sort(names)
  return #names > 0 and table.concat(names, ", ") or L["none"]
end

local function CachedText(id, bag, slot)
  local c = textCache[id]
  if c then return c[1], c[2] end
  local name, text = TooltipText(bag, slot)
  if name ~= "" and text ~= "" then textCache[id] = { name, text } end
  return name, text
end
function BF.Scan()
  BF.scanMissing = false
  local best = {}
  for _, sec in ipairs(BF.sections) do if sec.kind then best[sec.kind] = {} end end
  -- Only what you can use now: an item that needs a higher level is left out, so the macro takes the best one you
  -- can use. Setting: NeutzePantryDB.usableOnly (default on; false = ignore the level).
  local myLevel = (NeutzePantryDB and NeutzePantryDB.usableOnly == false) and math.huge or (UnitLevel("player") or 60)
  for bag = 0, 4 do
    for slot = 1, (GetNumSlots(bag) or 0) do
      local id = GetItemID(bag, slot)
      if id and not Ignored(id) then
        local name, text = CachedText(id, bag, slot)
        if text == "" then BF.scanMissing = true end   -- the game hasn't loaded this item yet: look again shortly
        local req = tonumber(text:match("requires level (%d+)"))
        local tooHigh = req and req > myLevel                     -- needs a higher level: skip it
        local p = text:find("use:", 1, true)
        local use = p and text:sub(p) or ""
        local deals = BF.has(use, "inflict", "damage to", "deals ")
        for _, sec in ipairs(tooHigh and {} or BF.sections) do
          local part = sec.classify and sec.classify(name, text, use, deals, id)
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
    return "#showtooltip\n/run print(\"|cff66ccffNeutze's Pantry|r: " .. L["nothing for %s in your bags"]:format(c.label) .. "\")"
  end
  local b = best[c.key]
  return b and ("#showtooltip\n/use item:" .. b.id)
           or ("#showtooltip\n/run print(\"|cff66ccffNeutze's Pantry|r: " .. L["no %s %s in your bags"]:format(c.label, sec.noun) .. "\")")
end

-- When a macro has nothing left to use, it shows an "empty" icon instead of the "?": for potions, elixirs, flasks,
-- oils, poisons and stones the icon of the lowest rank of that kind (Minor Healing Potion red, Minor Mana Potion blue,
-- Elixir of Minor Defense, ...), so you see at a glance what is missing; an empty vial or a
-- rough stone where no rank 1 is known, the Well Fed icon for food, else the icon of the item it used last, else one that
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
-- Rank 1 item of each category, by section kind and category key: its icon stands in for the empty one.
-- A category with no entry, or an item this client doesn't know, keeps the empty vial / rough stone.
local RANK1 = {
  basic      = { hppot = 118, mppot = 2455 },               -- Minor Healing Potion, Minor Mana Potion
  potion     = { rage = 5631, free = 5634, invul = 3387, speed = 2459, haste = 22838, sp = 22839, str = 22828, armor = 22849 },
  elixir     = { fire = 6373, frost = 17708, shadow = 9264, heal = 22825, sp = 9155, ap = 28102, agi = 2457, str = 2454,
                 hp = 2458, regen = 3382, armor = 5997, int = 3383,
                 mp5 = 22840, spi = 32067 },   -- regen: Weak Troll's Blood; mp5: Major Mageblood; spi: Draenic Wisdom
  -- No Stamina elixir and no Agility / Strength / Stamina / Intellect flask exists in this era: those keep the vial.
  flask      = { sp = 13512, hp = 13510, mana = 13511, res = 13513, immune = 13506, ap = 22854 },
  protection = { pfire = 6049, pfrost = 6050, pnature = 6052, pshadow = 6048, parcane = 13461, pholy = 6051 },
  weapon     = { sharp = 2862, sharpcrit = 18262, weight = 3239, wizard = 20744, manaoil = 20745, undead = 23123,
                 proc = 3829, instant = 6947, deadly = 2892, wound = 10918, crippling = 3775, mind = 5237 },
}
BF.RANK1 = RANK1
local function Rank1Icon(kind, key)
  local t = RANK1[kind]
  if not t then return end
  if key == "any" and kind == "potion" and BF.PotionOrder then       -- "Best for my class": its first choice
    for _, k in ipairs(BF.PotionOrder()) do
      local icon = t[k] and GetItemIcon(t[k])
      if icon then return icon end
    end
    return
  end
  return t[key] and GetItemIcon(t[key]) or nil
end
BF.Rank1Icon = Rank1Icon
function BF.NamedIcon(name)
  if name == "hppot" or name == "mppot" then
    return Rank1Icon("basic", name) or GetItemIcon(EMPTY_VIAL) or Tex("INV_Drink_06")
  end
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
  local r1 = Rank1Icon(sec.kind, k)
  if r1 then return r1 end
  if VIAL_KINDS[sec.kind] or k == "hppot" or k == "mppot" or (sec.kind == "weapon" and not STONE_KEYS[k]) then
    return GetItemIcon(EMPTY_VIAL) or Tex("INV_Drink_06")
  end
  if sec.kind == "weapon" then return GetItemIcon(ROUGH_STONE) or Tex("INV_Stone_01") end
  -- Well Fed food: the Well Fed buff icon; plain food: bread
  if sec.kind == "food" then return Tex("Spell_Misc_Food") end
  if sec.kind == "basic" and (k == "hp" or k == "food") then return BF.NamedIcon("food") end
  local last = BF.StockDB().last[c.macro]
  if last and GetItemIcon(last) then return GetItemIcon(last) end
  local name = (sec.kind == "basic" and BASIC_ICON[k]) or KIND_ICON[sec.kind] or "INV_Misc_Bag_08"
  return Tex(name)
end

-- Macro names are NP + module code + item (NPwfAP = Well Fed, Attack Power), so they sort by module.
-- No renaming of older macro names: a public add-on never renames or deletes a macro by its name alone.

-- Like Buffet: only macros you created (from the panel) are kept up to date.
-- The icon last written per macro: the game reports a macro's icon as a file number, and an icon set by name never
-- compares equal to it, which would write the same macro again on every bag change.
local iconSet = {}
function BF.Update()
  if InCombatLockdown() then return end
  local best = BF.Scan()
  BF.lastScan = best                         -- kept for tooltips and pages: they don't scan the bags again
  for _, sec in ipairs(BF.sections) do
    for _, c in ipairs(sec.cats or {}) do
      local idx = GetMacroIndexByName(c.macro)
      if idx and idx > 0 then
        local body, wants = BodyFor(sec, c, best[sec.kind])
        local icon = wants and BF.NamedIcon(wants) or BF.ICON
        if BF.IsEmptyBody(body) then          -- nothing left: no "?" icon, an empty one
          body = body:gsub("^#showtooltip[^\n]*\n", "")
          icon = BF.EmptyIcon(sec, c)
        end
        local _, oldIcon, oldBody = GetMacroInfo(idx)
        -- pcall: one macro the client refuses to edit must not stop the stock counts below (red borders)
        if oldBody ~= body or (icon ~= BF.ICON and oldIcon ~= icon and iconSet[c.macro] ~= icon) then
          if pcall(EditMacro, idx, c.macro, icon, body) then iconSet[c.macro] = icon end
        end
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
  BF.Print(#list == 0 and L["no page built yet: open some options pages first."] or L["page build times (slowest first):"])
  for _, e in ipairs(list) do
    print(string.format(L["  %s: last %.0f ms, slowest %.0f ms, built %d times, waited %s frames"], e.name, e.t.last, e.t.max, e.t.n, tostring(e.t.wait or 0)))
  end
  local t0 = debugprofilestop(); BF.Scan(); local scan = debugprofilestop() - t0
  print(string.format("  bag scan: %.0f ms", scan))
end
BF.BodyFor = function(sec, c, best) return BodyFor(sec, c, best) end

-- When the macros follow your bags, kept fast so a new food or potion shows at once. Before, every
-- bag change waited a fixed 2 s, and the end of a fight another 2 s. Now a bag change updates them on the next frame
-- (BAG_UPDATE_DELAYED already comes once after a batch of slot changes), at most five times a second while the bags
-- keep changing (looting, a vendor run), and the end of a fight updates them at once. In combat the game lets no
-- add-on edit a macro, so a change then is only remembered and done the moment the fight ends. The bag scan reads
-- each item's text once per session, so an update is cheap (/np timing shows the scan time).
local queued, dirty, lastRun, retries = false, false, 0, 0
local MIN_GAP = 0.2
local function RunNow()
  queued = false
  if InCombatLockdown() then dirty = true; return end
  dirty, lastRun = false, GetTime()
  BF.Update()
  if BF.scanMissing and retries < 5 then           -- an item the game hasn't loaded: again in half a second
    retries = retries + 1; queued = true; C_Timer.After(0.5, RunNow)
  elseif not BF.scanMissing then retries = 0 end
end
local function Soon(delay)
  if InCombatLockdown() then dirty = true; return end
  if queued then return end
  queued = true
  C_Timer.After(math.max(delay or 0, MIN_GAP - (GetTime() - lastRun)), RunNow)
end
BF.UpdateSoon = Soon
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("BAG_UPDATE_DELAYED")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")   -- weapon buffs and ammo depend on what you wield
ev:RegisterEvent("PLAYER_LEVEL_UP")            -- items that needed a higher level become usable
ev:SetScript("OnEvent", function(_, e)
  if e == "PLAYER_ENTERING_WORLD" then retries = 0; queued = false; Soon(1)  -- bags and items settle after loading
  elseif e == "PLAYER_REGEN_ENABLED" then retries = 0; RunNow()             -- fight over: at once, not 2 s later
  else Soon(0) end
end)

-- ---------- stock ----------
-- How many of each Pantry macro's item you carry against a "keep at least" target, for Glow (border and count)
-- and Restock (shopping list). Per character, in NeutzePantryCharDB.alerts (the name from when this was Alerts).
local DEFAULT_TARGET = {           -- by section kind, then by category key; 0 = no stock alert
  -- Food and drink: 1, so the button turns red when none is left but never orange while some is left (raise
  -- "Keep at least" on the Glow page for an orange running-low border; 0 = no border at all).
  basic  = { hp=1, mp=1, food=1, drink=1, hppot=5, mppot=5, stone=1, gem=1, bandage=10 },
  food   = 10, elixir = 5, flask = 2, ammo = 200, petfood = 10, scroll = 0, rune = 0, juju = 0, protection = 0, weapon = 1,
}
function BF.StockDB()
  NeutzePantryCharDB = NeutzePantryCharDB or {}
  local d = NeutzePantryCharDB.alerts
  if not d then
    local _, class = UnitClass("player")
    d = { buff = { food=true, elixir=true, flask=false }, minutes = 0, glowV = 3, chat = false, sound = false, resting = false,
          restock = { drink = { on=false, stacks=2 }, food = { on=false, stacks=1 }, ammo = { on=false, stacks=3 } },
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
-- The scan entry a macro counts: its own category, except the Basics auto macros (Health / Mana), which count food and
-- drink. Only for Basics: Elixirs and Flasks have a "hp" category of their own (maximum health), and mapping that to
-- "food" counted 0 of them with a full stack in the bags.
local function StockKey(sec, c)
  return (sec and sec.kind == "basic" and STOCK_KEY[c.key]) or c.key
end
BF.StockKey = StockKey
local warned, firstStock = {}, true            -- macro -> count at the last check (no warning on the first one)
BF.stock, BF.shopping = {}, {}                 -- macro -> { stock = "low"|"empty"|nil, n }; list of { macro, label, have, want, id }

local function ItemName(id) return id and ((GetItemInfo(id)) or L["item %d"]:format(id)) or "?" end
BF.ItemName = ItemName

local function MacroItem(name)
  local i = GetMacroIndexByName(name)
  if not i or i == 0 then return end
  local _, _, body = GetMacroInfo(i)
  -- The first item the macro uses, on any line. Before, only an item on the LAST line counted, so the weapon
  -- macro (its last line is "/click StaticPopup1Button1") was red with 15 stones in the bags.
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
        local key = StockKey(sec, c)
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
          elseif used and StockKey(sec, c) == c.key then kind, fallback = "empty", used end   -- eating another stat's food
        end
        if not kind and have < want then kind = (have == 0) and "empty" or "low" end
        state[c.macro] = { stock = kind, n = have, sec = sec }
        if have < want then
          shopping[#shopping + 1] = { macro=c.macro, label=c.label, have=have, want=want, id=d.last[c.macro], fallback=fallback }
        end
        -- chat warning when you use the last one / run out
        if d.chat and d.lastOne ~= false and e and have <= 1 and not firstStock and (warned[c.macro] or 99) > have and not InCombatLockdown() then
          BF.Print((have == 1 and L["last %s (%s)."] or L["out of %s (%s)."]):format("|cffffd100" .. ItemName(e.id) .. "|r", c.macro))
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
    local note = s.fallback and ("  " .. L["(using %s meanwhile)"]:format(ItemName(s.fallback))) or ""
    lines[#lines + 1] = string.format(L["%s %s: %d / %d, buy %d%s%s"], s.macro, s.label, s.have, s.want, s.want - s.have, what, note)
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
    if GetNumMacros() >= (MAX_ACCOUNT_MACROS or 120) then print("|cff66ccffNeutze's Pantry|r: " .. L["your General macro tab is full."]); return end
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
      GameTooltip:AddLine(pick and (L["Uses: %s"]:format((GetItemInfo(pick.id)) or L["item %d"]:format(pick.id)) .. (pick.v > 0 and (" (" .. pick.v .. ")") or "")) or L["No %s %s in your bags"]:format(c.label, sec.noun), 1, 1, 1, true)
      local id = GetMacroIndexByName(c.macro)
      GameTooltip:AddLine((id and id > 0) and L["Click to pick it up and drop it on a bar."] or L["Click to create it in your General macros and pick it up."], .7, .7, .7, true)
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
    rowStart:SetText(L["Create some Neutze's Pantry macros first (Neutze's Pantry needs to be installed)."])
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

-- Role shown next to the spec (derived from it, so there is only one thing to pick). Spec names are English keys;
-- the role comes back in English ("Tank", "Healer", "Damage"), shown through L.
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

local function Header(titleText, subText, icon)
  local title = content:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
  title:SetPoint("TOPLEFT", 16, -12)
  title:SetText(BF.IconText(icon, titleText, 22))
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
  sl:SetText(L["%s spec:"]:format(UnitClass("player") or cname or L["Class"]))
  local role = content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  local function pick(i) BF.ApplySpec(i); BF.Update(); BF.Rebuild() end
  if UIDropDownMenu_Initialize then
    if not specDD then
      specDD = CreateFrame("Frame", "NeutzePantrySpecDropDown", content, "UIDropDownMenuTemplate")
      UIDropDownMenu_SetWidth(specDD, 160)
      UIDropDownMenu_Initialize(specDD, function()
        for i, sp in ipairs(BF.Specs()) do
          local info = UIDropDownMenu_CreateInfo()
          info.text, info.checked = L[sp[1]], (sp[1] == BF.SpecName())
          info.func = function() CloseDropDownMenus(); pick(i) end
          UIDropDownMenu_AddButton(info)
        end
      end)
    end
    specDD:SetParent(content); specDD:Show()
    specDD:ClearAllPoints(); specDD:SetPoint("LEFT", sl, "RIGHT", -8, -2)
    UIDropDownMenu_SetText(specDD, L[BF.SpecName()])
    role:SetPoint("LEFT", specDD, "RIGHT", 120, 2)
  else
    local b = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
    b:SetSize(170, 22); b:SetPoint("LEFT", sl, "RIGHT", 8, 0); b:SetText(L[BF.SpecName()])
    b:SetScript("OnClick", function()
      local specs, cur = BF.Specs(), 0
      for i, sp in ipairs(specs) do if sp[1] == BF.SpecName() then cur = i end end
      pick(cur % math.max(1, #specs) + 1)
    end)
    role:SetPoint("LEFT", b, "RIGHT", 16, 0)
  end
  role:SetText(L["Role: %s"]:format("|cffffffff" .. L[BF.Role()] .. "|r"))
  local note = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  note:SetPoint("TOPLEFT", sl, "BOTTOMLEFT", 0, -12)
  note:SetWidth(CONTENT_W); note:SetJustifyH("LEFT")
  note:SetText(L["Food, elixir, flask, potion, scroll and juju buttons are sorted best-first for this spec, \"Best for my spec\" eats the right food, and Weapon Buffs picks wizard oil for casters."])
  usedHeight = usedHeight + 60
  return note
end

-- Page order and which pages show, both settings (for example: elixirs after the basics, then weapon stones,
-- protection, battle potions, scrolls, and ammunition only for hunters):
--  * NeutzePantryDB.pageOrder = { "basic", "elixir", ... } (section kinds): listed pages first, in that order, the
--    rest after them in their usual order. Set with /np order <kinds> (/np order reset); takes effect after /reload.
--  * NeutzePantryDB.pageClass = { ammo = "HUNTER" }: that page only shows for that class (its macros keep working).
local function Display(sec)
  local order = NeutzePantryDB and NeutzePantryDB.pageOrder
  if type(order) == "table" and sec.kind then
    for i, k in ipairs(order) do if k == sec.kind then return i end end
  end
  return 100 + (sec.display or sec.order)
end
BF.Display = Display
local function Shown(sec)
  local only = NeutzePantryDB and type(NeutzePantryDB.pageClass) == "table" and sec.kind and NeutzePantryDB.pageClass[sec.kind]
  if not only then return true end
  local _, class = UnitClass("player")
  return class == only
end
local function SortedSections()
  local list = {}
  for _, sec in ipairs(BF.sections) do if Shown(sec) then list[#list + 1] = sec end end
  table.sort(list, function(a, b) return Display(a) < Display(b) end)
  return list
end
BF.commands = BF.commands or {}
BF.commands.order = function(rest)
  NeutzePantryDB = NeutzePantryDB or {}
  if rest == "reset" then NeutzePantryDB.pageOrder = nil
  elseif rest ~= "" then
    local t = {}
    for k in rest:gmatch("%S+") do t[#t + 1] = k end
    NeutzePantryDB.pageOrder = t
  end
  local kinds = {}
  for _, sec in ipairs(SortedSections()) do if sec.kind then kinds[#kinds + 1] = sec.kind .. " (" .. (sec.page or sec.title) .. ")" end end
  BF.Print(L["page order: %s"]:format(table.concat(kinds, ", ")) .. (rest ~= "" and (" " .. L["(after /reload)"]) or ""))
end
-- /np ignore <item>: the Pantry macros skip it (again to take it back); /np ignore lists them; /np ignore clear.
BF.commands.ignore = function(rest)
  local list = BF.IgnoreList()
  if rest == "" then BF.Print(L["ignored by the Pantry macros: %s. /np ignore <item> adds or removes one."]:format(BF.ItemListText(list))); return end
  if rest == "clear" then wipe(list); BF.Print(L["ignore list cleared."]); BF.UpdateSoon(); return end
  local id = BF.ItemFromText(rest)
  if not id then BF.Print(L["no item \"%s\" found. Shift-click the item into the chat line after /np ignore."]:format(rest)); return end
  list[id] = (not list[id]) or nil
  BF.Print((list[id] and L["%s is ignored by the Pantry macros now."] or L["%s is used by the Pantry macros again."]):format(select(2, GetItemInfo(id)) or L["item %d"]:format(id)))
  BF.UpdateSoon()
end

-- An Auctionator shopping list from { { id = itemID, qty = n }, ... }: the list is made or replaced under that name.
-- Returns the number of items, or nil and why not. Used by Best Buys (Restock has its own for its shopping list).
function BF.AuctionatorList(listName, items)
  local A = Auctionator and Auctionator.API and Auctionator.API.v1
  if not (A and A.CreateShoppingList) then return nil, L["Auctionator is not installed."], "noauctionator" end
  local terms = {}
  for _, it in ipairs(items) do
    local name = it.id and GetItemInfo(it.id)
    if name then
      local term
      if A.ConvertToSearchString then
        local ok, t = pcall(A.ConvertToSearchString, listName, { searchString = name, isExact = true, quantity = math.max(1, it.qty or 1) })
        if ok then term = t end
      end
      terms[#terms + 1] = term or ('"' .. name .. '"')
    end
  end
  if #terms == 0 then return nil, L["nothing to buy."], "empty" end
  local ok, err = pcall(A.CreateShoppingList, listName, listName, terms)
  if not ok then return nil, L["Auctionator said: %s"]:format(tostring(err)), "error" end
  return #terms
end

local function PageName(sec) return sec.page or sec.title end
local function SectionIcon(sec) return sec.icon or BF.AddOnIcon(sec.addon) end

-- First page: spec and role, and which module pages you have.
local function BuildMain(frame)
  NewCanvas(frame)
  local sub = Header("Neutze's Pantry", L["Pick your spec here. Every module you have enabled has its own page below Neutze's on the left: click a button there to create its macro (General tab) and drop it on a bar. Turn modules on or off in the AddOns list."], BF.AddOnIcon("NeutzePantry"))
  local anchor = SpecRow(sub)
  local names = {}
  for _, sec in ipairs(SortedSections()) do if not sec.group then names[#names + 1] = PageName(sec) end end
  local l = content:CreateFontString(nil, "OVERLAY", #names > 0 and "GameFontHighlightSmall" or "GameFontRed")
  l:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -16)
  l:SetWidth(CONTENT_W); l:SetJustifyH("LEFT")
  l:SetText(#names > 0 and L["Your modules: %s."]:format(table.concat(names, ", ")) or L["No Neutze's Pantry modules are enabled."])
  usedHeight = usedHeight + 40
  -- the ignore list: items no Pantry macro uses
  local ig = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  ig:SetPoint("TOPLEFT", l, "BOTTOMLEFT", 0, -12)
  ig:SetWidth(CONTENT_W); ig:SetJustifyH("LEFT")
  ig:SetText(L["Never used by the macros: %s. Type %s and Shift-click an item to add it (again to take it back)."]:format(BF.ItemListText(BF.IgnoreList()), "|cffffd100/np ignore|r"))
  frame:HookScript("OnShow", function() ig:SetText(L["Never used by the macros: %s. Type %s and Shift-click an item to add it (again to take it back)."]:format(BF.ItemListText(BF.IgnoreList()), "|cffffd100/np ignore|r")) end)
  local bcb = CreateFrame("CheckButton", nil, content, "UICheckButtonTemplate")
  bcb:SetSize(24, 24); bcb:SetPoint("TOPLEFT", ig, "BOTTOMLEFT", -4, -4)
  if type(bcb.text) == "table" and bcb.text.SetText then bcb.text:SetText("") end
  local bt = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  bt:SetPoint("LEFT", bcb, "RIGHT", 2, 0); bt:SetText(L["Also skip what Buffet's ignore list holds (when Buffet is installed)"])
  bcb:SetChecked(NeutzePantryDB.useBuffetIgnore ~= false)
  bcb:SetScript("OnClick", function(self) NeutzePantryDB.useBuffetIgnore = self:GetChecked() and true or false; BF.UpdateSoon() end)
  BF.Native(bcb, bt)
  usedHeight = usedHeight + 70
  content:SetHeight(usedHeight + 40)
end

-- One page per module (section).
local function BuildSection(frame, sec)
  NewCanvas(frame)
  local text = sec.custom and "" or L["Click a button to create its macro (General tab) and pick it up. Each macro always uses the best matching item in your bags; hover a button to see which."]
  if sec.sortBySpec then text = text .. " " .. L["Sorted best-first for %s (change it on the Neutze's Pantry page)."]:format("|cffffffff" .. L[BF.SpecName()] .. "|r") end
  local sub = Header(PageName(sec), text, SectionIcon(sec))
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
      print("|cff66ccffNeutze's Pantry|r: " .. L["the page \"%s\" could not be built: %s"]:format(tostring(frame.name), tostring(err)))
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

-- One entry in the AddOns list, "Neutze's": every page of every Neutze add-on sits below
-- it, Pantry first, then Glow, Self Buffs and the quality-of-life ones. Before, there were four top-level entries.
local top = CreateFrame("Frame")
top.name = "Neutze's"
local topCategory, topRegistered = nil, false
local function TopCategory()
  if topRegistered then return topCategory end
  topRegistered = true
  if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
    topCategory = Settings.RegisterCanvasLayoutCategory(top, top.name)
    Settings.RegisterAddOnCategory(topCategory)
  elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(top)
  end
  return topCategory
end
-- The Pantry page only appears when something goes under it (a consumable module, Restock, Best Buys), so a
-- player with only Repair or Hush doesn't see an empty Pantry.
local mainRegistered = false
local function MainCategory()
  if mainRegistered then return category end
  mainRegistered = true
  local t = TopCategory()
  panel.parent = top.name
  if t and Settings and Settings.RegisterCanvasLayoutSubcategory then
    category = Settings.RegisterCanvasLayoutSubcategory(t, panel, BF.IconText(BF.AddOnIcon("NeutzePantry"), panel.name))
  elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(panel)
  end
  return category
end

-- The kinds of pages, in the order they are listed below "Neutze's". A section picks one with sec.group; no
-- group = a Pantry consumable page. The "Neutze's" page itself lists them all.
local GROUPS = {
  pantry    = { rank = 1, title = "Pantry", text = L["food, potions, elixirs and the other consumable macros"] },
  glow      = { rank = 2, title = L["Glow"], text = L["how your buttons light up: golden when a buff runs out or a spell is ready, a border and a count when stock is low"] },
  selfbuffs = { rank = 3, title = L["Self Buffs"], text = L["the buffs you put on yourself and the debuffs on your target"] },
  qol       = { rank = 4, title = L["Quality of life"], text = L["Repair, Junk, Hush, Companion, Stable, Cursor Fix"] },
}
for _, g in pairs(GROUPS) do g.names = {} end
Lazy(top, function(frame)
  NewCanvas(frame)
  local prev = Header("Neutze's", L["Small add-ons by Neutze; each one does one thing and can be switched on or off in the AddOns list. Their pages are below this one on the left. /np opens this window."], BF.AddOnIcon("NeutzePantry"))
  for _, k in ipairs({ "pantry", "glow", "selfbuffs", "qol" }) do
    local g = GROUPS[k]
    if #g.names > 0 then
      local l = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      l:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -12)
      l:SetWidth(CONTENT_W); l:SetJustifyH("LEFT")
      l:SetText("|cffffd100" .. g.title .. "|r (" .. g.text .. "): " .. table.concat(g.names, ", ") .. ".")
      prev = l
      usedHeight = usedHeight + 40
    end
  end
  local cb = CreateFrame("CheckButton", nil, content, "UICheckButtonTemplate")
  cb:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", -2, -14)
  local t = cb.Text or cb.text
  if not t then t = cb:CreateFontString(nil, "ARTWORK", "GameFontHighlight"); t:SetPoint("LEFT", cb, "RIGHT", 2, 0) end
  t:SetText(L["Show each add-on's icon in the options (after /reload)"])
  cb:SetChecked(BF.IconsOn())
  cb:SetScript("OnClick", function(self)
    NeutzePantryDB = NeutzePantryDB or {}
    NeutzePantryDB.optionIcons = self:GetChecked() and true or false
    BF.Print(self:GetChecked() and L["icons in the options are on after /reload."] or L["icons in the options are off after /reload."])
  end)
  BF.Native(cb, t)
  usedHeight = usedHeight + 40
  content:SetHeight(usedHeight + 40)
end)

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
      if sec.cats then print("|cff66ccffNeutze's Pantry|r, " .. sec.title .. ":") end
      for _, c in ipairs(sec.cats or {}) do
        local b = sec.kind and best[sec.kind] and best[sec.kind][c.key]
        if b then print(string.format("  %s: %s (%d)", c.macro, (GetItemInfo(b.id)) or L["item %d"]:format(b.id), b.v)) end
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
    BF.Print(L["opens when you leave combat."])
    return
  end
  local cat, frame = mainRegistered and category, panel
  if not mainRegistered then cat, frame = TopCategory(), top end   -- no Pantry: the "Neutze's" page
  if cat and Settings and Settings.OpenToCategory then Settings.OpenToCategory(cat:GetID())
  elseif InterfaceOptionsFrame_OpenToCategory then InterfaceOptionsFrame_OpenToCategory(frame); InterfaceOptionsFrame_OpenToCategory(frame) end
end

-- Sub-pages under "Neutze's": the Pantry page and one per consumable module, then the pages marked sec.group (GROUPS
-- order), and the quality-of-life add-ons' own pages: Companion, Stable, Macros, Hush, Cursor Fix (BF.AddSubPage).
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
  local g = GROUPS[q.group or "pantry"] or GROUPS.qol
  if not q.group then MainCategory() end           -- the Pantry page goes in before its first module page
  local cat = TopCategory()
  local icon = q.icon or page.icon or BF.AddOnIcon(q.addon)
  g.names[#g.names + 1] = BF.IconText(icon, page.name)
  page.parent = top.name                         -- old options window: nest under "Neutze's"
  if cat and Settings and Settings.RegisterCanvasLayoutSubcategory then
    q.sub = Settings.RegisterCanvasLayoutSubcategory(cat, page, BF.IconText(icon, page.name))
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
-- Returns a function that opens the page. The add-ons that call this are the QoL ones, so their pages are listed
-- with them; pass group "pantry" to list a page with the Pantry pages instead.
function BF.AddSubPage(page, order, group)
  local q = { page = page, order = order or 1000 + #queued, group = group ~= "pantry" and (group or "qol") or nil,
              addon = BF.Caller() }
  if registered then Register(q) else queued[#queued + 1] = q end
  return Opener(q)
end
local function RegisterAll()
  if registered then return end
  for _, sec in ipairs(SortedSections()) do
    local f = CreateFrame("Frame")
    f.name = PageName(sec)
    Lazy(f, function(self) BuildSection(self, sec) end)
    queued[#queued + 1] = { page = f, order = Display(sec), group = sec.group, icon = SectionIcon(sec) }
  end
  local function rank(q) local g = GROUPS[q.group or "pantry"]; return g and g.rank or 4 end
  table.sort(queued, function(x, y)
    if rank(x) ~= rank(y) then return rank(x) < rank(y) end
    return x.order < y.order
  end)
  for _, q in ipairs(queued) do Register(q) end
  registered = true
  -- Build every page ahead, one every 0.1 s some seconds after login and out of combat, at the width the options
  -- window had last time: opening a page then only shows it (so pages open faster).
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
-- ---------- first-run setup ----------
-- An add-on that changes what happens at a vendor (Junk, Repair, Restock) asks once, in its own small window, what
-- your standard is. Your answer is account-wide (NeutzePantryDB.setup[key]) and every character takes it over at its
-- next login (NeutzePantryCharDB.setupSeen[key]); a character keeps any later change on its options page until you
-- save a new standard. "Later" asks again at the next login. Each options page has a button to open it again, and
-- /np setup <name> does too.
-- An add-on registers: { key, title, intro, build = function(ui) ... return collect end, apply = function(values) }.
-- build adds its controls with ui:Check(text, on), ui:Radio(options, value), ui:Number(text, n) and ui:Text(text),
-- each returning a function that reads the control; collect() returns the values to save (a plain table).
BF.setups = BF.setups or {}
function BF.RegisterSetup(s)
  BF.setups[#BF.setups + 1] = s
  table.sort(BF.setups, function(x, y) return (x.order or 50) < (y.order or 50) end)   -- glows, vendor, the rest
end
local setupFrame, setupQueue = nil, {}
local function SetupDB()
  NeutzePantryDB = NeutzePantryDB or {}; NeutzePantryCharDB = NeutzePantryCharDB or {}
  NeutzePantryDB.setup = NeutzePantryDB.setup or {}
  NeutzePantryCharDB.setupSeen = NeutzePantryCharDB.setupSeen or {}
  return NeutzePantryDB.setup, NeutzePantryCharDB.setupSeen
end
local function Copy(t) local c = {}; for k, v in pairs(t) do c[k] = type(v) == "table" and Copy(v) or v end; return c end
local function SetupFor(key) for _, s in ipairs(BF.setups) do if s.key == key then return s end end end
local ShowNextSetup
local function BuildSetup(s)
  local f = setupFrame
  if not f then
    f = CreateFrame("Frame", "NeutzeSetupFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetSize(440, 200); f:SetPoint("CENTER", 0, 80); f:SetFrameStrata("DIALOG")
    f:EnableMouse(true); f:SetMovable(true); f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
    if f.SetBackdrop then
      f:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background", edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 32, insets = { left = 11, right = 12, top = 12, bottom = 11 } })
    end
    f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); f.title:SetPoint("TOP", 0, -18)
    f.save = CreateFrame("Button", nil, f, "UIPanelButtonTemplate"); f.save:SetSize(170, 24); f.save:SetPoint("BOTTOMRIGHT", -20, 18)
    f.later = CreateFrame("Button", nil, f, "UIPanelButtonTemplate"); f.later:SetSize(100, 24); f.later:SetPoint("RIGHT", f.save, "LEFT", -8, 0)
    f.save:SetText(L["Save as my standard"]); f.later:SetText(L["Later"])
    f.later:SetScript("OnClick", function() f:Hide() end)
    -- Closing it any way (Later, Escape, Save) shows the next waiting window.
    f:SetScript("OnHide", function() if f.body then f.body:Hide() end; C_Timer.After(0, ShowNextSetup) end)
    tinsert(UISpecialFrames, "NeutzeSetupFrame")          -- Escape closes it, like "Later"
    setupFrame = f
  end
  if f.body then f.body:Hide() end
  local body = CreateFrame("Frame", nil, f); body:SetPoint("TOPLEFT", 24, -46); body:SetSize(392, 10)
  f.body = body
  f.title:SetText(s.title)
  local y = 0
  local ui = {}
  local function place(region, h) region:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -y); y = y + h end
  function ui:Text(text, font)
    local fs = body:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    fs:SetWidth(392); fs:SetJustifyH("LEFT"); fs:SetText(text)
    place(fs, (fs:GetStringHeight() or 12) + 8)
    return fs
  end
  function ui:Check(text, on)
    local cb = CreateFrame("CheckButton", nil, body, "UICheckButtonTemplate"); cb:SetSize(24, 24)
    if type(cb.text) == "table" and cb.text.SetText then cb.text:SetText("") end
    local fs = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); fs:SetPoint("LEFT", cb, "RIGHT", 2, 0)
    fs:SetWidth(360); fs:SetJustifyH("LEFT"); fs:SetText(text)
    cb:SetChecked(on and true or false); cb:SetScript("OnClick", function() end); BF.Native(cb, fs)
    local th = fs:GetStringHeight() or 12
    place(cb, math.max(26, th + 12))                  -- a long label wraps onto a second line
    return function() return cb:GetChecked() and true or false end, cb
  end
  function ui:Radio(options, value)                 -- options: { { key, text }, ... }
    local radios, chosen = {}, value
    for i, o in ipairs(options) do
      local r = CreateFrame("CheckButton", nil, body, "UIRadioButtonTemplate"); r:SetSize(16, 16)
      local fs = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); fs:SetPoint("LEFT", r, "RIGHT", 4, 0); fs:SetText(o[2])
      r:SetChecked(o[1] == chosen)
      r:SetScript("OnClick", function() chosen = o[1]; for j, x in ipairs(radios) do x:SetChecked(options[j][1] == chosen) end end)
      BF.Native(r, fs)
      r:SetPoint("TOPLEFT", body, "TOPLEFT", 6, -y); y = y + 20
      radios[i] = r
    end
    y = y + 4
    return function() return chosen end
  end
  function ui:Number(text, n, max)
    local get, cb = ui:Check(text, n and n > 0)
    local box = CreateFrame("EditBox", nil, body, "InputBoxTemplate")
    box:SetSize(32, 20); box:SetAutoFocus(false); box:SetNumeric(true); box:SetMaxLetters(2)
    box:SetPoint("LEFT", cb, "LEFT", 220, 0); box:SetText(tostring((n and n > 0) and n or 1))
    box:SetScript("OnEnterPressed", function(b) b:ClearFocus() end)
    return function()
      local v = math.min(tonumber(box:GetText()) or 0, max or 99)
      return get() and v > 0 and v or 0
    end
  end
  if s.intro then ui:Text(s.intro) end
  local collect = s.build(ui)
  body:SetHeight(y)
  f:SetHeight(y + 46 + 56)
  f.save:SetScript("OnClick", function()
    local std, seen = SetupDB()
    local values = collect()
    values.v = ((std[s.key] and std[s.key].v) or 0) + 1
    std[s.key] = values
    pcall(s.apply, Copy(values))
    seen[s.key] = values.v
    BF.Printer("Neutze's")(L["%s: saved as your standard. Your other characters take it over at their next login."]:format(s.title))
    f:Hide()
  end)
  f:Show()
end
ShowNextSetup = function()
  if setupFrame and setupFrame:IsShown() then return end
  local s = table.remove(setupQueue, 1)
  if not s then return end
  if InCombatLockdown() then table.insert(setupQueue, 1, s); C_Timer.After(5, ShowNextSetup); return end
  local ok, err = pcall(BuildSetup, s)
  if not ok then BF.Print("setup " .. tostring(s.key) .. ": " .. tostring(err)); ShowNextSetup() end
end
function BF.OpenSetup(key)
  local s = SetupFor(key)
  if not s then return false end
  if setupFrame and setupFrame:IsShown() then setupFrame:Hide() end
  table.insert(setupQueue, 1, s); ShowNextSetup()
  return true
end
-- At login (after private presets have run): take over a newer standard; ask for a missing one.
local function CheckSetups()
  local std, seen = SetupDB()
  for _, s in ipairs(BF.setups) do
    local v = std[s.key]
    if v == nil then
      if not NeutzePantryDB.setupOff then setupQueue[#setupQueue + 1] = s end   -- /np setup off: never ask
    elseif seen[s.key] ~= v.v then
      pcall(s.apply, Copy(v)); seen[s.key] = v.v
    end
  end
  ShowNextSetup()
end
BF.commands = BF.commands or {}
BF.commands.setup = function(rest)
  rest = (rest or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  NeutzePantryDB = NeutzePantryDB or {}
  if rest == "off" or rest == "on" then
    NeutzePantryDB.setupOff = rest == "off" or nil
    BF.Print(rest == "off" and L["setup windows won't open by themselves."] or L["setup windows open again when a standard is missing."])
    return
  end
  if rest ~= "" and BF.OpenSetup(rest) then return end
  local names = {}
  for _, s in ipairs(BF.setups) do names[#names + 1] = s.key end
  if rest == "" and #BF.setups > 0 then for i = #BF.setups, 1, -1 do table.insert(setupQueue, 1, BF.setups[i]) end; ShowNextSetup(); return end
  BF.Print("/np setup " .. table.concat(names, " | ") .. " | off | on")
end
-- A button for an options page that opens this add-on's setup window again.
-- It sits at the right end of the page's title line (`rel`: the line under the title, which spans the page).
function BF.SetupButton(parent, key, rel)
  local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  b:SetSize(140, 22); b:SetPoint("BOTTOMRIGHT", rel, "TOPRIGHT", 0, 4); b:SetText(L["Setup window"])
  b:SetScript("OnClick", function() BF.OpenSetup(key) end)
  return b
end

local login = CreateFrame("Frame")
login:RegisterEvent("PLAYER_LOGIN")
login:SetScript("OnEvent", function()
  RegisterAll()
  C_Timer.After(4, CheckSetups)
  -- First login with any Neutze add-on: one line that says where everything is (shown once per account).
  NeutzePantryDB = NeutzePantryDB or {}
  if not NeutzePantryDB.welcomed then
    NeutzePantryDB.welcomed = true
    C_Timer.After(8, function()
      print("|cff66ccffNeutze's|r: " .. L["type %s for the options (Options > AddOns > Neutze's). Every part has its own page there."]:format("|cffffd100/np|r"))
    end)
  end
end)
