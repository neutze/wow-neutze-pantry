-- Pet Food (hunters): one Feed Pet macro that always feeds the right food for your pet's diet; with Neutze's
-- Restock the vendor keeps N stacks of it in your bags. Per character: NeutzePantryCharDB.petfood.
local BF = NeutzePantry
-- Translations: the texts this module shows, by their English wording; a language without an entry shows English.
local L = setmetatable({}, { __index = function(_, k) return k end })
if GetLocale() == "deDE" then
  L["Pet Food"] = "Tierfutter"
  L["pet food"] = "Tierfutter"
  L["Feed Pet"] = "Tier füttern"
  L["Casts Feed Pet on the best food for your pet's diet (or the food you picked below)."] = "Wirkt Tier füttern mit dem besten Futter für die Ernährung deines Tieres (oder dem Futter, das du unten gewählt hast)."
  L["Pet food"] = "Tierfutter"
  L["Always use this food (name or item ID; empty = the best food for your pet's diet):"] = "Immer dieses Futter benutzen (Name oder Gegenstands-ID; leer = das beste Futter für die Ernährung deines Tieres):"
  L["meat"] = "Fleisch"
  L["fish"] = "Fisch"
  L["bread"] = "Brot"
  L["fruit"] = "Obst"
  L["fungus"] = "Pilze"
  L["cheese"] = "Käse"
  L["your pet is unhappy"] = "dein Tier ist unglücklich"
  L["your pet is only content"] = "dein Tier ist nur zufrieden"
  L["feed it (NPpfFeed: %s)."] = "füttere es (NPpfFeed: %s)."
  L["feed it, but you have no pet food."] = "füttere es, aber du hast kein Tierfutter."
  L["item %d"] = "Gegenstand %d"
  L["Your pet eats: %s."] = "Dein Tier frisst: %s."
  L["Call your pet once so I learn what it eats."] = "Ruf dein Tier einmal, damit ich lerne, was es frisst."
  L["Neutze's Restock buys it at vendors (set the stacks on its page)."] = "Neutze's Restock kauft es bei Händlern (die Stapel stellst du auf seiner Seite ein)."
  L["Install Neutze's Restock to buy it at vendors."] = "Installiere Neutze's Restock, um es bei Händlern zu kaufen."
  L["Tell me in chat when my pet is not happy"] = "Im Chat melden, wenn mein Tier nicht glücklich ist"
  L["Using %s."] = "Benutze %s."
  L["None of \"%s\" in your bags yet; the vendor buys it if it sells it."] = "Noch kein \"%s\" in deinen Taschen; der Händler kauft es, wenn er es verkauft."
  L["No pet food in your bags yet."] = "Noch kein Tierfutter in deinen Taschen."
  L["Using %s, %d in your bags."] = "Benutze %s, %d in deinen Taschen."
  L["NPpfFeed uses %s (%d in bags)."] = "NPpfFeed benutzt %s (%d in den Taschen)."
  L["No pet food in your bags."] = "Kein Tierfutter in deinen Taschen."
end
local GetItemInfo, GetItemCount = BF.API.GetItemInfo, BF.API.GetItemCount
if select(2, UnitClass("player")) ~= "HUNTER" then return end
local P = BF.Print

-- Vendor food by diet, cheapest first: { itemID, required level }. The client has no API that tells an
-- item's diet, so these lists decide what counts as pet food (plus the food you pick yourself).
local FOOD = {
  meat   = { {117,1}, {2287,5}, {3770,15}, {3771,25}, {4599,35}, {8952,45} },
  bread  = { {4540,1}, {4541,5}, {4542,15}, {4544,25}, {4601,35}, {8950,45} },
  fish   = { {787,1}, {4592,5}, {4593,15}, {4594,25}, {21552,35}, {8957,45} },
  fruit  = { {4536,1}, {4537,5}, {4538,15}, {4539,25}, {4602,35}, {8953,45} },
  fungus = { {4604,1}, {4605,5}, {4606,15}, {4607,25}, {4608,35}, {8948,45} },
  cheese = { {2070,1}, {414,5}, {422,15}, {1707,25}, {3927,35}, {8932,45} },
}
local INFO = {}                                   -- itemID -> { diet, req }
for diet, list in pairs(FOOD) do for _, f in ipairs(list) do INFO[f[1]] = { diet = diet, req = f[2] } end end

