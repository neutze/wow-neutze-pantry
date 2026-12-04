-- Neutze's Best Buys, the shopping window: one row per Pantry macro with the best item you can use at your level,
-- the cheapest one, their prices, how many you carry against your Restock target and what the rest costs.
-- Opens with /np best, the minimap button (or any LibDataBroker display such as HidingBar) and, if you like,
-- next to the auction house. Clicking an item searches it at the auction house (Auctionator when it's there);
-- Shift-click puts its link in chat.
local BF = NeutzePantry
local B = BF and BF.BestBuys
if not B then return end                         -- Best Buys stayed off (old Core or old folder)
local API = BF.API
local P = BF.Printer("Neutze's Best Buys")
local _, ns = ...
local L = ns.L
local GetItemInfo = API.GetItemInfo
local GetItemIcon = GetItemIcon or (C_Item and C_Item.GetItemIconByID) or function() return 134400 end

local function DB()
  NeutzePantryCharDB = NeutzePantryCharDB or {}
  local d = NeutzePantryCharDB.bestbuys or {}
  NeutzePantryCharDB.bestbuys = d
  if d.withAH == nil then d.withAH = false end   -- open next to the auction house (off: it would take over the AH tab)
  if d.short == nil then d.short = false end     -- only rows you are short of
  if d.all == nil then d.all = false end         -- also rows that don't fit your class and spec
  if d.empty == nil then d.empty = false end     -- also rows with nothing found at your level
  if d.showHidden == nil then d.showHidden = false end   -- also the rows you hid
  if d.stack == nil then d.stack = 0 end         -- buy up to this many of each item (0: the "keep at least" number)
  d.collapsed = d.collapsed or {}                -- section title -> true: folded up
  d.hidden = d.hidden or {}                      -- character key -> { macro -> true }: rows you hid
  return d
end
local function AccountDB()
  NeutzePantryDB = NeutzePantryDB or {}
  local d = NeutzePantryDB.bestbuysMinimap or { angle = 200, shown = true }
  NeutzePantryDB.bestbuysMinimap = d
  return d
end

-- ---------- searching at the auction house ----------
local function AHFrame()
  if AuctionHouseFrame and AuctionHouseFrame:IsShown() then return AuctionHouseFrame end
  if AuctionFrame and AuctionFrame:IsShown() then return AuctionFrame end
end
local function Search(names)
  if #names == 0 then return end
  if not AHFrame() then P(L["open the auction house to search for %s."]:format(table.concat(names, ", "))); return end
  local api = Auctionator and Auctionator.API and Auctionator.API.v1
  if api and api.MultiSearchExact and pcall(api.MultiSearchExact, "Neutze's Best Buys", names) then return end
  local name = names[1]
  local bar = AuctionHouseFrame and AuctionHouseFrame:IsShown() and AuctionHouseFrame.SearchBar
  if bar and bar.SearchBox then
    bar.SearchBox:SetText(name)
    if bar.StartSearch then pcall(bar.StartSearch, bar) end
  elseif BrowseName then
    BrowseName:SetText(name)
    if AuctionFrameBrowse_Search then pcall(AuctionFrameBrowse_Search) end
  end
end
B.Search = Search

-- ---------- the rows: what fits your class and spec ----------
-- A row shows when it fits you: no mana items for warriors and rogues, poisons only for
-- rogues, stat food / elixirs only for the stats of your spec (the spec you picked in Neutze's Pantry), explosives
-- only for engineers. Plain food and drink (no Well Fed) never: only potions, Well Fed food and the rest.
local MANA = { mp = true, drink = true, mppot = true, gem = true, mana = true, rune = true, manaoil = true, wizard = true }
local POISON = { instant = true, deadly = true, wound = true, crippling = true, mind = true }
local STONE = { sharp = true, sharpcrit = true, weight = true }
local STAT = {}
for _, k in ipairs(BF.ALL or {}) do STAT[k] = true end
local function SpecStats()
  local name, out = BF.SpecName and BF.SpecName(), {}
  local list
  for _, s in ipairs(BF.Specs and BF.Specs() or {}) do if s[1] == name then list = s[2] end end
  if not list then list = {}; for i, k in ipairs(BF.Priority()) do if i <= 5 then list[#list + 1] = k end end end
  for _, k in ipairs(list) do out[k] = true end
  return out
end
local PLAIN = { hp = true, mp = true, food = true, drink = true }   -- plain food and drink: not worth a shopping row
-- Caster things (mana, spell power, healing power, spell oils) are no use to warriors and rogues; melee things
-- (attack power, strength, agility, weapon stones, rage) are no use to mages, priests and warlocks. Hybrids keep both.
local CASTER = { sp = true, heal = true, fire = true, frost = true, shadow = true, int = true, spi = true, mp5 = true }
local MELEE = { ap = true, str = true, agi = true, haste = true, hit = true, crit = true }
local NO_CASTER = { WARRIOR = true, ROGUE = true }
local NO_MELEE = { MAGE = true, PRIEST = true, WARLOCK = true }
local AMMO = { auto = true, arrow = true, bullet = true }
local function Fits(c, class, stats, sec)
  local k, kind = c.key, sec and sec.kind
  if kind == "basic" and PLAIN[k] then return false end
  if (MANA[k] or CASTER[k]) and NO_CASTER[class] then return false end
  if (MELEE[k] or STONE[k] or (kind == "weapon" and k == "auto")) and NO_MELEE[class] then return false end
  if POISON[k] then return class == "ROGUE" end
  if kind == "potion" and k == "rage" then return class == "WARRIOR" or class == "DRUID" end
  if kind == "ammo" and AMMO[k] then return class == "HUNTER" or class == "WARRIOR" or class == "ROGUE" end
  if STAT[k] then return stats[k] or false end
  return true
end

-- Engineering: explosives only show for engineers. A profession is known by its skill line (or its spell's name in
-- the game's language), not by its English name.
local PROF = { Engineering = { skill = 202, spell = 4036 }, Alchemy = { skill = 171, spell = 2259 } }
local function LocalProf(name)
  local p = PROF[name]
  if not p then return nil end
  if p.local_ == nil then
    local ok, n = pcall(API.GetSpellInfo, p.spell)
    p.local_ = ok and type(n) == "string" and n or false
  end
  return p.local_ or nil
end
local function HasProfession(name)
  if GetProfessions and GetProfessionInfo then
    for _, i in ipairs({ GetProfessions() }) do
      if i then
        local n, _, _, _, _, _, line = GetProfessionInfo(i)
        if n == name or (PROF[name] and (line == PROF[name].skill or n == LocalProf(name))) then return true end
      end
    end
  end
  if GetNumSkillLines and GetSkillLineInfo then
    for i = 1, GetNumSkillLines() do
      local n = GetSkillLineInfo(i)
      if n == name or (n and n == LocalProf(name)) then return true end
    end
  end
  return false
end
local NEEDS = { explosive = "Engineering", alchdmg = "Alchemy" }   -- profession-only items

-- Battle potions: the first kind in Pantry's order for your class (BF.PotionOrder, Potions module) is "best for
-- you", the next kind found the alternative.
local function PotionPick(sec, r, class, stats)
  local order = BF.PotionOrder and BF.PotionOrder(class) or {}
  local first, second
  for _, k in ipairs(order) do
    local e = r[k]
    if e and e.best then
      if not first then first = e.best elseif e.best.id ~= first.id then second = e.best; break end
    end
  end
  if not first then return end
  return { best = first, cheap = second }
end

-- ---------- whom you shop for (like Sugar Daddy's character and spec menus) ----------
-- Every character saves what Best Buys needs to know about it when it logs in and when its bags change: class,
-- spec, professions, how many of each item it carries and its targets. On any character you can then pick another
-- one (and one of its specs) and see its rows: shop for your hunter while on your warrior.
local PROFS = { "Engineering", "Alchemy" }
local function MyKey() return (UnitName("player") or "?") .. "-" .. (GetRealmName and GetRealmName() or "?") end
local function Chars()
  NeutzePantryDB = NeutzePantryDB or {}
  NeutzePantryDB.bbChars = NeutzePantryDB.bbChars or {}
  return NeutzePantryDB.bbChars
end
local function StatsOf(class, spec)
  for _, sp in ipairs(BF.SPECS and BF.SPECS[class] or {}) do
    if sp[1] == spec then local out = {}; for _, k in ipairs(sp[2]) do out[k] = true end; return out end
  end
end
local function Record()
  if not BF.HasPantry or not BF.HasPantry() then return end
  local _, class = UnitClass("player")
  local rec = { name = UnitName("player"), class = class, level = UnitLevel("player"), spec = BF.SpecName and BF.SpecName(),
                seen = time(), profs = {}, counts = {}, stock = {}, targets = {} }
  for _, n in ipairs(PROFS) do if HasProfession(n) then rec.profs[n] = true end end
  rec.stats = SpecStats()
  for bag = 0, 4 do
    for slot = 1, (BF.GetNumSlots and BF.GetNumSlots(bag) or 0) do
      local id = BF.GetItemID and BF.GetItemID(bag, slot)
      if id then rec.counts[id] = (rec.counts[id] or 0) + BF.SlotCount(bag, slot) end
    end
  end
  for _, sec in ipairs(BF.sections) do
    for _, c in ipairs(sec.kind and sec.cats or {}) do
      rec.targets[c.macro] = BF.Target(sec, c)
      local st = BF.stock[c.macro]
      if st and st.n then rec.stock[c.macro] = st.n end
    end
  end
  Chars()[MyKey()] = rec
end
B.Record = Record
local function WhoKey()
  local k = DB().who
  if k and Chars()[k] and k ~= MyKey() then return k end
  return MyKey()
end
local function IsMe() return WhoKey() == MyKey() end
local function WhoRec() return Chars()[WhoKey()] end
-- the spec you picked in this window for that character; else the character's own
local function WhoSpec()
  local rec = WhoRec()
  local pick = DB().specFor and DB().specFor[WhoKey()]
  if pick and rec and StatsOf(rec.class, pick) then return pick end
  return IsMe() and (BF.SpecName and BF.SpecName()) or (rec and rec.spec)
end
-- class, stats, profession test, have and want for the character you shop for
local function Who()
  local me, rec = IsMe(), WhoRec()
  local _, myClass = UnitClass("player")
  local class = me and myClass or rec.class
  local spec = WhoSpec()
  local stats = StatsOf(class, spec) or (me and SpecStats()) or (rec and rec.stats) or {}
  local w = { me = me, class = class, spec = spec, stats = stats, rec = rec,
              level = me and UnitLevel("player") or (rec and rec.level) or UnitLevel("player") }
  w.has = function(prof) if me then return HasProfession(prof) end return rec.profs and rec.profs[prof] or false end
  -- how many you want: the "keep at least" number, raised to the "buy up to" stack when that is set
  w.want = function(sec, c)
    local t = me and BF.Target(sec, c) or (rec.targets and rec.targets[c.macro]) or 0
    return math.max(t, tonumber(DB().stack) or 0)
  end
  w.have = function(c, e)
    if me then
      local st = BF.stock[c.macro]
      return st and st.n or (e and e.best and API.GetItemCount(e.best.id)) or 0
    end
    return (rec.stock and rec.stock[c.macro]) or (e and e.best and rec.counts and rec.counts[e.best.id]) or 0
  end
  return w
end
local CLASS_NAME = { WARRIOR = "Warrior", ROGUE = "Rogue", HUNTER = "Hunter", PALADIN = "Paladin", SHAMAN = "Shaman",
                     DRUID = "Druid", PRIEST = "Priest", MAGE = "Mage", WARLOCK = "Warlock" }
local function ClassColored(class, text)
  local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
  if c and c.colorStr then return "|c" .. c.colorStr .. text .. "|r" end
  if c then return string.format("|cff%02x%02x%02x%s|r", c.r * 255, c.g * 255, c.b * 255, text) end
  return text
end
local function Ago(t)
  local s = math.max(0, time() - (t or time()))
  if s < 3600 then return L["just now"] elseif s < 86400 then return L["%d h ago"]:format(math.floor(s / 3600)) end
  return L["%d days ago"]:format(math.floor(s / 86400))
end

-- Less on screen: rows with nothing found at your level stay out,
-- a click on a section title folds it up, and a right-click on a row hides it for that character.
local function Hidden(key)
  local d = DB()
  d.hidden[key or WhoKey()] = d.hidden[key or WhoKey()] or {}
  return d.hidden[key or WhoKey()]
end
-- Sections in the order you buy them most (food, potions, stones, elixirs, flasks, scrolls, jujus); the rest after, in Pantry's order.
local RANK = { food = 1, basic = 2, potion = 3, protection = 4, weapon = 5, elixir = 6, flask = 7, scroll = 8, juju = 9 }
local function Ordered()
  local list = {}
  for i, sec in ipairs(BF.sections) do list[#list + 1] = { sec = sec, r = RANK[sec.kind or ""] or (100 + i) } end
  table.sort(list, function(a, b) return a.r < b.r end)
  for i, x in ipairs(list) do list[i] = x.sec end
  return list
end
local hiddenCount = 0
local function Rows()
  local rows, d = {}, DB()
  local w = Who()
  local class, stats = w.class, w.stats
  local hidden = Hidden()
  hiddenCount = 0
  for _, sec in ipairs(Ordered()) do
    if sec.kind and sec.cats and (d.all or not NEEDS[sec.kind] or w.has(NEEDS[sec.kind])) then
      local r = B.results[sec] or {}
      local title = sec.page or sec.title
      local head = { head = title, folded = d.collapsed[title], n = 0, short = 0 }
      local any = false
      for _, c in ipairs(sec.cats) do
        local e = r[c.key] or r[BF.StockKey and BF.StockKey(sec, c) or ""]
        local best = sec.kind == "potion" and c.key == "any"          -- "Best for my class": picked from the others
        if best then e = PotionPick(sec, r, class, stats) end
        local want = w.want(sec, c)
        local have = w.have(c, e)
        local row = { sec = sec, c = c, e = e, have = have, want = want, made = BF.HasMacro(c.macro), alt = best }
        row.short = want > 0 and have < want
        -- Only what fits your class and spec, even when the macro exists: the NP macros sit on the shared
        -- General tab, so "you made it" said nothing about this character (Mana Oil on a warrior).
        local fits = d.all or best or Fits(c, class, stats, sec)
        -- nothing found at this level: out, even when a target says you're short (flask
        -- targets on a level 11 character would fill the list with "nothing found")
        local found = e and e.best
        row.hidden = hidden[c.macro]
        if row.hidden and fits then hiddenCount = hiddenCount + 1 end
        if fits and (found or d.empty) and (not d.short or row.short) and (d.showHidden or not row.hidden) then
          if not any then rows[#rows + 1] = head; any = true end
          head.n = head.n + 1
          if row.short and found then head.short = head.short + 1 end
          if not head.folded then rows[#rows + 1] = row end
        end
      end
    end
  end
  return rows
end

-- ---------- the window ----------
local W, ROW = 790, 24
local COLS = { macro = 160, best = 215, cheap = 200, have = 60 }   -- the rest: "to buy" and the Buy button
local frame, content, rowFrames, status, shortBox, ahBox, allBox = nil, nil, {}, nil, nil, nil, nil
local autoOpened = false
local docked = false                             -- shown inside the auction house's Best Buys tab
local Refresh

-- ---------- buying at the auction house (direct buy, like Sugar Daddy) ----------
-- Buy asks the auction house for the item's current listings; the row then shows what it really costs and Confirm
-- pays it. Two clicks, so you always see the price before you pay. Stackable things (potions, food, elixirs, stones)
-- are commodities: you get the cheapest n at once. Others are bought one listing per Confirm.
local AH = C_AuctionHouse
local buy                                        -- { id, n, macro, step = search|quote|pay|buying, total, ... }
local function AHOpen() return AH and AuctionHouseFrame and AuctionHouseFrame:IsShown() end
local function Sorts()
  local e = Enum and Enum.AuctionHouseSortOrder
  return { { sortOrder = e and e.Price or 0, reverseSort = false } }
end
local function EndBuy(msg)
  if buy and buy.commodity and (buy.step == "quote" or buy.step == "pay") then pcall(AH.CancelCommoditiesPurchase) end
  buy = nil
  if msg then P(msg) end
  if Refresh then Refresh() end
end
local function Expire(b, step, secs, msg)
  C_Timer.After(secs, function() if buy == b and buy.step == step then EndBuy(msg) end end)
end
local function StartBuy(row)
  if buy or not AHOpen() then return end
  local e = row.e and row.e.best
  if not e then return end
  local key = AH.MakeItemKey(e.id)
  buy = { id = e.id, key = key, n = row.short and (row.want - row.have) or 1, macro = row.c.macro, step = "search" }
  local ok = pcall(AH.SendSearchQuery, key, Sorts(), true)
  if not ok then return EndBuy(L["the auction house didn't take the search; try again in a moment."]) end
  Expire(buy, "search", 10, L["no answer from the auction house; click Buy again."])
  Refresh()
end
local function Pay()
  if not (buy and buy.step == "pay") then return end
  buy.step = "buying"
  if buy.commodity then AH.ConfirmCommoditiesPurchase(buy.id, buy.n)
  else AH.PlaceBid(buy.auctionID, buy.total) end
  Expire(buy, "buying", 10, nil)
  Refresh()
end
local function OnCommodityResults(itemID)
  if not (buy and buy.step == "search" and itemID == buy.id) then return end
  local have = AH.GetCommoditySearchResultsQuantity and AH.GetCommoditySearchResultsQuantity(itemID) or 0
  if have == 0 then return EndBuy(L["there is no %s on the auction house right now."]:format(B.Name(buy.id))) end
  buy.n = math.min(buy.n, have)
  buy.commodity, buy.step = true, "quote"
  AH.StartCommoditiesPurchase(buy.id, buy.n)
  Expire(buy, "quote", 10, L["no price from the auction house; click Buy again."])
end
local function OnItemResults(itemKey)
  if not (buy and buy.step == "search" and itemKey and itemKey.itemID == buy.id) then return end
  for i = 1, (AH.GetNumItemSearchResults(buy.key) or 0) do
    local r = AH.GetItemSearchResultInfo(buy.key, i)
    if r and r.buyoutAmount and r.buyoutAmount > 0 and not r.containsOwnerItem then
      buy.auctionID, buy.total, buy.qty, buy.step = r.auctionID, r.buyoutAmount, r.quantity or 1, "pay"
      Expire(buy, "pay", 30, nil)
      return Refresh()
    end
  end
  EndBuy(L["nobody sells %s with a buyout right now."]:format(B.Name(buy.id)))
end
local buyEv = CreateFrame("Frame")
for _, e in ipairs({ "COMMODITY_SEARCH_RESULTS_UPDATED", "ITEM_SEARCH_RESULTS_UPDATED", "COMMODITY_PRICE_UPDATED",
                     "COMMODITY_PRICE_UNAVAILABLE", "COMMODITY_PURCHASE_SUCCEEDED", "COMMODITY_PURCHASE_FAILED",
                     "AUCTION_HOUSE_PURCHASE_COMPLETED", "AUCTION_HOUSE_SHOW_ERROR", "AUCTION_HOUSE_CLOSED" }) do
  pcall(buyEv.RegisterEvent, buyEv, e)
end
buyEv:SetScript("OnEvent", function(_, e, a, b)
  if not buy then return end
  if e == "COMMODITY_SEARCH_RESULTS_UPDATED" then OnCommodityResults(a)
  elseif e == "ITEM_SEARCH_RESULTS_UPDATED" then OnItemResults(a)
  elseif e == "COMMODITY_PRICE_UPDATED" then
    if buy.step == "quote" then
      buy.total, buy.step = b, "pay"
      Expire(buy, "pay", 30, nil)                  -- a price quote doesn't last: drop it if you don't confirm
      Refresh()
    end
  elseif e == "COMMODITY_PRICE_UNAVAILABLE" then EndBuy(L["the auction house has no price for that right now."])
  elseif e == "COMMODITY_PURCHASE_SUCCEEDED" or e == "AUCTION_HOUSE_PURCHASE_COMPLETED" then
    if buy.step == "buying" then
      local n = buy.commodity and buy.n or buy.qty or 1
      buy.step = "done"
      EndBuy(L["bought %d %s for %s."]:format(n, B.Name(buy.id), B.Money(buy.total)))
    end
  elseif e == "COMMODITY_PURCHASE_FAILED" then buy.step = "done"; EndBuy(L["the purchase failed (sold out or the price changed)."])
  elseif e == "AUCTION_HOUSE_SHOW_ERROR" then if buy.step == "buying" then buy.step = "done"; EndBuy(L["the auction house refused the purchase."]) end
  elseif e == "AUCTION_HOUSE_CLOSED" then EndBuy(nil) end
end)

local function Quality(id)
  local q = select(3, GetItemInfo(id))
  local c = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
  return c and c.hex or "|cffffffff"
end

local function ItemCell(parent, width)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(width, 20)
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetSize(20, 20); b.icon:SetPoint("LEFT", 1, 0)
  b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  b.border = b:CreateTexture(nil, "OVERLAY")         -- the quality frame bag items have
  b.border:SetTexture("Interface\\Common\\WhiteIconFrame"); b.border:SetAllPoints(b.icon)
  b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.text:SetPoint("LEFT", b.icon, "RIGHT", 4, 0); b.text:SetPoint("RIGHT", b, "RIGHT", -2, 0)
  b.text:SetJustifyH("LEFT"); b.text:SetWordWrap(false)
  b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
  local hl = b:GetHighlightTexture(); if hl then hl:SetAlpha(0.6) end
  b:RegisterForClicks("LeftButtonUp")
  b:SetScript("OnEnter", function(self)
    if not self.id then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if GameTooltip.SetItemByID then GameTooltip:SetItemByID(self.id) else GameTooltip:SetHyperlink("item:" .. self.id) end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(L["Price: %s"]:format(B.Money(self.price)) .. (self.src and (" (" .. L[self.src] .. ")") or ""), 1, 1, 1)
    GameTooltip:AddLine(L["Click: search it at the auction house. Shift-click: link it in chat."], .7, .7, .7, true)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", GameTooltip_Hide)
  b:SetScript("OnClick", function(self)
    if not self.id then return end
    if IsShiftKeyDown() then
      local link = select(2, GetItemInfo(self.id))
      if link and ChatEdit_InsertLink then ChatEdit_InsertLink(link) end
      return
    end
    Search({ (GetItemInfo(self.id)) or ("item:" .. self.id) })
  end)
  return b
end

local function SetItem(cell, e)
  cell.id, cell.price, cell.src = e and e.id, e and e.price, e and e.src
  if not e then cell.icon:SetTexture(nil); cell.border:Hide(); cell.text:SetText("|cff808080" .. L["nothing found"] .. "|r"); cell:EnableMouse(false); return end
  cell:EnableMouse(true)
  cell.icon:SetTexture(GetItemIcon(e.id) or 134400)
  local q = select(3, GetItemInfo(e.id))
  local qc = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
  if qc and q >= 2 then cell.border:SetVertexColor(qc.r, qc.g, qc.b); cell.border:Show() else cell.border:Hide() end
  local price = e.price and B.Money(e.price) or ("|cff808080" .. L["no price"] .. "|r")
  local src = e.src == "vendor" and (" |cff80c0ff" .. L["vendor"] .. "|r") or ""
  cell.text:SetText(Quality(e.id) .. B.Name(e.id) .. "|r  " .. price .. src)
end

local function RowFrame(i)
  local f = rowFrames[i]
  if f then return f end
  f = CreateFrame("Button", nil, content)
  f:SetSize(W - 50, ROW)
  f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  f.fold = f:CreateTexture(nil, "OVERLAY")            -- the [+] / [-] in front of a section title
  f.fold:SetSize(14, 14); f.fold:SetPoint("LEFT", 2, -3)
  f:SetScript("OnClick", function(self, button)
    local row = self.row
    if not row then return end
    local d = DB()
    if row.head then
      if IsShiftKeyDown() then                        -- Shift-click: fold or unfold every section
        local fold = not row.folded
        for _, sec in ipairs(BF.sections) do if sec.kind then d.collapsed[sec.page or sec.title] = fold or nil end end
      else
        d.collapsed[row.head] = (not row.folded) or nil
      end
    elseif button == "RightButton" then
      local h = Hidden()
      h[row.c.macro] = (not row.hidden) or nil
    else
      return
    end
    Refresh()
  end)
  f:SetScript("OnEnter", function(self)
    local row = self.row
    if not row then return end
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    if row.head then
      GameTooltip:SetText(row.head, 1, 1, 1)
      GameTooltip:AddLine((row.folded and L["Click: unfold it."] or L["Click: fold it up."]) .. " " .. L["Shift-click: all sections."], nil, nil, nil, true)
    else
      GameTooltip:SetText(row.c.label, 1, 1, 1)
      GameTooltip:AddLine(row.hidden and L["Right-click: show this row again."] or L["Right-click: hide this row for this character."], nil, nil, nil, true)
    end
    GameTooltip:Show()
  end)
  f:SetScript("OnLeave", GameTooltip_Hide)
  f:SetPoint("TOPLEFT", content, "TOPLEFT", 4, -(i - 1) * ROW)
  f.bg = f:CreateTexture(nil, "BACKGROUND"); f.bg:SetAllPoints(); f.bg:SetColorTexture(1, 1, 1, 0.04)
  f.head = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  f.head:SetPoint("LEFT", 20, -3)
  f.line = f:CreateTexture(nil, "ARTWORK")            -- a thin gold rule under each module, like the quest log
  f.line:SetColorTexture(1, .82, 0, .25); f.line:SetHeight(1)
  f.line:SetPoint("BOTTOMLEFT", 0, 2); f.line:SetPoint("BOTTOMRIGHT", 0, 2)
  f.macro = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  f.macro:SetPoint("LEFT", 6, 0); f.macro:SetWidth(COLS.macro - 8); f.macro:SetJustifyH("LEFT"); f.macro:SetWordWrap(false)
  f.best = ItemCell(f, COLS.best - 6); f.best:SetPoint("LEFT", COLS.macro, 0)
  f.cheap = ItemCell(f, COLS.cheap - 6); f.cheap:SetPoint("LEFT", COLS.macro + COLS.best, 0)
  f.have = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  f.have:SetPoint("LEFT", COLS.macro + COLS.best + COLS.cheap, 0); f.have:SetWidth(COLS.have); f.have:SetJustifyH("CENTER")
  f.buyBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  f.buyBtn:SetSize(66, 20); f.buyBtn:SetPoint("RIGHT", f, "RIGHT", -2, 0)
  f.buyBtn:SetScript("OnClick", function(self)
    local row = self:GetParent().row
    if buy and row and buy.macro == row.c.macro then Pay() elseif row then StartBuy(row) end
  end)
  f.buyBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText(L["Buy at the auction house"], 1, 1, 1)
    GameTooltip:AddLine(L["Buy looks up what it costs right now, Confirm pays that. Stackable items: the cheapest ones first; others one listing per Confirm."], nil, nil, nil, true)
    GameTooltip:Show()
  end)
  f.buyBtn:SetScript("OnLeave", GameTooltip_Hide)
  f.buy = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  f.buy:SetPoint("LEFT", f.have, "RIGHT", 4, 0); f.buy:SetPoint("RIGHT", f.buyBtn, "LEFT", -4, 0); f.buy:SetJustifyH("LEFT")
  f.buy:SetWordWrap(false)
  rowFrames[i] = f
  return f
end

local function ShowRow(f, row, odd)
  local isHead = row.head ~= nil
  f.row = row
  f.head:SetShown(isHead); f.line:SetShown(isHead); f.fold:SetShown(isHead)
  for _, k in ipairs({ "macro", "best", "cheap", "have", "buy" }) do f[k]:SetShown(not isHead) end
  f.buyBtn:Hide()
  f.bg:SetShown(not isHead and odd)
  f:SetAlpha((not isHead and row.hidden) and 0.45 or 1)
  if isHead then
    f.fold:SetTexture(row.folded and "Interface\\Buttons\\UI-PlusButton-Up" or "Interface\\Buttons\\UI-MinusButton-Up")
    local more = row.folded and ("  |cff909090" .. (row.n == 1 and L["%d row"] or L["%d rows"]):format(row.n)
      .. (row.short > 0 and (", |cffffb040" .. L["%d short"]:format(row.short) .. "|r") or "") .. "|r") or ""
    f.head:SetText(row.head .. more)
    return
  end
  local c, e = row.c, row.e
  f.macro:SetText(row.alt and ("|cffffd100" .. c.label .. "|r |cff707070" .. c.macro .. "|r") or ((row.made and "|cffffffff" or "|cff909090") .. c.label .. "|r |cff707070" .. c.macro .. "|r"))
  SetItem(f.best, e and e.best)
  SetItem(f.cheap, e and e.cheap and e.best and e.cheap.id ~= e.best.id and e.cheap or nil)
  if e and e.best and not (e.cheap and e.cheap.id ~= e.best.id) then f.cheap.text:SetText("|cff808080" .. L["same"] .. "|r") end
  if row.want > 0 then
    f.have:SetText((row.short and (row.have == 0 and "|cffff4040" or "|cffffb040") or "|cff40ff40") .. row.have .. " / " .. row.want .. "|r")
  else
    f.have:SetText("|cff909090" .. row.have .. "|r")
  end
  local n = row.short and (row.want - row.have) or 0
  local price = e and e.best and e.best.price
  if n > 0 then f.buy:SetText(n .. (price and (" = " .. B.Money(n * price)) or ""))
  else f.buy:SetText("") end
  -- the Buy button: only at the auction house, and not for what a vendor sells cheaper
  local best = e and e.best
  if not (AHOpen() and best and best.src ~= "vendor") then return end
  local mine = buy and buy.macro == c.macro
  f.buyBtn:Show()
  if mine and buy.step == "pay" then
    f.buyBtn:SetText(L["Confirm"]); f.buyBtn:Enable()
    local what = buy.commodity and buy.n or buy.qty or 1
    f.buy:SetText("|cffffd100" .. L["%d for %s"]:format(what, B.Money(buy.total)) .. "|r")
  elseif mine then
    f.buyBtn:SetText("..."); f.buyBtn:Disable()
  else
    f.buyBtn:SetText(L["Buy %d"]:format(n > 0 and n or 1)); f.buyBtn:SetEnabled(not buy)
  end
end

Refresh = function()
  if not (frame and frame:IsShown()) then return end
  local w = Who()
  if B.scanLevel and w.level ~= B.scanLevel and not B.Scanning() then   -- another level: its own best items
    B.Scan(Refresh, w.level)
  end
  local rows = Rows()
  local shown, total, missing = 0, 0, 0
  local d = DB()
  for i, row in ipairs(rows) do
    local f = RowFrame(i)
    ShowRow(f, row, i % 2 == 0)
    f:Show()
    shown = i
  end
  -- the total counts folded sections too: folding hides rows, not what you need
  local folded = d.collapsed
  d.collapsed = {}
  for _, row in ipairs(Rows()) do
    if row.short and row.e and row.e.best then
      missing = missing + 1
      if row.e.best.price then total = total + (row.want - row.have) * row.e.best.price end
    end
  end
  d.collapsed = folded
  for i = shown + 1, #rowFrames do rowFrames[i]:Hide() end
  content:SetHeight(math.max(1, shown * ROW))
  if frame.scroll.UpdateScrollChildRect then frame.scroll:UpdateScrollChildRect() end
  local src = Auctionator and L["Prices from Auctionator and the vendors you've visited."] or ("|cffff8040" .. L["Vendor prices only: install Auctionator for auction house prices."] .. "|r")
  if frame.hiddenBox then
    frame.hiddenBox.label:SetText(L["Show hidden rows"] .. (hiddenCount > 0 and (" (" .. hiddenCount .. ")") or ""))
  end
  local who = w.me and L["Level %d."]:format(UnitLevel("player"))
    or L["For %s, level %s, bags as of %s."]:format(ClassColored(w.class, w.rec.name or "?"), tostring(w.rec.level or "?"), Ago(w.rec.seen))
  status:SetText(who .. "  " .. src)
  if frame.who then frame.who:ShowChoice(); frame.spec:ShowChoice() end
  local t
  if B.Scanning() then t = L["Looking at prices..."]
  elseif not BF.HasPantry() then t = L["Install Neutze's Pantry: Best Buys lists the best items for its macros."]
  elseif shown == 0 then t = DB().short and L["You have everything you set a target for."] or L["Nothing found yet: open the auction house with Auctionator, or visit a vendor."]
  elseif missing > 0 then t = L["Short of %d"]:format(missing) .. (total > 0 and (":  |cffffffff" .. B.Money(total) .. "|r") or "")
  else t = L["You have everything you set a target for."] end
  frame.total:SetText(t)
end
B.Refresh = Refresh

local function Rescan() B.Scan(Refresh, Who().level); Refresh() end

local function SavePos()
  if autoOpened then return end                  -- next to the auction house: don't keep that spot
  local point, _, rel, x, y = frame:GetPoint(1)
  DB().pos = { point, rel, x, y }
end
local function PlaceSaved()
  frame:ClearAllPoints()
  local p = DB().pos
  if p then frame:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else frame:SetPoint("CENTER", UIParent, "CENTER", 0, 40) end
end

local function Check(parent, label, get, set)
  local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
  cb:SetSize(24, 24)
  local t = cb.text or cb.Text
  if not t then t = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); t:SetPoint("LEFT", cb, "RIGHT", 2, 0) end
  t:SetFontObject("GameFontHighlightSmall"); t:SetText(label)
  cb.label = t
  cb:SetChecked(get())
  cb:SetScript("OnClick", function(self) set(self:GetChecked() and true or false) end)
  if BF.Native then BF.Native(cb, t) end
  return cb
end

local function Header(parent, text, x)
  local h = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  h:SetPoint("TOPLEFT", x, 0); h:SetText(text)
  return h
end

-- Blizzard's own window: the portrait frame (like the bags, the quest log or the auction house), an inset list and
-- the buttons along the bottom. Older clients without it get the plain dialog frame.
-- A native dropdown (WowStyle1DropdownTemplate) where the client has it; else a button that steps through the
-- choices. choices() = { { label, on = bool, pick = fn }, ... }
local function Menu(parent, width, text, choices, tipTitle, tip)
  local dd
  if C_XMLUtil and C_XMLUtil.GetTemplateInfo and C_XMLUtil.GetTemplateInfo("WowStyle1DropdownTemplate") then
    local ok, d = pcall(CreateFrame, "DropdownButton", nil, parent, "WowStyle1DropdownTemplate")
    if ok and d and d.SetupMenu then
      dd = d
      dd:SetWidth(width)
      dd:SetupMenu(function(_, root)
        for _, ch in ipairs(choices()) do
          root:CreateRadio(ch.label, function() return ch.on end, function() ch.pick() end)
        end
      end)
      function dd:ShowChoice()
        if self.OverrideText then self:OverrideText(text()) elseif self.GenerateMenu then self:GenerateMenu() end
      end
    end
  end
  if not dd then
    dd = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    dd:SetSize(width, 22)
    dd:SetScript("OnClick", function()
      local list = choices()
      for i, ch in ipairs(list) do if ch.on then return (list[i + 1] or list[1]).pick() end end
      if list[1] then list[1].pick() end
    end)
    function dd:ShowChoice() self:SetText(text()) end
    tip = tip .. " " .. L["Click for the next one."]
  end
  dd:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(tipTitle, 1, 1, 1)
    GameTooltip:AddLine(tip, nil, nil, nil, true)
    GameTooltip:Show()
  end)
  dd:HookScript("OnLeave", GameTooltip_Hide)
  return dd
end

local function WhoChoices()
  local list, me = {}, MyKey()
  for key, rec in pairs(Chars()) do
    list[#list + 1] = { key = key, me = key == me, rec = rec,
      label = ClassColored(rec.class, rec.name or key) .. " |cff909090" .. (rec.level or "") .. "|r" .. (key == me and (" |cff909090" .. L["(you)"] .. "|r") or ""),
      on = key == WhoKey(), pick = function() DB().who = (key ~= me) and key or nil; Refresh() end }
  end
  table.sort(list, function(a, b) if a.me ~= b.me then return a.me end return (a.rec.name or "") < (b.rec.name or "") end)
  return list
end
local function SpecChoices()
  local w = Who()
  local list = {}
  for _, sp in ipairs(BF.SPECS and BF.SPECS[w.class] or {}) do
    local name = sp[1]
    list[#list + 1] = { label = BF.SpecLabel and BF.SpecLabel(name) or name, on = name == w.spec, pick = function()
      DB().specFor = DB().specFor or {}; DB().specFor[WhoKey()] = name; Refresh() end }
  end
  return list
end

local function Build()
  local ok, f = pcall(CreateFrame, "Frame", "NeutzeBestBuysFrame", UIParent, "ButtonFrameTemplate")
  if not ok then ok, f = pcall(CreateFrame, "Frame", "NeutzeBestBuysFrame", UIParent, "BasicFrameTemplateWithInset") end
  if not ok then
    f = CreateFrame("Frame", "NeutzeBestBuysFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    if f.SetBackdrop then
      f:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background", edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
                      tile = true, tileSize = 32, edgeSize = 32, insets = { left = 11, right = 12, top = 12, bottom = 11 } })
    end
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)
  end
  frame = f
  f:SetSize(W, 500)
  f:SetFrameStrata("HIGH")
  f:SetToplevel(true)
  f:SetClampedToScreen(true)
  f:SetMovable(true); f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", function(self) if not docked then self:StartMoving() end end)
  f:SetScript("OnDragStop", function(self) if docked then return end self:StopMovingOrSizing(); autoOpened = false; SavePos() end)
  tinsert(UISpecialFrames, "NeutzeBestBuysFrame")   -- Escape closes it
  f:Hide()

  local ICONPATH = "Interface\\Icons\\INV_Misc_Coin_02"
  if f.SetTitle then f:SetTitle("Neutze's Best Buys")
  else
    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    if f.TitleBg then title:SetPoint("CENTER", f.TitleBg, "CENTER", 0, 0) else title:SetPoint("TOP", 0, -14) end
    title:SetText("Neutze's Best Buys")
  end
  local portrait = f.PortraitContainer and f.PortraitContainer.portrait or f.portrait
  local hasPortrait = portrait ~= nil
  if f.SetPortraitToAsset then pcall(f.SetPortraitToAsset, f, ICONPATH)
  elseif portrait then
    if SetPortraitToTexture then pcall(SetPortraitToTexture, portrait, ICONPATH) else portrait:SetTexture(ICONPATH) end
  end
  local inset = f.Inset
  local left = hasPortrait and 64 or 12

  -- top: what the prices come from, and the two boxes
  status = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  f.spec = Menu(f, 150, function() local s = Who().spec; return s and (BF.SpecLabel and BF.SpecLabel(s) or s) or L["Spec"] end, SpecChoices, L["Spec"],
    L["Which stats count for the character you shop for. Starts on its spec from Neutze's Pantry; picking one here only changes this list."])
  f.spec:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -26)
  f.who = Menu(f, 150, function()
      local w = Who()
      return (w.me and L["Me: "] or L["For: "]) .. ClassColored(w.class, w.me and (UnitName("player") or "?") or (w.rec.name or "?"))
    end, WhoChoices, L["Shopping for"],
    L["The character whose list this is: its class, spec, professions, bags and targets. Your other characters show up here after they log in once with Best Buys."])
  f.who:SetPoint("RIGHT", f.spec, "LEFT", -6, 0)
  status:SetPoint("TOPLEFT", left, -32); status:SetPoint("RIGHT", f.who, "LEFT", -8, 0)
  status:SetJustifyH("LEFT"); status:SetWordWrap(false)
  shortBox = Check(f, L["Only what I'm short of"], function() return DB().short end, function(v) DB().short = v; Refresh() end)
  -- L["Open with the auction house"] and L["Show what doesn't fit my class"] moved to the Best Buys options page.
  ahBox = Check(f, L["Rows with nothing found"], function() return DB().empty end, function(v) DB().empty = v; Refresh() end)

  -- the list, in the inset
  local list = inset or f
  if inset then
    shortBox:SetPoint("BOTTOMLEFT", inset, "TOPLEFT", left - 8, 0)
  else
    shortBox:SetPoint("TOPLEFT", status, "BOTTOMLEFT", -4, -4)
  end
  ahBox:SetPoint("LEFT", shortBox.label, "RIGHT", 16, 0)
  allBox = Check(f, L["Show hidden rows"], function() return DB().showHidden end, function(v) DB().showHidden = v; Refresh() end)
  allBox:SetPoint("LEFT", ahBox.label, "RIGHT", 16, 0)
  f.hiddenBox = allBox

  local head = CreateFrame("Frame", nil, list)
  if inset then head:SetPoint("TOPLEFT", inset, "TOPLEFT", 6, -6)
  else head:SetPoint("TOPLEFT", shortBox, "BOTTOMLEFT", 4, -8) end
  head:SetSize(W - 40, 14)
  Header(head, L["Macro"], 4)
  Header(head, L["Best for you"], COLS.macro + 4)
  Header(head, L["Alternative"], COLS.macro + COLS.best + 4)
  Header(head, L["Have / target"], COLS.macro + COLS.best + COLS.cheap - 4)
  Header(head, L["To buy"], COLS.macro + COLS.best + COLS.cheap + COLS.have + 8)
  local rule = list:CreateTexture(nil, "ARTWORK")
  rule:SetColorTexture(1, 1, 1, .12); rule:SetHeight(1)
  rule:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, -3); rule:SetPoint("RIGHT", list, "RIGHT", -8, 0)

  local scroll = CreateFrame("ScrollFrame", nil, list, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", head, "BOTTOMLEFT", -2, -6)
  if inset then scroll:SetPoint("BOTTOMRIGHT", inset, "BOTTOMRIGHT", -26, 4)
  else scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -30, 40) end
  content = CreateFrame("Frame", nil, scroll)
  content:SetSize(W - 50, 1)
  scroll:SetScrollChild(content)
  f.scroll = scroll

  -- bottom: the buttons, right-aligned like Blizzard's windows
  local all = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  all:SetSize(180, 22); all:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -6, 4); all:SetText(L["Search what I'm short of"])
  all:SetScript("OnClick", function()
    local names, seen = {}, {}
    for _, row in ipairs(Rows()) do
      local e = row.short and row.e and row.e.best
      local n = e and e.src ~= "vendor" and GetItemInfo(e.id)
      if n and not seen[n] then seen[n] = true; names[#names + 1] = n end
    end
    if #names == 0 then P(L["nothing to search: you're short of nothing the auction house sells."]) else Search(names) end
  end)
  all:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine(L["Search what I'm short of"])
    GameTooltip:AddLine(L["Searches the best item of every row you're short of at the auction house (Auctionator lists them all at once)."], 1, 1, 1, true)
    GameTooltip:Show()
  end)
  all:SetScript("OnLeave", GameTooltip_Hide)
  local rescan = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  rescan:SetSize(100, 22); rescan:SetPoint("RIGHT", all, "LEFT", -2, 0); rescan:SetText(L["Rescan"])
  rescan:SetScript("OnClick", Rescan)
  -- To Auctionator (only with Auctionator installed): what you're short of becomes its "Neutze's Best Buys"
  -- shopping list. Nothing happens until you click it.
  local left = rescan
  if BF.AuctionatorList and Auctionator then
    local toAH = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    toAH:SetSize(130, 22); toAH:SetPoint("RIGHT", rescan, "LEFT", -2, 0); toAH:SetText(L["To Auctionator"])
    toAH:SetScript("OnClick", function() B.ToAuctionator() end)
    toAH:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      GameTooltip:AddLine(L["To Auctionator"])
      GameTooltip:AddLine(L["Makes Auctionator's shopping list \"Neutze's Best Buys\" from the best item of every row you're short of, with how many you need."], 1, 1, 1, true)
      GameTooltip:Show()
    end)
    toAH:SetScript("OnLeave", GameTooltip_Hide)
    left = toAH
  end
  f.total = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  f.total:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 14, 9); f.total:SetPoint("RIGHT", left, "LEFT", -8, 0)
  f.total:SetJustifyH("LEFT")

  f:SetScript("OnShow", function()
    if PlaySound and SOUNDKIT and not docked then pcall(PlaySound, SOUNDKIT.IG_CHARACTER_INFO_OPEN) end
    pcall(Record)
    shortBox:SetChecked(DB().short); ahBox:SetChecked(DB().empty); allBox:SetChecked(DB().showHidden)
    if not B.LastScan() then Rescan() else Refresh() end
  end)
  f:SetScript("OnHide", function()
    if PlaySound and SOUNDKIT and not docked then pcall(PlaySound, SOUNDKIT.IG_CHARACTER_INFO_CLOSE) end
    autoOpened = false
  end)
