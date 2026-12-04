-- Neutze's Junk: at a vendor, sells your grey items. Plain food and drinks (no Well Fed) count as junk too, as you
-- choose: None (default), Low (all but the strongest food and the strongest drink) or All. Hold Shift when opening
-- the vendor to skip. Raw fish and cooking ingredients are never junk. Prints what it sold. With Neutze's Restock it sells first and Restock buys after.
-- Destroy one now (button, /np junk free, a key): destroys the junk stack with the lowest sell value (price x stack):
-- greys, plain food and drinks of your choice, and (a switch, off by default) herbs and trade goods a vendor sells
-- (vials, thread, flux), and on a character without mana every drink. Raw fish and cooking ingredients never. It
-- says what it destroyed. Only on your click, after a confirm box: no automatic destroying when bags are full.
-- Your lists (account-wide): keep (never sold or destroyed) and sell (always sold, never destroyed for it). At most 12
-- stacks per vendor visit by default, so every one can be bought back. Per character: NeutzePantryCharDB.junk.
local BF = NeutzePantry
if not BF or not BF.Needs or not BF.Needs("Neutze's Junk", 2) then return end
local GetItemInfo = BF.API.GetItemInfo
local P = BF.Printer("Neutze's Junk")
local _, ns = ...
local L = ns.L

local function DB()
  NeutzePantryCharDB = NeutzePantryCharDB or {}
  local d = NeutzePantryCharDB.junk
  if not d then d = { grey = true, foodMode = "none", chat = true }; NeutzePantryCharDB.junk = d end
  if d.fullAsk == nil then d.fullAsk = false end
  if d.sellNoMana == nil then d.sellNoMana = false end   -- no mana: sell plain drinks at the vendor too
  if d.potions == nil then d.potions = false end  -- "value": spare potions count too (keeps the best of each)
  d.order = d.order or "cheap"   -- what to destroy: "cheap" = cheapest junk; "value" = worth the least of everything   -- bags full: suggest the cheapest junk with the confirm box
  if d.max12 == nil then d.max12 = true end   -- sell at most 12 stacks per visit: all of them can be bought back
  if not d.foodMode then           -- older settings: food on/off plus "keep the strongest"
    d.foodMode = (not d.food) and "none" or (d.keepBest == false and "all" or "low")
    d.food, d.keepBest = nil, nil
  end
  d.trash, d.free = nil, nil                            -- the automatic keep-a-slot-free option is gone
  if d.trashMore == nil then d.trashMore = false end     -- herbs and vendor trade goods: only when you switch it on
  if d.drinkNoMana == nil then d.drinkNoMana = false end -- no mana: drinks are junk to destroy (only when you switch it on)
  if d.trashSpices == nil then d.trashSpices = false end -- Mild Spices may be destroyed (only when you switch it on)
  if d.noCity == nil then d.noCity = true end           -- never destroy in a capital or a rest area (bank characters)
  d.askOver = d.askOver or 0                              -- copper: ask only above this (0: always; e.g. 1s); Mild Spices may be destroyed
  return d
end

local function Value(use) local m = 0; for s in (use:gsub(",", "")):gmatch("(%d+)") do m = math.max(m, tonumber(s)) end; return m end
-- Buff food is never plain: it says "well fed", has a second effect ("also restores 8 mana every 5 seconds",
-- "also increases your agility") or a buff that lasts minutes ("for 15 min"). Plain food and drink last seconds.
local function BuffFood(text)
  return text:find("well fed", 1, true) or text:find("nutritious", 1, true) or text:find("%f[%a]also%f[%A]")
    or text:find("%d+ min") ~= nil
end
-- "food" or "drink" with its strength, for plain food / drinks (you sit to eat or drink, no Well Fed).
local function Plain(text)
  local p = text:find("use:", 1, true)
  local use = p and text:sub(p) or ""
  if use == "" or not text:find("remain seated", 1, true) or BuffFood(text) then return end
  if use:find("mana", 1, true) then return "drink", Value(use) end
  if use:find("health", 1, true) then return "food", Value(use) end
end