-- GetPetFoodTypes() names (English and German clients) -> our diet keys
local DIET = { meat="meat", fish="fish", bread="bread", fruit="fruit", fungus="fungus", cheese="cheese",
               fleisch="meat", fisch="fish", brot="bread", obst="fruit", pilz="fungus", pilze="fungus", ["käse"]="cheese" }

local function DB()
  NeutzePantryCharDB = NeutzePantryCharDB or {}
  local d = NeutzePantryCharDB.petfood
  if not d then
    d = { buy = false, stacks = 1, food = "", happy = false, diet = {} }   -- quiet and no gold spent until switched on
    NeutzePantryCharDB.petfood = d
  end
  d.diet = d.diet or {}
  return d
end

-- What the current pet eats; remembered so the vendor still buys the right food when the pet is away.
local function Diet()
  local d = DB()
  if HasPetUI and HasPetUI() and GetPetFoodTypes then
    local t = {}
    for _, name in ipairs({ GetPetFoodTypes() }) do
      local k = DIET[tostring(name):lower()]
      if k then t[k] = true end
    end
    if next(t) then d.diet = t end
  end
  return d.diet
end

local function Chosen()
  local f = DB().food or ""
  f = f:gsub("^%s+", ""):gsub("%s+$", "")
  if f == "" then return end
  return tonumber(f) or f:lower()
end
local function IsChosen(id, want)
  if type(want) == "number" then return id == want end
  local name = GetItemInfo(id)
  return name and name:lower() == want
end

-- Feed Pet by its name in the game's language (spell 6991); an English client keeps the English name.
local FEED = "Feed Pet"
if GetLocale() ~= "enUS" and GetLocale() ~= "enGB" then
  local ok, n = pcall(BF.API.GetSpellInfo, 6991)
  if ok and type(n) == "string" and n ~= "" then FEED = n end
end
local function ItemName(id) return (GetItemInfo(id)) or L["item %d"]:format(id) end

local function ItemLevel(id)
  local lvl = select(4, GetItemInfo(id))
  return lvl or ((INFO[id] and INFO[id].req or 1) + 10)
end

-- Best pet food in your bags: your picked food if you have it, otherwise the diet food the pet still
-- loves (item level within 10 of the pet) with the lowest level, so leftovers get eaten first; if none
-- is that good, the highest one you have.
local function BestInBags()
  local want, diet = Chosen(), Diet()
  local petLevel = UnitLevel("pet") or 0
  if petLevel <= 0 then petLevel = UnitLevel("player") or 1 end
  local found = {}
  for bag = 0, 4 do
    for slot = 1, (BF.GetNumSlots(bag) or 0) do
      local id = BF.GetItemID(bag, slot)
      if id then
        local mine = want and IsChosen(id, want)
        local ok = mine or (not want and INFO[id] and diet[INFO[id].diet])
        if ok then
          local e = found[id] or { id = id, n = 0, lvl = ItemLevel(id) }
          e.n = e.n + BF.SlotCount(bag, slot)
          found[id] = e
        end
      end
    end
  end
  local good, top, total = nil, nil, 0
  for _, e in pairs(found) do
    total = total + e.n
    if e.lvl >= petLevel - 10 and (not good or e.lvl < good.lvl) then good = e end
    if not top or e.lvl > top.lvl then top = e end
  end
  local pick = good or top
  return pick, total
end

local SEC = { page = L["Pet Food"], display = 6.3, kind = "petfood", title = L["Pet Food"], noun = L["pet food"], order = 76 }
SEC.cats = {
  { key = "feed", macro = "NPpfFeed", label = L["Feed Pet"],
    tip = L["Casts Feed Pet on the best food for your pet's diet (or the food you picked below)."] },
}
SEC.body = function(c, best)
  local pick, total = BestInBags()
  if not pick then return end
  -- Alerts reads this: stock border, "last one" warning and the shopping list
  best.feed = { id = pick.id, v = 0, loId = pick.id, loV = 0, n = total }
  return "#showtooltip " .. FEED .. "\n/cast " .. FEED .. "\n/use item:" .. pick.id
end