end

-- Every row you're short of (what the window shows, folded sections too) as an Auctionator shopping list.
function B.ToAuctionator()
  if not BF.AuctionatorList then P(L["needs a newer Neutze's Core."]); return end
  local items, seen = {}, {}
  local d = DB()
  local folded = d.collapsed
  d.collapsed = {}
  for _, row in ipairs(Rows()) do
    local e = row.short and row.e and row.e.best
    if e and e.src ~= "vendor" and not seen[e.id] then
      seen[e.id] = true
      items[#items + 1] = { id = e.id, qty = (row.want or 1) - (row.have or 0) }
    end
  end
  d.collapsed = folded
  local n, why, code = BF.AuctionatorList("Neutze's Best Buys", items)
  if n then P((n == 1 and L["Auctionator list \"Neutze's Best Buys\" made (%d item)."] or L["Auctionator list \"Neutze's Best Buys\" made (%d items)."]):format(n))
  else P((code == "empty" or why == "nothing to buy.") and L["nothing to put on the list: you're short of nothing the auction house sells."] or why) end
end

function B.Show()
  if not frame then Build() end
  if not frame:IsShown() then PlaceSaved() end
  frame:Show()
end
function B.Toggle()
  if docked then P(L["Best Buys is open in the auction house, on its Best Buys tab."]); return end
  if frame and frame:IsShown() then frame:Hide() else autoOpened = false; B.Show() end
end

-- ---------- a tab in the auction house (like Sugar Daddy) ----------
-- Made with LibAHTab, the tab library Auctionator and Sugar Daddy load. The window moves into the tab while the tab
-- is open and goes back to being its own window when you leave it. Without the library it opens beside the AH.
local TAB_ID = "NeutzeBestBuys"
local tabPanel
local function TabLib() return LibStub and LibStub("LibAHTab-1-0", true) end
local function Chrome(show)
  for _, k in ipairs({ "NineSlice", "PortraitContainer", "portrait", "CloseButton", "TitleContainer", "TitleBg", "Bg",
                       "TopTileStreaks", "TitleText" }) do
    local r = frame[k]
    if r and r.SetShown then r:SetShown(show) end
  end
end
local function SetEscape(on)
  for i = #UISpecialFrames, 1, -1 do if UISpecialFrames[i] == "NeutzeBestBuysFrame" then table.remove(UISpecialFrames, i) end end
  if on then tinsert(UISpecialFrames, "NeutzeBestBuysFrame") end
end
local function Dock()
  if not frame then Build() end
  docked, autoOpened = true, false
  frame:Hide()
  frame:SetParent(tabPanel)
  frame:ClearAllPoints(); frame:SetAllPoints(tabPanel)
  frame:SetFrameStrata(tabPanel:GetFrameStrata())
  Chrome(false); SetEscape(false)
  frame:Show()
end
local function Undock()
  if not (frame and docked) then return end
  frame:Hide()
  docked = false
  frame:SetParent(UIParent)
  frame:SetFrameStrata("HIGH")
  frame:SetSize(W, 500)
  Chrome(true); SetEscape(true)
  PlaceSaved()
end
-- Best Buys sits right before Sugar Daddy's tab. LibAHTab lines its tabs up in the order
-- they were made, each anchored to the one before, so ours moves in that list and the row is anchored again.
local function PlaceTab()
  local lib = TabLib()
  local st = lib and lib.internalState
  if not (st and st.Tabs and lib:DoesIDExist(TAB_ID) and lib:DoesIDExist("SugarDaddy")) then return end
  local tabs, mine, sd = st.Tabs, lib:GetButton(TAB_ID), lib:GetButton("SugarDaddy")
  local mi, si
  for i, t in ipairs(tabs) do if t == mine then mi = i elseif t == sd then si = i end end
  if not (mi and si) or mi == si - 1 then return end
  local gap = 0
  if tabs[2] then local _, _, _, x = tabs[2]:GetPoint(1); gap = x or 0 end
  local _, _, _, x1, y1 = tabs[1]:GetPoint(1)
  table.remove(tabs, mi)
  for i, t in ipairs(tabs) do if t == sd then table.insert(tabs, i, mine); break end end
  for i, t in ipairs(tabs) do
    t:ClearAllPoints()
    if i == 1 then t:SetPoint("TOPLEFT", st.rootFrame, "TOPLEFT", x1 or 0, y1 or 0)
    else t:SetPoint("TOPLEFT", tabs[i - 1], "TOPRIGHT", gap, 0) end
  end
end
local function MakeTab()
  if tabPanel then return true end
  local lib = TabLib()
  if not (lib and AuctionHouseFrame) then return false end
  local p = CreateFrame("Frame", "NeutzeBestBuysAHTab", AuctionHouseFrame)
  p:SetPoint("TOPLEFT", 4, -28); p:SetPoint("BOTTOMRIGHT", -4, 27)
  if not pcall(lib.CreateTab, lib, TAB_ID, p, L["Best Buys"], "Neutze's Best Buys") then return false end
  p:SetScript("OnShow", Dock)
  p:SetScript("OnHide", Undock)
  tabPanel = p
  return true
end

-- ---------- next to the auction house ----------
local function OpenWithAH()
  if not DB().withAH or not BF.HasPantry() then return end
  local ah = AHFrame()
  if not frame then Build() end
  if frame:IsShown() and not autoOpened then return end   -- you opened it yourself: leave it where it is
  autoOpened = true
  frame:ClearAllPoints()
  if ah then frame:SetPoint("TOPLEFT", ah, "TOPRIGHT", 6, 0) else PlaceSaved() end
  frame:Show()
  C_Timer.After(2, function() if frame:IsShown() then Rescan() end end)   -- Auctionator has fresh prices by then
end

-- ---------- minimap button and LibDataBroker launcher ----------
local function Tooltip(tt)
  tt:AddLine("Neutze's Best Buys")
  tt:AddLine(L["Click: the best and cheapest item for every Pantry macro."], 1, 1, 1, true)
  tt:AddLine(L["Right-click: settings."], .7, .7, .7)
end
local function OnClick(_, button)
  if button == "RightButton" then BF.Open() else B.Toggle() end
end

local mini
local function PlaceMini()
  local a = math.rad(AccountDB().angle or 200)
  local r = (Minimap:GetWidth() / 2) + 6
  mini:ClearAllPoints()
  mini:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end
local function MinimapButton()
  if mini or not Minimap then return end
  mini = CreateFrame("Button", "NeutzeBestBuysMinimapButton", Minimap)
  mini:SetSize(31, 31); mini:SetFrameStrata("MEDIUM"); mini:SetFrameLevel(8)
  mini:RegisterForClicks("LeftButtonUp", "RightButtonUp"); mini:RegisterForDrag("LeftButton")
  mini:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  local bg = mini:CreateTexture(nil, "BACKGROUND"); bg:SetSize(20, 20); bg:SetPoint("CENTER")
  bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
  local icon = mini:CreateTexture(nil, "ARTWORK"); icon:SetSize(18, 18); icon:SetPoint("CENTER")
  icon:SetTexture("Interface\\Icons\\INV_Misc_Coin_02")
  local border = mini:CreateTexture(nil, "OVERLAY"); border:SetSize(53, 53); border:SetPoint("TOPLEFT")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  mini:SetScript("OnClick", OnClick)
  mini:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_LEFT"); Tooltip(GameTooltip); GameTooltip:Show() end)
  mini:SetScript("OnLeave", GameTooltip_Hide)
  mini:SetScript("OnDragStart", function(self)
    self:SetScript("OnUpdate", function()
      local mx, my = Minimap:GetCenter()
      local s = Minimap:GetEffectiveScale()
      local cx, cy = GetCursorPosition()
      AccountDB().angle = math.deg(math.atan2(cy / s - my, cx / s - mx))
      PlaceMini()
    end)
  end)
  mini:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  PlaceMini()
end

local dbicon
local function SetMinimapShown(on)
  AccountDB().shown = on
  if dbicon then
    AccountDB().hide = not on
    if on then dbicon:Show("NeutzeBestBuys") else dbicon:Hide("NeutzeBestBuys") end
    return
  end
  if on then MinimapButton() end
  if mini then mini:SetShown(on) end
end

local function SetupLaunchers()
  local ldb = LibStub and LibStub("LibDataBroker-1.1", true)
  local obj = ldb and ldb:NewDataObject("Neutze's Best Buys", {
    type = "launcher", label = L["Best Buys"], icon = "Interface\\Icons\\INV_Misc_Coin_02",
    OnClick = OnClick, OnTooltipShow = Tooltip,
  })
  dbicon = obj and LibStub("LibDBIcon-1.0", true)
  if dbicon then
    local a = AccountDB(); a.hide = not a.shown
    pcall(dbicon.Register, dbicon, "NeutzeBestBuys", obj, a)
  elseif AccountDB().shown then
    MinimapButton()
  end
end

-- The Best Buys options page shows these boxes; the window keeps only the ones that change what you see.
function B.OptionBoxes(p, anchor)
  local m = Check(p, L["Minimap button"], function() return AccountDB().shown end, SetMinimapShown)
  m:SetPoint("LEFT", anchor, "RIGHT", 12, 0)
  local a = Check(p, L["Open with the auction house"], function() return DB().withAH end, function(v) DB().withAH = v end)
  a:SetPoint("LEFT", m.label, "RIGHT", 10, 0)
  local all = Check(p, L["Show what doesn't fit my class"], function() return DB().all end, function(v) DB().all = v; Refresh() end)
  all:SetPoint("LEFT", a.label, "RIGHT", 10, 0)
  -- "Buy up to": every row aims for at least this many; 0 keeps the "keep at least" numbers of Glow and Restock.
  local lbl = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  lbl:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", -128, -10)
  lbl:SetText(L["Buy up to (0: use \"Keep at least\")"])
  local box = CreateFrame("EditBox", nil, p, "InputBoxTemplate")
  box:SetSize(32, 20); box:SetAutoFocus(false); box:SetNumeric(true); box:SetMaxLetters(3)
  box:SetPoint("LEFT", lbl, "RIGHT", 10, 0)
  box:SetText(tostring(DB().stack or 0))
  local function apply(b) local n = tonumber(b:GetText()); if n then DB().stack = n end; b:SetText(tostring(DB().stack or 0)); Refresh() end
  box:SetScript("OnEnterPressed", function(b) apply(b); b:ClearFocus() end)
  box:SetScript("OnEditFocusLost", apply)
  box:SetScript("OnEnter", function(b)
    GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
    GameTooltip:SetText(L["Buy up to"], 1, 1, 1)
    GameTooltip:AddLine(L["How many of each item the window, the Buy button and To Auctionator aim for. A higher \"Keep at least\" number still wins (arrows). 0: only the \"Keep at least\" numbers."], nil, nil, nil, true)
    GameTooltip:Show()
  end)
  box:SetScript("OnLeave", GameTooltip_Hide)
  return lbl
end

-- ---------- events ----------
local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "BAG_UPDATE_DELAYED", "GET_ITEM_INFO_RECEIVED" }) do
  pcall(ev.RegisterEvent, ev, e)
