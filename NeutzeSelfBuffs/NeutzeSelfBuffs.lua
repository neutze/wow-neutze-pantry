-- Neutze's Self Buffs: watches the buffs you put on yourself and tells Neutze's Glow when one is missing or has
-- little time left: by default at 1:30 left or 5% of the buff's full time, whichever is longer; or at the minutes
-- you set per buff (for all characters). Glow then lights the spell or item on your bar, your
-- own macro for it, or the NPsb macro this page makes (optional). Each buff also warns on screen, in chat and with a
-- sound when it runs low or is gone (switch per buff).
--  * Cozy Sleeping Bag (NPsbBag): only when the bag is in your bags.
--  * Campfire (NPsbCamp): the Basic Campfire spell (Cooking) or the Basic Campfire Kit item.
--  * Battle Shout (NPsbShout, warriors): only when you know the spell; glows and warns at 30 seconds left.
--  * NPsbVictory: casts Victory Rush (warriors); glows whenever it can be used (after a killing blow, off cooldown).
--  * Every class's own buffs on yourself: hunter Aspect and Trueshot Aura, shaman Lightning / Water Shield, priest
--    Inner Fire and Fortitude, mage armor and Arcane Intellect, warlock Demon Skin / Armor, druid Mark of the Wild and
--    Thorns (off by default), paladin Blessing and aura.
--  * NPsbHerbs, NPsbMinerals, NPsbTreasure: Find Herbs, Find Minerals, Find Treasure (dwarves). Only one tracking can
--    be on at a time, so these glow together when none of them is on (no minutes).
local BF = NeutzePantry
if not BF or not BF.Needs or not BF.Needs("Neutze's Self Buffs", 2) or BF.Replaces("Neutze's Self Buffs", "NeutzePantry_SelfBuffs") then return end
local A_ = BF.API
local GetItemCount, GetSpellInfo, GetSpellCooldown, IsUsableSpell, GetSpellTexture =
  A_.GetItemCount, A_.GetSpellInfo, A_.GetSpellCooldown, A_.IsUsableSpell, A_.GetSpellTexture
local P = BF.Printer("Neutze's Self Buffs")
local _, ns = ...
local L = ns.L