-- ---------- vendor ----------
-- Neutze's Restock does the buying (one place for every vendor purchase); this tells it what your pet eats.
BF.restockProviders = BF.restockProviders or {}
table.insert(BF.restockProviders, {
  key = "petfood", label = L["Pet food"],
  on = function() return DB().buy end,
  stacks = function() return DB().stacks or 0 end,
  set = function(on, stacks) local d = DB(); if on ~= nil then d.buy = on end; if stacks then d.stacks = stacks end end,
  match = function(i, id, name)
    local want, diet, level = Chosen(), Diet(), UnitLevel("player") or 1
    local inf = INFO[id]
    local ok
    if want then ok = IsChosen(id, want) or (type(want) == "string" and tostring(name or ""):lower() == want)
    else ok = inf and diet[inf.diet] and inf.req <= level end      -- diet unknown until you've had a pet out once
    if ok then return inf and inf.req or 0 end
  end,
  carried = function(pick) return GetItemCount(pick.id) end,
})

-- ---------- happiness ----------
local lastWarn, lastHappy = 0, 3
local function CheckHappy()
  local d = DB()
  if not d.happy or not (HasPetUI and HasPetUI()) or not GetPetHappiness or UnitIsDead("pet") then return end
  local h = GetPetHappiness()
  if not h then return end
  if h < 3 and not InCombatLockdown() and (h < lastHappy or GetTime() - lastWarn > 300) then
    lastWarn = GetTime()
    local pick = BestInBags()
    P("|cffffd100" .. (h == 1 and L["your pet is unhappy"] or L["your pet is only content"]) .. "|r: "
      .. (pick and L["feed it (NPpfFeed: %s)."]:format(ItemName(pick.id)) or L["feed it, but you have no pet food."]))
  end
  lastHappy = h
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "UNIT_PET", "UNIT_HAPPINESS", "PET_UI_UPDATE", "PLAYER_REGEN_ENABLED" }) do
  pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", function(_, e, unit)
  if e == "UNIT_PET" and unit ~= "player" then return end
  if e == "UNIT_PET" or e == "PET_UI_UPDATE" then Diet(); C_Timer.After(1, BF.Update) end
  C_Timer.After(0.5, CheckHappy)
end)
C_Timer.NewTicker(60, CheckHappy)

-- ---------- settings (below the Feed Pet button) ----------
local function Check(parent, anchor, y, text, get, set)
  local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
  cb:SetSize(24, 24); cb:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, y)
  if type(cb.text) == "table" and cb.text.SetText then cb.text:SetText("") end
  local fs = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  fs:SetPoint("LEFT", cb, "RIGHT", 2, 0); fs:SetText(text)
  cb:SetChecked(get())
  cb:SetScript("OnClick", function(self) set(self:GetChecked() and true or false) end)
  if BF.Native then BF.Native(cb, fs) end
  return cb, fs
end

local function DietText()
  local t = {}
  for k in pairs(Diet()) do t[#t + 1] = L[k] end
  table.sort(t)
  return #t > 0 and L["Your pet eats: %s."]:format(table.concat(t, ", ")) or L["Call your pet once so I learn what it eats."]
end

SEC.extraUI = function(p, anchor)
  local d = DB()
  local diet = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  diet:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -10)
  diet:SetText(DietText())
  local buy = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  buy:SetPoint("TOPLEFT", diet, "BOTTOMLEFT", 0, -8)
  buy:SetText(BF.restockPage and L["Neutze's Restock buys it at vendors (set the stacks on its page)."] or L["Install Neutze's Restock to buy it at vendors."])
  local happy = Check(p, buy, -4, L["Tell me in chat when my pet is not happy"],
    function() return d.happy end, function(v) d.happy = v end)
  local status = BF.FieldRow(p, happy, {
    label = L["Always use this food (name or item ID; empty = the best food for your pet's diet):"],
    get = function() return d.food end,
    set = function(text)
      d.food = text or ""
      BF.Update()
      local pick = BestInBags()
      if d.food:match("%S") then
        return pick and L["Using %s."]:format((GetItemInfo(pick.id)) or d.food) or L["None of \"%s\" in your bags yet; the vendor buys it if it sells it."]:format(d.food)
      end
      return pick and L["Using %s."]:format(ItemName(pick.id)) or L["No pet food in your bags yet."]
    end,
    status = function()
      local pick, total = BestInBags()
      return pick and L["Using %s, %d in your bags."]:format(ItemName(pick.id), total) or L["No pet food in your bags yet."]
    end,
  })
  BF.AddHeight(20 + 26 + 26 + 70)
  return status
end

BF.RegisterSection(SEC)

BF.commands.petfood = function()
  local pick, total = BestInBags()
  P(DietText() .. " " .. (pick and L["NPpfFeed uses %s (%d in bags)."]:format(ItemName(pick.id), total) or L["No pet food in your bags."]))
end