end
local pending = false
local function Soon()
  if pending then return end
  pending = true
  C_Timer.After(0.5, function() pending = false; Refresh() end)
end
local recPending = false
local function RecordSoon()
  if recPending then return end
  recPending = true
  C_Timer.After(3, function() recPending = false; pcall(Record) end)
end
ev:SetScript("OnEvent", function(_, e)
  if e == "PLAYER_LOGIN" or e == "BAG_UPDATE_DELAYED" then RecordSoon() end
  if e == "PLAYER_LOGIN" then SetupLaunchers()
  elseif e == "AUCTION_HOUSE_SHOW" then
    C_Timer.After(0.1, function()
      if pcall(MakeTab) and tabPanel then
        pcall(PlaceTab); C_Timer.After(1, function() pcall(PlaceTab) end)   -- Sugar Daddy may make its tab later
        if frame and frame:IsShown() and not docked then frame:Hide() end   -- the tab takes over from the window
        if DB().withAH and BF.HasPantry() then
          pcall(TabLib().SetSelected, TabLib(), TAB_ID)
          C_Timer.After(2, function() if docked then Rescan() end end)   -- Auctionator has fresh prices by then
        end
      else
        OpenWithAH()
      end
    end)
  elseif e == "AUCTION_HOUSE_CLOSED" then if frame and autoOpened then frame:Hide() end; Undock()
  else Soon() end
end)

-- ---------- setup window (asked once per account; Core's BF.RegisterSetup) ----------
if BF and BF.RegisterSetup then
  BF.RegisterSetup({
    key = "bestbuys", order = 23, title = L["Neutze's Best Buys"],
    intro = L["Best Buys lists the best items for your level to buy at the auction house. You can change it later on its options page."],
    build = function(ui)
      local d = DB()
      local stack = ui:Number(L["Buy up to this many of each item (off: up to my \"keep at least\" number)"], d.stack, 99)
      local ah = ui:Check(L["Open with the auction house"], d.withAH)
      local mm = ui:Check(L["Minimap button"], AccountDB().shown ~= false)
      return function() return { stack = stack(), withAH = ah(), minimap = mm() } end
    end,
    apply = function(v)
      local d = DB()
      if v.stack ~= nil then d.stack = v.stack end
      if v.withAH ~= nil then d.withAH = v.withAH end
      if v.minimap ~= nil then pcall(SetMinimapShown, v.minimap) end
    end,
  })
end