-- spell / item: the English names. spellId / itemId give the names in the game's own language (see Localize), which
-- the action bar, the aura list and macros use; auraIds are the buffs a spell or item leaves on you.
local BUFFS = {
  { key = "bag",   macro = "NPsbBag",   label = "Cozy Sleeping Bag", item = "Cozy Sleeping Bag", itemId = 211527,
    auras = { "cozy sleeping bag", "sleeping bag" }, useSpell = true },
  { key = "camp",  macro = "NPsbCamp",  label = "Campfire", item = "Basic Campfire Kit", itemId = 279981,
    spell = "Basic Campfire", spellId = 818, either = true, auras = { "campfire", "camp fire", "cozy fire" }, auraIds = { 7353 } },
  { key = "shout", macro = "NPsbShout", label = "Battle Shout", spell = "Battle Shout", spellId = 6673, class = "WARRIOR",
    secs = 30, dur = 120, fight = true, auras = { "battle shout" } },
  { key = "vrush", macro = "NPsbVictory", label = "Victory Rush", spell = "Victory Rush", spellId = 34428, class = "WARRIOR", ready = true },
  -- The other classes' buffs on yourself (spell names of the English client; a spell this character doesn't know
  -- never shows or glows). also = more spells that keep the same buff (any of them glows). By default each one
  -- glows only in combat or with an enemy targeted, so the bar stays quiet in town.
  { key = "aspect", macro = "NPsbAspect", label = "Aspect", spell = "Aspect of the Hawk", spellId = 13165, class = "HUNTER", fight = true,
    also = { "Aspect of the Monkey", "Aspect of the Cheetah", "Aspect of the Pack", "Aspect of the Wild", "Aspect of the Beast" }, alsoIds = { 13163, 5118, 13159, 20043, 13161 },
    auras = { "aspect of the" } },
  { key = "trueshot", macro = "NPsbTrueshot", label = "Trueshot Aura", spell = "Trueshot Aura", spellId = 19506, class = "HUNTER", fight = true,
    auras = { "trueshot aura" } },
  { key = "shshield", macro = "NPsbShield", label = "Lightning Shield", spell = "Lightning Shield", spellId = 324, class = "SHAMAN", fight = true,
    also = { "Water Shield" }, alsoIds = { 24398 }, auras = { "lightning shield", "water shield", "earth shield" }, auraIds = { 974 } },
  { key = "innerfire", macro = "NPsbInnerFire", label = "Inner Fire", spell = "Inner Fire", spellId = 588, class = "PRIEST", fight = true,
    auras = { "inner fire" } },
  { key = "fort", self = true, macro = "NPsbFort", label = "Fortitude", spell = "Power Word: Fortitude", spellId = 1243, class = "PRIEST", fight = true,
    also = { "Prayer of Fortitude" }, alsoIds = { 21562 }, auras = { "power word: fortitude", "prayer of fortitude" } },
  { key = "magearmor", macro = "NPsbArmor", label = "Mage armor", spell = "Frost Armor", spellId = 168, class = "MAGE", fight = true,
    also = { "Ice Armor", "Mage Armor", "Molten Armor" }, alsoIds = { 7302, 6117, 30482 }, auras = { "frost armor", "ice armor", "mage armor", "molten armor" } },
  { key = "intellect", self = true, macro = "NPsbIntellect", label = "Arcane Intellect", spell = "Arcane Intellect", spellId = 1459, class = "MAGE", fight = true,
    also = { "Arcane Brilliance" }, alsoIds = { 23028 }, auras = { "arcane intellect", "arcane brilliance" } },
  { key = "demonarmor", macro = "NPsbDemon", label = "Demon Skin / Armor", spell = "Demon Skin", spellId = 687, class = "WARLOCK", fight = true,
    also = { "Demon Armor", "Fel Armor" }, alsoIds = { 706, 28176 }, auras = { "demon skin", "demon armor", "fel armor" } },
  { key = "mark", self = true, macro = "NPsbMark", label = "Mark of the Wild", spell = "Mark of the Wild", spellId = 1126, class = "DRUID", fight = true,
    also = { "Gift of the Wild" }, alsoIds = { 21849 }, auras = { "mark of the wild", "gift of the wild" } },
  { key = "thorns", self = true, macro = "NPsbThorns", label = "Thorns", spell = "Thorns", spellId = 467, class = "DRUID", fight = true, off = true,
    auras = { "thorns" } },
  { key = "blessing", self = true, macro = "NPsbBlessing", label = "Blessing", spell = "Blessing of Might", spellId = 19740, class = "PALADIN", fight = true,
    also = { "Blessing of Wisdom", "Blessing of Kings", "Blessing of Salvation", "Blessing of Sanctuary", "Blessing of Light" }, alsoIds = { 19742, 20217, 1038, 20911, 19977 },
    auras = { "blessing of" } },
  { key = "palaura", macro = "NPsbAura", label = "Paladin aura", spell = "Devotion Aura", spellId = 465, class = "PALADIN", fight = true,
    also = { "Retribution Aura", "Concentration Aura", "Sanctity Aura", "Shadow Resistance Aura", "Frost Resistance Aura", "Fire Resistance Aura" }, alsoIds = { 7294, 19746, 20218, 19876, 19888, 19891 },
    auras = { "devotion aura", "retribution aura", "concentration aura", "sanctity aura", "resistance aura" } },
  { key = "herbs",    macro = "NPsbHerbs",    label = "Find Herbs",    spell = "Find Herbs",    spellId = 2383, track = true },
  { key = "minerals", macro = "NPsbMinerals", label = "Find Minerals", spell = "Find Minerals", spellId = 2580, track = true },
  { key = "treasure", macro = "NPsbTreasure", label = "Find Treasure", spell = "Find Treasure", spellId = 2481, track = true, race = "Dwarf" },
}