-- Never junk: raw fish and other cooking ingredients. Some raw fish can be eaten
-- ("remain seated", restores health), so it would pass as plain food. Skip anything named "Raw ...", the
-- edible fish without "raw" in the name, and every trade good (class 7: meat, fish, cooking reagents).
local KEEP = { [13755] = true, [13757] = true, [13888] = true }   -- Winter Squid, Lightning Eel, Darkclaw Lobster
local function Ingredient(id)
  if KEEP[id] then return true end
  local name, _, _, _, _, _, _, _, _, _, _, classID = GetItemInfo(id)
  if classID == 7 then return true end
  return name and (BF.Normalize and BF.Normalize(name) or name:lower()):find("%f[%a]raw%f[%A]") ~= nil
end

-- Trade goods a vendor sells: a few known ones, plus every trade good Junk has seen at a vendor (account-wide).
local VENDOR = { [3371] = true, [3372] = true, [8925] = true, [18256] = true,                 -- vials
  [2320] = true, [2321] = true, [4291] = true, [8343] = true, [14341] = true,                  -- thread
  [2880] = true, [3466] = true, [2324] = true, [2325] = true, [2604] = true, [2605] = true,     -- flux, bleach, dyes
  [4340] = true, [4341] = true, [4342] = true, [6260] = true, [6261] = true, [10290] = true,
  [4399] = true, [4400] = true }                                                               -- gun stocks
local function Seen()
  NeutzePantryDB = NeutzePantryDB or {}
  NeutzePantryDB.junkVendorGoods = NeutzePantryDB.junkVendorGoods or {}
  return NeutzePantryDB.junkVendorGoods
end
local function RememberVendor()
  local seen = Seen()
  if not NeutzePantryDB.junkVendorV then      -- the list from before 0.1.1 also held limited-supply goods: start again
    NeutzePantryDB.junkVendorV = 2
    wipe(seen)
  end
  for i = 1, (GetMerchantNumItems and GetMerchantNumItems() or 0) do
    local link = GetMerchantItemLink(i)
    local id = link and tonumber(link:match("item:(%d+)"))
    -- Only what the vendor never runs out of: a limited-supply trade good (a rare reagent) is not junk.
    local avail
    if GetMerchantItemInfo then avail = select(5, GetMerchantItemInfo(i))
    elseif C_MerchantFrame and C_MerchantFrame.GetItemInfo then local info = C_MerchantFrame.GetItemInfo(i); avail = info and info.numAvailable end
    if id and avail == -1 and BF.ItemClass(id) == 7 then seen[id] = true end
  end
end
-- Herb, or a trade good a vendor sells, that may be destroyed. Never cooking: raw, spices, salt, flour, meat.
local MILD_SPICES = 2678                -- the one cooking ingredient you may destroy, if you want (switch)
local function Spare(id)
  local name, _, _, _, _, _, _, _, _, _, _, classID, sub = GetItemInfo(id)
  if classID ~= 7 or not name then return end
  local n = BF.Normalize and BF.Normalize(name) or name:lower()      -- other languages: rewritten into English words
  if id == MILD_SPICES then return DB().trashSpices and "vendor" or nil end
  if n:find("%f[%a]raw%f[%A]") or BF.has(n, "spice", "salt", "flour") or KEEP[id] or sub == 8 then return end
  if sub == 9 then return "herb" end
  if VENDOR[id] or Seen()[id] then return "vendor" end
end
local function HasMana() return (UnitPowerMax("player", 0) or 0) > 0 end

-- Your own lists (account-wide): keep = never sold or destroyed, even a grey; sell = always sold at a vendor (sold
-- only: "Destroy one now" never picks an item for being on it). /np junk keep <item>, /np junk sell <item>.
local function Lists()
  NeutzePantryDB = NeutzePantryDB or {}
  NeutzePantryDB.junkKeep = NeutzePantryDB.junkKeep or {}
  NeutzePantryDB.junkSell = NeutzePantryDB.junkSell or {}
  return NeutzePantryDB.junkKeep, NeutzePantryDB.junkSell
end

local function SlotInfo(bag, slot)
  if C_Container and C_Container.GetContainerItemInfo then
    local i = C_Container.GetContainerItemInfo(bag, slot)
    if i then return i.itemID, i.quality, i.stackCount, i.isLocked, i.hasNoValue end
    return
  end
  local _, count, locked, quality, _, _, link, _, noValue, id = GetContainerItemInfo(bag, slot)
  return id or (link and tonumber(link:match("item:(%d+)"))), quality, count, locked, noValue