-- Names in the game's language. An English client keeps the English names, so a wrong ID can never break it there;
-- /np selfbuffs shows where an ID gives a different name.
local ENGLISH = GetLocale() == "enUS" or GetLocale() == "enGB"
local function SpellName(id)
  local ok, n = pcall(GetSpellInfo, id)
  return ok and type(n) == "string" and n ~= "" and n or nil
end
local function ItemName(id)
  local n = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
  if not n and A_.GetItemInfo then n = A_.GetItemInfo(id) end
  if not n and C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
  return type(n) == "string" and n ~= "" and n or nil
end
for _, b in ipairs(BUFFS) do
  b.name = b.spell and (not ENGLISH and b.spellId and SpellName(b.spellId) or b.spell)
  if b.also then                                 -- the other spells that keep the same buff, in the game's language
    b.alsoNames = {}
    for i, n in ipairs(b.also) do
      local ln = not ENGLISH and b.alsoIds and b.alsoIds[i] and SpellName(b.alsoIds[i]) or n
      b.alsoNames[#b.alsoNames + 1] = ln
      if not ENGLISH and b.auras then table.insert(b.auras, ln:lower()) end
    end
  end
  if not ENGLISH then   -- the buff names in the game's language, next to the English ones
    if b.spellId and b.auras then local n = SpellName(b.spellId); if n then table.insert(b.auras, 1, n:lower()) end end
    for _, id in ipairs(b.auraIds or {}) do local n = SpellName(id); if n then table.insert(b.auras, n:lower()) end end
  end
end
-- The item's name: asked again until the game has it loaded (item names arrive later than spell names).
local function ItemNameOf(b)
  if not b.item then return nil end
  if ENGLISH or not b.itemId then return b.item end
  b.itemName = b.itemName or ItemName(b.itemId)
  return b.itemName or b.item
end
-- The name shown on the options page and in reminders.
local function Label(b)
  if b.also then return L[b.label] end           -- one of several spells: "Aspect", "Blessing", ...
  if b.spell and not b.either then return b.name end
  if b.item and not b.either then return ItemNameOf(b) end
  return L[b.label]
end
-- The macro: by spell name in the game's language, an item by its ID (works in every language).
local function SpellBody(b) return "#showtooltip\n/cast " .. (b.self and "[@player] " or "") .. b.name end
local function ItemBody(b) return "#showtooltip\n/use item:" .. b.itemId end

-- Account-wide: the macros are on the General tab and the settings are shared by every
-- character; a character without the bag, the spell or the race simply never glows.
local function DB()
  NeutzePantryDB = NeutzePantryDB or {}
  local d = NeutzePantryDB.selfBuffs
  if not d then d = {}; NeutzePantryDB.selfBuffs = d end
  for _, b in ipairs(BUFFS) do d[b.key] = d[b.key] or { on = not b.off, minutes = 0 } end
  if (d._v or 0) < 3 then   -- older settings: the old 15-minute default becomes 0, the 1:30 / 5% rule
    d._v = 3
    for _, b in ipairs(BUFFS) do if d[b.key].minutes == 15 then d[b.key].minutes = 0 end end
  end
  return d
end

local function Usable(b)
  if b.class and select(2, UnitClass("player")) ~= b.class then return false end
  if b.race and select(2, UnitRace("player")) ~= b.race then return false end
  local hasItem = b.itemId and (GetItemCount(b.itemId) or 0) > 0
  local knows = b.spell and GetSpellInfo(b.name) ~= nil
  if not knows and b.alsoNames then for _, n in ipairs(b.alsoNames) do if GetSpellInfo(n) then knows = true; break end end end
  if b.either then return hasItem or knows end
  if b.item then return hasItem end
  if b.spell then return knows end
  return true
end
-- What Glow lights for a buff: the NPsb macro, the spell and the item, wherever they are on your bars.
local function Keys(b, out)
  out[#out + 1] = b.macro
  if b.spell then out[#out + 1] = "spell:" .. b.name:lower() end
  for _, n in ipairs(b.alsoNames or {}) do out[#out + 1] = "spell:" .. n:lower() end
  if b.item then out[#out + 1] = "item:" .. ItemNameOf(b):lower() end
end
local function Fits(b)        -- class and race: a buff for another class or race never shows or glows
  if b.class and select(2, UnitClass("player")) ~= b.class then return false end
  if b.race and select(2, UnitRace("player")) ~= b.race then return false end
  return true
end

-- The sleeping bag's own buff name, from the item's spell (exact): "cozy" alone also matched the campfire's
-- Cozy Fire.
local function AuraNames(b)
  if b.useSpell and not b.spellAdded and b.itemId and A_.GetItemSpell then
    local ok, sname = pcall(A_.GetItemSpell, b.itemId)
    if ok and sname then b.spellAdded = true; table.insert(b.auras, 1, sname:lower()) end
  end
  return b.auras
end
local function Left(b, auras)
  local left, dur
  for _, a in ipairs(auras) do
    local n = (a.name or ""):lower()
    for _, w in ipairs(AuraNames(b)) do
      if (n == w or n:find(w, 1, true)) and a.left > (left or -1) then left, dur = a.left, a.dur; break end
    end
  end
  return left, dur
end

-- Is this tracking on? The tracking list where the client has one, else the tracking shows as a buff.
local function Tracking(b, auras)
  local M = C_Minimap
  if M and M.GetNumTrackingTypes and M.GetTrackingInfo then
    for i = 1, M.GetNumTrackingTypes() do
      local a, _, c = M.GetTrackingInfo(i)
      local name, active = a, c
      if type(a) == "table" then name, active = a.name, a.active end
      if name == b.name then return active and true or false end
    end
  end
  if GetTrackingTexture then
    local t = GetTrackingTexture()
    if t and t == GetSpellTexture(b.name) then return true end
  end
  for _, a in ipairs(auras) do if a.name == b.name then return true end end
  return false
end

-- Alerts asks this every refresh: which of our macros should glow. auras is nil in combat (the client hides
-- them then): the buff and tracking buttons keep their last answer, Victory Rush is checked live.
local lastAura = {}
-- Reminder (per buff, off by default: quiet for new players; how it reaches you is the one choice
-- on the Glow page: chat, on screen, sound), once when the buff
-- goes under its minutes and again when it is gone; not in combat, and at most every 10 minutes for the same state.
local warned = {}                 -- key -> { why, at }
local function Warn(b, left)
  local why = left and "expiring" or "missing"
  local w = warned[b.key]
  if InCombatLockdown() or (w and w.why == why and GetTime() - w.at < 600) then return end
  warned[b.key] = { why = why, at = GetTime() }
  local msg = left and L["%s runs out in %d:%02d"]:format(Label(b), math.floor(left / 60), math.floor(left % 60)) or L["%s is gone"]:format(Label(b))
  -- how: the one choice on the Glow page (chat / on screen / sound)
  local g = BF.Glow and BF.Glow.DB and BF.Glow.DB() or { chat = true }
  if g.chat then P("|cffffd100" .. msg .. "|r.") end
  if g.screen and BF.Glow.Screen then BF.Glow.Screen(msg) end
  if g.sound and PlaySound then pcall(PlaySound, SOUNDKIT and SOUNDKIT.RAID_WARNING or 8959) end
end
-- In combat the client hides auras from add-ons. So every out-of-combat read remembers when each buff runs out
-- (expiry), and casting the spell in combat starts its full time again; in combat the glow follows those times
-- instead of the last picture taken before the fight (that kept Battle Shout glowing after you recast it).
local expiry, full = {}, {}       -- key -> GetTime() when it runs out (0 = not on you); key -> full duration seen
-- "Only in a fight" (per buff; Battle Shout by default): glow and warn only in combat or with an
-- enemy targeted, not all day in town.
local function InFight()
  return InCombatLockdown() or (UnitExists("target") and UnitCanAttack("player", "target") and not UnitIsDeadOrGhost("target"))
end
local function FightOnly(b, s) if s.fight == nil then return b.fight and true or false end return s.fight end
local function Limit(b, s, dur)
  -- minutes 0: the buff's own default (Battle Shout: 30 seconds), else the 1:30 / 5% rule
  return ((s.minutes or 0) == 0 and b.secs)
         or ((BF.Glow and BF.Glow.Threshold) and BF.Glow.Threshold(s.minutes, dur) or math.max((s.minutes or 0) * 60, 90))
end
local function Check(auras)
  local d, out = DB(), {}
  local now = GetTime()
  if not auras then
    for _, m in ipairs(lastAura) do out[#out + 1] = m end      -- tracking: as before the fight
  else
    wipe(lastAura)
    local tracks, anyOn = {}, false
    for _, b in ipairs(BUFFS) do
      if b.track and d[b.key].on and Usable(b) then
        tracks[#tracks + 1] = b
        if Tracking(b, auras) then anyOn = true end
      end
    end
    if not anyOn then for _, b in ipairs(tracks) do Keys(b, out) end end
    for _, k in ipairs(out) do lastAura[#lastAura + 1] = k end
  end
  for _, b in ipairs(BUFFS) do
    local s = d[b.key]
    if b.ready and s.on and Usable(b) then
      local usable = IsUsableSpell(b.name)
      local start, dur = GetSpellCooldown(b.name)
      if usable and ((start or 0) == 0 or (dur or 0) <= 1.5) then Keys(b, out) end
    elseif not b.track and not b.ready and s.on and Usable(b) then
      local left, dur
      if auras then
        left, dur = Left(b, auras)
        expiry[b.key] = left and (left == math.huge and math.huge or now + left) or 0
        if dur and dur > 0 then full[b.key] = dur end
      elseif expiry[b.key] then
        left = expiry[b.key] - now
        if left <= 0 then left = nil end
        dur = full[b.key]
      end
      if (auras or expiry[b.key]) and (not FightOnly(b, s) or InFight()) then
        if not left or left < Limit(b, s, dur) then
          Keys(b, out)
          if s.warn == true then Warn(b, left) end
        else warned[b.key] = nil end
      end
    end
  end
  return out
end
-- Recast in combat: the buff runs its full time again from now.
local cast = CreateFrame("Frame")
cast:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
cast:SetScript("OnEvent", function(_, _, unit, _, spellID)
  if unit ~= "player" or BF.Secret(spellID) then return end
  local name = spellID and GetSpellInfo(spellID)
  if not name or BF.Secret(name) then return end
  for _, b in ipairs(BUFFS) do
    local match = b.spell and b.name == name
    for _, n in ipairs(b.alsoNames or {}) do if n == name then match = true end end
    if match and not b.ready and not b.track then
      expiry[b.key] = GetTime() + (full[b.key] or b.dur or 120)
      warned[b.key] = nil
      if BF.Glow then BF.Glow.Refresh() end
    end
  end
end)
local G = BF.Glow
if G and G.AddSwitch then          -- the on/off boxes on the Glow page: class buffs under your class, the rest under General
  local d, trackDone = DB(), false
  for i, b in ipairs(BUFFS) do
    if Fits(b) then
      if b.track then
        if not trackDone then
          trackDone = true
          G.AddSwitch({ label = L["Tracking"], group = "general", order = 20,
            get = function() for _, x in ipairs(BUFFS) do if x.track and d[x.key].on then return true end end return false end,
            set = function(v) for _, x in ipairs(BUFFS) do if x.track then d[x.key].on = v end end end })
        end
      else
        G.AddSwitch({ label = Label(b), group = b.class and "class" or "general", order = 10 + i,
          get = function() return d[b.key].on end, set = function(v) d[b.key].on = v end })
      end
    end
  end
end
-- ---------- shamans ----------
-- Weapon enchant: Rockbiter, Flametongue, Frostbrand or Windfury Weapon glows when your main hand has no enchant or
-- it runs out soon (the same 1:30 / 5% rule). GetWeaponEnchantInfo is not an aura, so it reads in combat too.
-- Totems: your own macro with "/castsequence" and a totem in it (a name with "totem", any case) glows when one of its totems is not down, in combat
-- or with an enemy targeted (out of combat in town it would glow all the time).
local IMBUES = { { "Rockbiter Weapon", 8017 }, { "Flametongue Weapon", 8024 }, { "Frostbrand Weapon", 8033 }, { "Windfury Weapon", 8232 } }
for i, e in ipairs(IMBUES) do IMBUES[i] = (not ENGLISH and SpellName(e[2])) or e[1] end
local function ShamanDB()
  local d = DB()
  d.shWeapon = d.shWeapon or { on = true }
  d.shTotems = d.shTotems or { on = true }
  return d
end
local function IsShaman() return select(2, UnitClass("player")) == "SHAMAN" end

local function WeaponCheck(out)
  if not ShamanDB().shWeapon.on then return end
  local known = {}
  for _, n in ipairs(IMBUES) do if GetSpellInfo(n) then known[#known + 1] = n end end
  if #known == 0 or not GetWeaponEnchantInfo then return end
  local ok, has, ms = pcall(GetWeaponEnchantInfo)
  if not ok or BF.Secret(has) or BF.Secret(ms) then return end
  local left = has and (ms or 0) / 1000 or nil
  local limit = (BF.Glow and BF.Glow.Threshold) and BF.Glow.Threshold(0, 300) or 90
  if not left or left < limit then
    for _, n in ipairs(known) do out[#out + 1] = "spell:" .. n:lower() end
  end
end

-- the totems a macro casts: every name with "totem" (any case: German "Erdungstotem") on its /castsequence lines
local function TotemsOf(body)
  local list = {}
  for line in body:gmatch("[^\n]+") do
    local seq = line:match("^/castsequence%s+(.+)")
    if seq then
      seq = seq:gsub("%b[]", ""):gsub("^%s*reset=%S+%s*", "")
      for part in seq:gmatch("[^,;]+") do
        local n = part:gsub("^%s+", ""):gsub("%s+$", "")
        if n:lower():find("totem", 1, true) then list[#list + 1] = n end
      end
    end
  end
  return list
end
local function TotemUp(name)
  if not GetTotemInfo then return true end          -- can't tell: never glow
  for slot = 1, 4 do
    local ok, have, tname, start, dur = pcall(GetTotemInfo, slot)
    if ok and have and tname and tname:find(name, 1, true) and (start or 0) + (dur or 0) - GetTime() > 3 then return true end
  end
  return false
end
local function TotemCheck(out)
  if not ShamanDB().shTotems.on then return end
  if not (InCombatLockdown() or (UnitExists("target") and UnitCanAttack("player", "target") and not UnitIsDead("target"))) then return end
  local nAcc, nChar = GetNumMacros()
  local maxAcc = MAX_ACCOUNT_MACROS or 120
  local function look(i)
    local name, _, body = GetMacroInfo(i)
    if name and body and body:find("/castsequence", 1, true) and body:lower():find("totem", 1, true) then
      for _, t in ipairs(TotemsOf(body)) do
        if not TotemUp(t) then out[#out + 1] = name; return end
      end
    end
  end
  for i = 1, nAcc do look(i) end
  for i = maxAcc + 1, maxAcc + nChar do look(i) end
end

local function ShamanCheck()
  local out = {}
  if IsShaman() then WeaponCheck(out); TotemCheck(out) end
  return out
end

if G and G.AddSwitch and IsShaman() then
  local d = ShamanDB()
  G.AddSwitch({ label = L["Weapon enchant"], group = "class", order = 40,
    get = function() return d.shWeapon.on end, set = function(v) d.shWeapon.on = v end })
  G.AddSwitch({ label = L["Totems (castsequence macro)"], group = "class", order = 41,
    get = function() return d.shTotems.on end, set = function(v) d.shTotems.on = v end })
end
if G and G.buffChecks then
  table.insert(G.buffChecks, ShamanCheck)
  local tev = CreateFrame("Frame")
  for _, e in ipairs({ "PLAYER_TOTEM_UPDATE", "PLAYER_TARGET_CHANGED", "UNIT_INVENTORY_CHANGED" }) do pcall(tev.RegisterEvent, tev, e) end
  tev:SetScript("OnEvent", function(_, e, unit)
    if not IsShaman() or (e == "UNIT_INVENTORY_CHANGED" and unit ~= "player") then return end
    G.Refresh()
  end)
end
if G and G.buffChecks then
  table.insert(G.buffChecks, Check)
  -- Victory Rush lights up for a few seconds only: refresh as soon as a spell becomes usable or comes off cooldown.
  local ev, queued = CreateFrame("Frame"), false
  ev:RegisterEvent("SPELL_UPDATE_USABLE"); ev:RegisterEvent("SPELL_UPDATE_COOLDOWN"); ev:RegisterEvent("PLAYER_TARGET_CHANGED")
  ev:SetScript("OnEvent", function()
    if queued or select(2, UnitClass("player")) ~= "WARRIOR" then return end
    queued = true
    C_Timer.After(0.1, function() queued = false; G.Refresh() end)
  end)
end

local function MakeOrPickup(b)
  if InCombatLockdown() then return end
  local id = GetMacroIndexByName(b.macro)
  if not id or id == 0 then
    if GetNumMacros() >= (MAX_ACCOUNT_MACROS or 120) then P(L["your General macro tab is full."]); return end
    local body = (b.spell and SpellBody(b)) or ItemBody(b)
    if b.either and not GetSpellInfo(b.name) then body = ItemBody(b) end
    id = CreateMacro(b.macro, BF.ICON, body, nil)
  end
  PickupMacro(id)
end

-- /np selfbuffs: each buff's name in the game's language and where its ID points to another name.
if BF.commands then
  BF.commands.selfbuffs = function()
    for _, b in ipairs(BUFFS) do
      local idName = b.spellId and SpellName(b.spellId)
      local check = (b.spell and idName and idName ~= b.name) and (" |cffff5555(" .. b.spellId .. " is " .. idName .. ")|r") or ""
      print(string.format("  %s: spell %s, item %s%s", b.key, tostring(b.name), tostring(ItemNameOf(b)), check))
      for i, n in ipairs(b.also or {}) do
        local id = b.alsoIds and b.alsoIds[i]
        local nm = id and SpellName(id)
        if nm and nm ~= n and ENGLISH then print(string.format("    |cffff5555%d is %s, expected %s|r", id, nm, n)) end
      end
    end
  end
end

-- ---------- options page ----------
local SEC = { group = "selfbuffs", display = 8, order = 98, page = L["Self Buffs"], title = L["Self Buffs: sleeping bag, class buffs and tracking"] }
SEC.custom = function(p, h)
  if BF.SetupButton then BF.SetupButton(p, "selfbuffs", h) end
  local d = DB()
  local intro = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  intro:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -6)
  intro:SetWidth(BF.CONTENT_W()); intro:SetJustifyH("LEFT")
  intro:SetText(L["Put the spell or item on a bar yourself, or click a button to get a macro for it (General tab)."] .. " "
    .. (BF.Glow and L["It glows golden when the buff is missing or has less than the minutes you set (0 = at 1:30 left or 5% of the buff's time, whichever is longer). Only what fits this character is listed."]
        or "|cffff8040" .. L["Enable Neutze's Glow for the golden glow."] .. "|r"))
  local prev, shown, extra, pend = intro, 0, 0, 0
  for _, b in ipairs(BUFFS) do
    local s = d[b.key]
    if Fits(b) then
    shown = shown + 1
    local btn = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
    btn:SetSize(160, 22); btn:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, prev == intro and -10 or (-6 - pend)); pend = 0
    btn:SetText(Label(b))
    btn:SetScript("OnClick", function() MakeOrPickup(b) end)
    local cb = CreateFrame("CheckButton", nil, p, "UICheckButtonTemplate")
    cb:SetSize(24, 24); cb:SetPoint("LEFT", btn, "RIGHT", 10, 0)
    if type(cb.text) == "table" and cb.text.SetText then cb.text:SetText("") end
    cb:SetChecked(s.on)
    cb:SetScript("OnClick", function(self) s.on = self:GetChecked() and true or false; if BF.Glow then BF.Glow.Refresh() end end)
    local fs = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("LEFT", cb, "RIGHT", 2, 0)
    fs:SetText(b.track and L["glow when no tracking is on"] or b.ready and L["glow when it can be used (warriors)"] or L["glow under"])
    if BF.Native then BF.Native(cb, fs) end
    if b.track or b.ready then
      if b.race then local r = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r:SetPoint("LEFT", fs, "RIGHT", 4, 0); r:SetText(L["(dwarves)"]) end
      prev = btn
    else
    local box = CreateFrame("EditBox", nil, p, "InputBoxTemplate")
    box:SetSize(30, 20); box:SetAutoFocus(false); box:SetNumeric(true); box:SetMaxLetters(3)
    box:SetPoint("LEFT", fs, "RIGHT", 8, 0); box:SetText(tostring(s.minutes))
    local function apply(e) local n = tonumber(e:GetText()); if n then s.minutes = n end; e:SetText(tostring(s.minutes)); if BF.Glow then BF.Glow.Refresh() end end
    box:SetScript("OnEnterPressed", function(e) apply(e); e:ClearFocus() end)
    box:SetScript("OnEditFocusLost", apply)
    local m = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    m:SetPoint("LEFT", box, "RIGHT", 4, 0); m:SetText(L["minutes"] .. (b.secs and (" " .. L["(0 = %d sec)"]:format(b.secs)) or ""))
    local wcb = CreateFrame("CheckButton", nil, p, "UICheckButtonTemplate")
    wcb:SetSize(24, 24); wcb:SetPoint("LEFT", m, "RIGHT", 12, 0)
    if type(wcb.text) == "table" and wcb.text.SetText then wcb.text:SetText("") end
    wcb:SetChecked(s.warn == true)
    wcb:SetScript("OnClick", function(self) s.warn = self:GetChecked() and true or false end)
    local wfs = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    wfs:SetPoint("LEFT", wcb, "RIGHT", 2, 0); wfs:SetText(L["remind me (how: Glow page)"])
    if BF.Native then BF.Native(wcb, wfs) end
    local fcb = CreateFrame("CheckButton", nil, p, "UICheckButtonTemplate")
    fcb:SetSize(24, 24); fcb:SetPoint("TOPLEFT", cb, "BOTTOMLEFT", 0, 2)
    if type(fcb.text) == "table" and fcb.text.SetText then fcb.text:SetText("") end
    fcb:SetChecked(FightOnly(b, s))
    fcb:SetScript("OnClick", function(self) s.fight = self:GetChecked() and true or false; if BF.Glow then BF.Glow.Refresh() end end)
    local ffs = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    ffs:SetPoint("LEFT", fcb, "RIGHT", 2, 0); ffs:SetText(L["only in combat or with an enemy targeted"])
    if BF.Native then BF.Native(fcb, ffs) end
    extra, pend = extra + 22, 22
    prev = btn
    end
    end
  end
  SEC.height = 40 + shown * 28 + extra
  return prev
end
BF.RegisterSection(SEC)

-- ---------- setup window (asked once per account; Core's BF.RegisterSetup) ----------
if BF.RegisterSetup then
  BF.RegisterSetup({
    key = "selfbuffs", order = 11, title = L["Neutze's Self Buffs"],
    intro = L["Your own buffs (shouts, armors, auras, weapon oils) glow when they are missing or run out. You can change each buff later on its options page."],
    build = function(ui)
      local d, fight, warn = DB(), true, false
      for _, b in ipairs(BUFFS) do local s = d[b.key]; if s then fight = FightOnly(b, s); warn = s.warn == true; break end end
      ui:Text(L["They glow:"], "GameFontNormalSmall")
      local when = ui:Radio({ { "fight", L["only in combat or with an enemy targeted"] }, { "always", L["Always"] } }, fight and "fight" or "always")
      local w = ui:Check(L["Also remind me (how: Glow page)"], warn)
      return function() return { fight = when() == "fight", warn = w() } end
    end,
    apply = function(v)
      local d = DB()
      for _, b in ipairs(BUFFS) do
        local s = d[b.key]
        if s then
          if v.fight ~= nil then s.fight = v.fight end
          if v.warn ~= nil then s.warn = v.warn end
        end
      end
      if BF.Glow and BF.Glow.Refresh then pcall(BF.Glow.Refresh) end
    end,
  })
end