end
local UseItem = (C_Container and C_Container.UseContainerItem) or UseContainerItem

-- Junk in your bags: { bag, slot, id, count, price, kind, v }. Greys (when grey is on), and plain food and drinks
-- per foodMode ("low": not the strongest of each kind). forTrash: also items with no sell price, and the extra
-- destroy-only candidates in the third list (herbs, vendor trade goods, drinks on a character without mana).
local function Pick(forTrash)
  local d = DB()
  local greys, plain, extra = {}, {}, {}
  local noMana = forTrash and d.drinkNoMana and not HasMana()
  local sellDrinks = not forTrash and d.sellNoMana and not HasMana()   -- selling: plain drinks are junk without mana
  local keep, always = Lists()
  for bag = 0, 4 do
    for slot = 1, (BF.GetNumSlots(bag) or 0) do
      local id, quality, count, locked, noValue = SlotInfo(bag, slot)
      if id and not locked and not keep[id] and (forTrash or not noValue) then
        local price = select(11, GetItemInfo(id)) or 0
        if price > 0 or forTrash then
          if not forTrash and always[id] then
            greys[#greys + 1] = { bag = bag, slot = slot, id = id, count = count or 1, price = price }
          elseif d.grey and quality == 0 then
            greys[#greys + 1] = { bag = bag, slot = slot, id = id, count = count or 1, price = price }
          elseif quality and quality <= 1 then
            local e = { bag = bag, slot = slot, id = id, count = count or 1, price = price }
            local spare = forTrash and d.trashMore and price > 0 and Spare(id)
            if spare then
              e.kind = spare; extra[#extra + 1] = e
            elseif (d.foodMode ~= "none" or noMana or sellDrinks) and not Ingredient(id) then
              local _, text = BF.BagText(bag, slot)
              local kind, v = Plain(text or "")
              if kind == "drink" and sellDrinks then
                e.kind, e.v = kind, v; greys[#greys + 1] = e
              elseif kind == "drink" and noMana then
                e.kind, e.v = kind, v; extra[#extra + 1] = e
              elseif kind and d.foodMode ~= "none" then
                e.kind, e.v = kind, v; plain[#plain + 1] = e
              end
            end
          end
        end
      end
    end
  end
  local food = {}
  if #plain > 0 then
    local best = {}
    for _, e in ipairs(plain) do best[e.kind] = math.max(best[e.kind] or 0, e.v) end
    for _, e in ipairs(plain) do
      if d.foodMode == "all" or e.v < best[e.kind] then food[#food + 1] = e end
    end
  end
  return greys, food, extra
end
local function SellList()
  local greys, food = Pick(false)
  for _, e in ipairs(food) do greys[#greys + 1] = e end
  return greys
end

local J = {}
BF.Junk = J
local selling = false
-- With a trade, the mail, the bank or the auction house open, using a bag item no longer means "sell it": stop.
local function OtherWindow()
  for _, n in ipairs({ "TradeFrame", "MailFrame", "BankFrame", "AuctionFrame", "AuctionHouseFrame", "GuildBankFrame" }) do
    local f = _G[n]
    if f and f.IsShown and f:IsShown() then return true end
  end
  return false
end
function J.Sell(after)
  if selling or IsShiftKeyDown() or InCombatLockdown() then if after then after() end; return end
  local list = SellList()
  if #list == 0 then if after then after() end; return end
  local left = 0
  if DB().max12 and #list > 12 then          -- the vendor's buyback holds 12: sell the 12 worth the most
    table.sort(list, function(a, b) return a.price * a.count > b.price * b.count end)
    left = #list - 12
    for i = #list, 13, -1 do list[i] = nil end
  end
  selling = true
  local k, total, n = 0, 0, 0
  local function step()
    k = k + 1
    local e = list[k]
    if not e or not MerchantFrame or not MerchantFrame:IsShown() or OtherWindow() then
      selling = false
      if n > 0 and DB().chat then
        P((n == 1 and L["sold %d item for %s."] or L["sold %d items for %s."]):format(n, BF.Money(total))
          .. (left > 0 and (" " .. (left == 1 and L["%d more stack next time (at most 12 per visit, so all can be bought back)."]
                                              or L["%d more stacks next time (at most 12 per visit, so all can be bought back)."]):format(left)) or ""))
      end
      if after then C_Timer.After(0.5, after) end
      return
    end
    local id = SlotInfo(e.bag, e.slot)
    if id == e.id then
      UseItem(e.bag, e.slot)
      n, total = n + e.count, total + e.price * e.count
    end
    C_Timer.After(0.2, step)
  end
  step()
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("MERCHANT_SHOW"); ev:RegisterEvent("MERCHANT_CLOSED")
ev:SetScript("OnEvent", function(_, e)
  if e == "MERCHANT_CLOSED" then selling = false; return end
  pcall(RememberVendor)
  if DB().debug then                         -- /np junk debug: what Junk sees when the vendor opens
    local greys, food = Pick(false)
    P(L["vendor open: %d grey or sell-list stacks, %d food or drink stacks to sell."]:format(#greys, #food)
      .. (IsShiftKeyDown() and (" " .. L["Shift is held: skipped."]) or ""))
  end
  -- Repair and Restock wait for us when we are installed: sell first, so the money from the sale pays the repair,
  -- then repair, then buy.
  C_Timer.After(0.1, function()
    J.Sell(function()
      if BF.RepairNow then BF.RepairNow() end
      if BF.RestockNow then BF.RestockNow() end
    end)
  end)
end)

-- ---------- destroy one now ----------
-- Capital cities and rest areas (inns): a character standing there may be a bank character, so nothing is destroyed.
local CAPITAL_MAPS = { [1453] = true, [1454] = true, [1455] = true, [1456] = true, [1457] = true, [1458] = true }
local CAPITAL_NAMES = { ["stormwind city"] = true, ["sturmwind"] = true, ["ironforge"] = true, ["eisenschmiede"] = true,
  ["darnassus"] = true, ["orgrimmar"] = true, ["thunder bluff"] = true, ["donnerfels"] = true, ["undercity"] = true,
  ["unterstadt"] = true }
local function InCapital()
  if IsResting and IsResting() then return true end      -- inns and every other rest area count too
  local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
  if map and CAPITAL_MAPS[map] then return true end
  local zone = GetRealZoneText and GetRealZoneText()
  return zone ~= nil and CAPITAL_NAMES[zone:lower()] == true
end
local function CityBlocks()
  if DB().noCity and InCapital() then P(L["nothing destroyed in a capital city or a rest area."]); return true end
end
local Pickup = (C_Container and C_Container.PickupContainerItem) or PickupContainerItem
-- The next thing to destroy: of all junk (greys, food and drinks, herbs, vendor trade goods), the stack with the
-- lowest sell value; on a tie the weaker food first.
-- "Worth the least of everything" (order = "value"): greys, white gear, white trade goods (not cooking ingredients)
-- and spare plain food and drinks. Your best food stack stays, and on a character with mana your best drink stack.
-- Never: anything green or better, quest items, ammunition, reagents, bags, keys, potions and other consumables,
-- profession tools, campfire wood and flint, raw fish, Well Fed food, your keep list. A stack is worth its
-- Auctionator price when Auctionator knows one (or the vendor price if that is higher), times the count.
local TOOLS = { [2901] = true, [7005] = true, [5956] = true, [6256] = true, [6219] = true, [5060] = true,
  [6218] = true, [6339] = true, [11130] = true, [11145] = true, [16207] = true, [9149] = true,
  [6365] = true, [6366] = true, [6367] = true, [12225] = true, [19022] = true, [19970] = true,
  [4471] = true, [4470] = true }                                     -- campfire: Flint and Tinder, Simple Wood
local function AHPrice(id)
  local A = Auctionator and Auctionator.API and Auctionator.API.v1
  if not (A and A.GetAuctionPriceByItemID) then return end
  local ok, p = pcall(A.GetAuctionPriceByItemID, "Neutze's Junk", id)
  if ok and type(p) == "number" then return p end
end
local function NotCooking(id)
  local name, _, _, _, _, _, _, _, _, _, _, _, sub = GetItemInfo(id)
  if not name then return false end
  if id == MILD_SPICES then return DB().trashSpices end
  local n = BF.Normalize and BF.Normalize(name) or name:lower()
  return not (n:find("%f[%a]raw%f[%A]") or BF.has(n, "spice", "salt", "flour") or KEEP[id] or sub == 8)
end
-- A potion you drink at once: "Use: Restores 140 to 180 health." Healing first (Rejuvenation restores both).
local function Potion(text)
  local p = text:find("use:", 1, true)
  local use = p and text:sub(p) or ""
  if use == "" or text:find("remain seated", 1, true) or text:find("healthstone", 1, true) then return end
  if use:find("restores %d+ to %d+ health") then return "heal", Value(use) end
  if use:find("restores %d+ to %d+ mana") then return "manapot", Value(use) end
end
local function ValueVictim()
  local keep = Lists()
  local mana = HasMana()
  local all, eat = {}, { food = {}, drink = {}, heal = {}, manapot = {} }
  local potions = DB().potions
  for bag = 0, 4 do
    for slot = 1, (BF.GetNumSlots(bag) or 0) do
      local id, quality, count, locked = SlotInfo(bag, slot)
      if id and not locked and not keep[id] and quality and quality <= 1 then
        local _, _, _, _, _, _, _, _, _, _, price, classID = GetItemInfo(id)
        price = price or 0
        local e = { bag = bag, slot = slot, id = id, count = count or 1, price = math.max(price, AHPrice(id) or 0) }
        if quality == 0 then
          all[#all + 1] = e
        elseif classID == 0 then
          if not Ingredient(id) then
            local _, text = BF.BagText(bag, slot)
            local kind, v = Plain(text or "")
            if not kind and potions then kind, v = Potion(text or "") end
            if kind then e.kind, e.v = kind, v; table.insert(eat[kind], e) end
          end
        elseif (classID == 2 or classID == 4) and price > 0 and not TOOLS[id] then
          all[#all + 1] = e
        elseif classID == 7 and price > 0 and not TOOLS[id] and NotCooking(id) then
          all[#all + 1] = e
        end
      end
    end
  end
  for kind, l in pairs(eat) do
    table.sort(l, function(a, b) if a.v ~= b.v then return a.v > b.v end return a.count > b.count end)
    -- keep the best stack of food and healing potions; of drinks and mana potions only on a character with mana
    local first = (kind == "food" or kind == "heal" or mana) and 2 or 1
    for i = first, #l do all[#all + 1] = l[i] end
  end
  table.sort(all, function(a, b)
    local x, y = a.price * a.count, b.price * b.count
    if x ~= y then return x < y end
    return (a.v or 0) < (b.v or 0)
  end)
  return all[1]
end

local function Victim()
  if DB().order == "value" then return ValueVictim() end
  local greys, food, extra = Pick(true)
  local all = {}
  for _, l in ipairs({ greys, food, extra }) do for _, e in ipairs(l) do all[#all + 1] = e end end
  table.sort(all, function(a, b)
    local x, y = a.price * a.count, b.price * b.count
    if x ~= y then return x < y end
    return (a.v or 0) < (b.v or 0)
  end)
  return all[1]
end

local function Money(c) return BF.Money(c) end
local function Destroy(byClick, wantId)
  if InCombatLockdown() or (CursorHasItem and CursorHasItem()) or CityBlocks() then return false end
  local e = Victim()
  if wantId and e and e.id ~= wantId then          -- bags changed since you confirmed: ask again
    P(L["your bags changed, nothing destroyed. Try again."])
    return false
  end
  if not e then
    if byClick then P(L["nothing to destroy: no junk in your bags."]) end
    return false
  end
  local link = select(2, GetItemInfo(e.id)) or BF.ItemName(e.id)
  -- The game does not let add-ons delete items (DeleteCursorItem is protected), so Junk puts the stack on your
  -- cursor and the game's own delete box does the rest: click the ground, then confirm. Right-click keeps it.
  ClearCursor()
  Pickup(e.bag, e.slot)
  local kind, id = GetCursorInfo()
  if kind ~= "item" or id ~= e.id then ClearCursor(); P(L["couldn't destroy %s."]:format(link)); return false end
  P(L["%s is on your cursor: click the ground to destroy it (the game asks once more), right-click to keep it."]:format(
    (e.count > 1 and (e.count .. "x ") or "") .. link .. (e.price > 0 and (" " .. L["(worth %s)"]:format(Money(e.price * e.count))) or "")))
  return true
end
J.Destroy = Destroy
-- Destroying by hand (button, /np junk free, its key binding) asks first with Blizzard's confirm box. With a limit
-- set (e.g. 1 silver), cheaper stacks go at once; the default 0 always asks.
local function AskDestroy(forceBox)
  if InCombatLockdown() then P(L["not in combat."]); return end
  if CityBlocks() then return end
  local e = Victim()
  if not e then P(L["nothing to destroy: no junk in your bags."]); return end
  local link = select(2, GetItemInfo(e.id)) or BF.ItemName(e.id)
  if not StaticPopupDialogs then if not forceBox then Destroy(true, e.id) end; return end
  if (not forceBox and DB().askOver > 0 and e.price * e.count <= DB().askOver) then Destroy(true, e.id); return end
  StaticPopupDialogs.NEUTZEJUNK_DESTROY = StaticPopupDialogs.NEUTZEJUNK_DESTROY or {
    button1 = YES or "Yes", button2 = NO or "No", timeout = 0, whileDead = true, hideOnEscape = true, showAlert = true,
    preferredIndex = 3,
    OnAccept = function(_, data) Destroy(true, data) end,
  }
  StaticPopupDialogs.NEUTZEJUNK_DESTROY.text = "Neutze's Junk: " .. L["destroy %s?"]
  local count = (e.count or 1) > 1 and (e.count .. "x ") or ""
  StaticPopup_Show("NEUTZEJUNK_DESTROY", count .. link, nil, e.id)
end
J.AskDestroy = AskDestroy

-- Bags full: suggest the cheapest junk stack in the confirm box (a switch, off by default). Nothing goes without your
-- click on Yes. Not in combat, in a capital or a rest area, or while a vendor, bank, mail or trade window is open;
-- at most once every 30 seconds.
local lastAsk = 0
local function FreeSlots()
  local get = (C_Container and C_Container.GetContainerNumFreeSlots) or GetContainerNumFreeSlots
  local n = 0
  for bag = 0, 4 do
    local free, family = get(bag)
    if (family or 0) == 0 then n = n + (free or 0) end           -- only general bags, not quivers or soul bags
  end
  return n
end
local function FullCheck()
  local d = DB()
  if not d.fullAsk or InCombatLockdown() or UnitIsDeadOrGhost("player") then return end
  if FreeSlots() > 0 or GetTime() - lastAsk < 30 then return end
  if (MerchantFrame and MerchantFrame:IsShown()) or OtherWindow() then return end
  if (d.noCity and InCapital()) or (StaticPopup_Visible and StaticPopup_Visible("NEUTZEJUNK_DESTROY")) then return end
  if not Victim() then return end
  lastAsk = GetTime()
  AskDestroy(true)
end
local full = CreateFrame("Frame")
full:RegisterEvent("BAG_UPDATE_DELAYED"); full:RegisterEvent("PLAYER_REGEN_ENABLED")
full:SetScript("OnEvent", function() C_Timer.After(0.5, FullCheck) end)

function NeutzeJunk_Free() AskDestroy() end   -- key binding (Bindings.xml)
BINDING_HEADER_NEUTZEJUNK = "Neutze's Junk"
BINDING_NAME_NEUTZEJUNK_FREE = L["Destroy the cheapest junk"]
-- /np junk keep <item> and /np junk sell <item> add an item to that list or take it off again (a Shift-clicked link,
-- an item ID or the name of an item in your bags); /np junk lists shows both.
local function ListCommand(which, text)
  local keep, always = Lists()
  local list, other = which == "keep" and keep or always, which == "keep" and always or keep
  local what = which == "keep" and L["never sold or destroyed"] or L["always sold at a vendor"]
  if text == "" then P(what .. ": " .. BF.ItemListText(list) .. "."); return end
  if text == "clear" then wipe(list); P(what .. ": " .. L["list cleared."]); return end
  local id = BF.ItemFromText and BF.ItemFromText(text)
  if not id then P(L["no item \"%s\" found. Shift-click the item into the chat line after /np junk %s."]:format(text, which)); return end
  list[id] = (not list[id]) or nil
  if list[id] then other[id] = nil end           -- an item is on one list at most
  local link = select(2, GetItemInfo(id)) or BF.ItemName(id)
  P(list[id] and L["%s is %s now."]:format(link, what) or L["%s is off the list again."]:format(link))
end
BF.commands.junk = function(rest)
  rest = rest or ""
  local word, text = rest:match("^(%S*)%s*(.-)$")
  if word == "keep" or word == "sell" then ListCommand(word, text)
  elseif word == "debug" then
    DB().debug = not DB().debug or nil
    P(DB().debug and L["debug on: says at every vendor what it will sell."] or L["debug off."])
  elseif word == "lists" then ListCommand("keep", ""); ListCommand("sell", "")
  elseif rest:find("free") then AskDestroy()
  else BF.Open() end
end

local MODES = { { "none", L["None"] }, { "low", L["Low: keep the strongest food and drink"] }, { "all", L["All"] } }
-- ---------- setup window (asked once per account; Core's BF.RegisterSetup) ----------
if BF.RegisterSetup then
  BF.RegisterSetup({
    key = "junk", order = 20, title = L["Neutze's Junk"],
    intro = L["What should Junk do as your standard? It sells at every vendor you open; you can change it later on its options page."],
    build = function(ui)
      local d = DB()
      local grey = ui:Check(L["Sell grey items at every vendor"], d.grey)
      ui:Text(L["Plain food and drinks (never Well Fed food):"], "GameFontNormalSmall")
      local food = ui:Radio(MODES, d.foodMode)
      local ask = ui:Check(L["Always ask with a confirm box before destroying junk"], d.askOver == 0)
      local chat = ui:Check(L["Say in chat what it sold or destroyed"], d.chat)
      return function() return { grey = grey(), foodMode = food(), askOver = ask() and 0 or 100, chat = chat() } end
    end,
    apply = function(v)
      local d = DB()
      for _, k in ipairs({ "grey", "foodMode", "askOver", "chat" }) do if v[k] ~= nil then d[k] = v[k] end end
    end,
  })
end

-- ---------- options page ----------
local function Check(parent, rel, x, y, text, get, set)
  local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
  cb:SetSize(24, 24)
  cb:SetPoint("TOPLEFT", rel, "BOTTOMLEFT", x, y)
  if type(cb.text) == "table" and cb.text.SetText then cb.text:SetText("") end
  local fs = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  fs:SetPoint("LEFT", cb, "RIGHT", 2, 0); fs:SetText(text)
  cb:SetChecked(get())
  cb:SetScript("OnClick", function(self) set(self:GetChecked() and true or false) end)
  if BF.Native then BF.Native(cb, fs) end
  return cb
end

local SEC = { group = "qol", display = 93, order = 97, page = L["Junk"], title = L["Junk: sell at the vendor, destroy the cheapest"] }
SEC.custom = function(p, h)
  local d = DB()
  local intro = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  intro:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -6)
  intro:SetWidth(BF.CONTENT_W()); intro:SetJustifyH("LEFT")
  intro:SetText(L["What counts as junk (sold at a vendor, and destroyed first when your bags are full):"])
  if BF.SetupButton then BF.SetupButton(p, "junk", h) end
  local a = Check(p, intro, 0, -6, L["Grey items"], function() return d.grey end, function(v) d.grey = v end)
  local a2 = Check(p, a, 0, -2, L["On a character without mana, sell plain drinks too"],
    function() return d.sellNoMana end, function(v) d.sellNoMana = v end)
  local ft = p:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  ft:SetPoint("TOPLEFT", a2, "BOTTOMLEFT", 4, -6); ft:SetText(L["Plain food and drinks (never Well Fed food):"])
  local radios, prev = {}, ft
  for i, m in ipairs(MODES) do
    local r = CreateFrame("CheckButton", nil, p, "UIRadioButtonTemplate")
    r:SetSize(16, 16); r:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", i == 1 and 4 or 0, -6)
    local fs = r.text or r.Text or p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:ClearAllPoints(); fs:SetPoint("LEFT", r, "RIGHT", 4, 0); fs:SetFontObject("GameFontHighlightSmall"); fs:SetText(m[2])
    r:SetChecked(d.foodMode == m[1])
    r:SetScript("OnClick", function()
      d.foodMode = m[1]
      for j, x in ipairs(radios) do x:SetChecked(MODES[j][1] == d.foodMode) end
    end)
    if BF.Native then BF.Native(r, fs) end
    radios[i], prev = r, r
  end
  local t = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  t:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -12)
  t:SetText(L["Bags full? Destroy the junk stack worth the least (never raw fish or cooking ingredients):"])
  local btn = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
  btn:SetSize(150, 22); btn:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -4); btn:SetText(L["Destroy one now"])
  btn:SetScript("OnClick", function() AskDestroy() end)
  local hint = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  hint:SetPoint("LEFT", btn, "RIGHT", 8, 0); hint:SetText(L["or /np junk free, or a key (Key Bindings > AddOns)"])
  local al = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  al:SetPoint("TOPLEFT", btn, "BOTTOMLEFT", 0, -10); al:SetText(L["By hand, ask first only when the stack is worth more than"])
  local box = CreateFrame("EditBox", nil, p, "InputBoxTemplate")
  box:SetSize(40, 20); box:SetAutoFocus(false); box:SetNumeric(true); box:SetMaxLetters(4)
  box:SetPoint("LEFT", al, "RIGHT", 10, 0); box:SetText(tostring(math.floor(d.askOver / 100)))
  local function apply(b) local n = tonumber(b:GetText()); if n then d.askOver = n * 100 end; b:SetText(tostring(math.floor(d.askOver / 100))) end
  box:SetScript("OnEnterPressed", function(b) apply(b); b:ClearFocus() end)
  box:SetScript("OnEditFocusLost", apply)
  local sv = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  sv:SetPoint("LEFT", box, "RIGHT", 4, 0); sv:SetText(L["silver (0: always ask)"])
  local m1 = Check(p, al, 0, -10, L["Also herbs and trade goods a vendor sells (vials, thread, flux), when they are the cheapest stack"],
    function() return d.trashMore end, function(v) d.trashMore = v end)
  local m2 = Check(p, m1, 0, -2, L["On a character without mana, drinks are junk to destroy (whatever you chose for food)"],
    function() return d.drinkNoMana end, function(v) d.drinkNoMana = v end)
  local m3 = Check(p, m2, 0, -2, L["Mild Spices count as junk to destroy too (other cooking ingredients never)"],
    function() return d.trashSpices end, function(v) d.trashSpices = v end)
  local m4 = Check(p, m3, 0, -2, L["Never destroy in a capital city or a rest area like an inn (a bank character stays there)"],
    function() return d.noCity end, function(v) d.noCity = v end)
  local m5 = Check(p, m4, 0, -2, L["Bags full: suggest the cheapest junk stack in the confirm box"],
    function() return d.fullAsk end, function(v) d.fullAsk = v end)
  local m6 = Check(p, m5, 0, -2, L["Destroy what is worth the least of everything: greys, whites, spare food and drink (keeps your best food and drink; Auctionator price when known)"],
    function() return d.order == "value" end, function(v) d.order = v and "value" or "cheap" end)
  local m7 = Check(p, m6, 0, -2, L["With that: spare potions too (keeps your best healing potion, and your best mana potion with mana)"],
    function() return d.potions end, function(v) d.potions = v end)
  local e = Check(p, m7, -26, -8, L["Say in chat what it sold or destroyed"], function() return d.chat end, function(v) d.chat = v end)
  local s12 = Check(p, e, 0, -2, L["Sell at most 12 stacks per visit, the most valuable first (the vendor can buy back 12)"], function() return d.max12 end, function(v) d.max12 = v end)
  local lt = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  lt:SetPoint("TOPLEFT", s12, "BOTTOMLEFT", 4, -8)
  lt:SetWidth(BF.CONTENT_W()); lt:SetJustifyH("LEFT")
  local function lists()
    local keep, always = Lists()
    lt:SetText(L["Never sold or destroyed: %s."]:format(BF.ItemListText(keep)) .. "\n" .. L["Always sold at a vendor: %s."]:format(BF.ItemListText(always))
      .. "\n" .. L["Type %s or %s and Shift-click an item to add it (again to take it off)."]:format("|cffffd100/np junk keep|r", "|cffffd100/np junk sell|r"))
  end
  if BF.ItemListText then lists(); if p.HookScript then p:HookScript("OnShow", lists) end end
  SEC.height = 30 + 26 + 20 + #MODES * 22 + 26 + 28 + 30 + 8 * 26 + 30 + 26 + 50
  return lt
end
BF.RegisterSection(SEC)
