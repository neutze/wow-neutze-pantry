-- Neutze's Best Buys: for every Pantry category (Well Fed Agility, Health potion, Sharpening stone, ...) the best item
-- you can use at your level and the cheapest one, with prices.
-- Where items come from: every item Auctionator has a price for (auction house scans), every item a vendor showed
-- you (remembered account-wide with its price), and your bags. Prices: Auctionator's auction price, or the vendor
-- price when a vendor sells it (the lower one wins). Without Auctionator only vendor items and your bags count.
-- /np best prints the list; the Best Buys page in /np shows it with a Rescan button.
local BF = NeutzePantry
if not BF or not BF.Needs or not BF.Needs("Neutze's Best Buys", 2) or BF.Replaces("Neutze's Best Buys", "NeutzePantry_BestBuys") then return end
local GetItemInfo = BF.API.GetItemInfo
local P = BF.Printer("Neutze's Best Buys")
local _, ns = ...
local L = ns.L
local B = {}
BF.BestBuys = B

local function Vendors()
  NeutzePantryDB = NeutzePantryDB or {}
  NeutzePantryDB.vendorPrices = NeutzePantryDB.vendorPrices or {}     -- itemID -> copper per item
  return NeutzePantryDB.vendorPrices
end

-- Remember what vendors sell (consumables only) and for how much.
local function RememberVendor()
  local v = Vendors()
  for i = 1, (GetMerchantNumItems() or 0) do
    local link = GetMerchantItemLink(i)
    local id = link and tonumber(link:match("item:(%d+)"))
    local class = id and BF.ItemClass(id)
    if class == 0 or class == 6 then
      local price, batch
      if GetMerchantItemInfo then local _; _, _, price, batch = GetMerchantItemInfo(i)
      elseif C_MerchantFrame and C_MerchantFrame.GetItemInfo then
        local info = C_MerchantFrame.GetItemInfo(i) or {}; price, batch = info.price, info.stackCount
      end
      if price and price > 0 then v[id] = math.floor(price / math.max(1, batch or 1) + 0.5) end
    end
  end
end

local function AHPrice(id)
  local api = Auctionator and Auctionator.API and Auctionator.API.v1
  if not (api and api.GetAuctionPriceByItemID) then return end
  local ok, p = pcall(api.GetAuctionPriceByItemID, "Neutze's Pantry", id)
  return ok and p or nil
end

local function Price(id)
  local ah, vendor = AHPrice(id), Vendors()[id]
  if ah and vendor then if vendor <= ah then return vendor, "vendor" else return ah, "AH" end end
  if vendor then return vendor, "vendor" end
  if ah then return ah, "AH" end
end

-- Candidate item IDs: Auctionator's database keys that are plain item IDs, remembered vendor items, bags.
local function Candidates()
  local ids, seen = {}, {}
  local function add(id) if id and not seen[id] then seen[id] = true; ids[#ids + 1] = id end end
  local db = Auctionator and Auctionator.Database and Auctionator.Database.db
  if type(db) == "table" then
    for k in pairs(db) do if type(k) == "string" and k:match("^%d+$") then add(tonumber(k)) end end
  end
  for id in pairs(Vendors()) do add(id) end
  for bag = 0, 4 do
    for slot = 1, (BF.GetNumSlots(bag) or 0) do add(BF.GetItemID(bag, slot)) end
  end
  return ids
end

-- The level counts for the character you shop for (B.level, set by the window), else yours. An item that names no
-- required level is judged by its item level: a consumable's item level sits about 10 above the level it is meant
-- for, so an item more than 10 levels above you is not for you yet (otherwise most items
-- showed as "max level only" on low-level characters).
local function LevelOK(id, text)
  local level = B.level or UnitLevel("player")
  local _, _, _, ilvl, min = GetItemInfo(id)
  if min and min > 1 then return min <= level end
  local req = tonumber((text or ""):match(L["requires level (%d+)"])) or tonumber((text or ""):match("requires level (%d+)"))
  if req then return req <= level end
  if min == 1 then return true end
  return not (ilvl and ilvl > level + 10)
end

-- results[sec][cat.key] = { best = {id, v, price, src}, cheap = {id, v, price, src} }
local results, scanning, lastScan = {}, false, nil
B.results = results

local function Consider(sec, key, id, v)
  results[sec] = results[sec] or {}
  local r = results[sec][key] or {}
  results[sec][key] = r
  local price, src = Price(id)
  local e = { id = id, v = v, price = price, src = src }
  if not r.best or v > r.best.v or (v == r.best.v and (price or math.huge) < (r.best.price or math.huge)) then r.best = e end
  if price and (not r.cheap or price < r.cheap.price) then r.cheap = e end
end

local onDone = {}
function B.Scan(done, level)
  if done then onDone[#onDone + 1] = done end
  if scanning then return end
  scanning = true
  B.level = level
  B.scanLevel = level or UnitLevel("player")
  wipe(results)
  local ids, i, retry = Candidates(), 0, {}
  local tries = 0
  local function step()
    local n, looked = 0, 0
    while n < 40 and looked < 300 do          -- per frame: 40 consumables, 300 items at most (no stutter)
      i = i + 1
      looked = looked + 1
      local id = ids[i]
      if not id then break end
      local class = BF.ItemClass(id)
      if class == 0 or class == 6 then                               -- consumables and ammunition only
        n = n + 1
        if not GetItemInfo(id) then
          retry[#retry + 1] = id
          if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
        else
          local sec, cats, text = BF.Classify(id)
          if sec and LevelOK(id, text) then
            for key, e in pairs(cats) do Consider(sec, key, id, e.v) end
          end
        end
      end
    end
    if ids[i] then C_Timer.After(0, step); return end
    if #retry > 0 and tries < 2 then                                  -- items the game had to load first
      tries = tries + 1
      ids, i, retry = retry, 0, {}
      C_Timer.After(1, step); return
    end
    scanning, lastScan = false, GetTime()
    local cbs = onDone; onDone = {}
    for _, f in ipairs(cbs) do f() end
  end
  step()
end

local function Money(c)
  if not c then return L["no price"] end
  return BF.Money(c)
end
local function Name(id) return (GetItemInfo(id)) or L["item %d"]:format(id) end
B.Money, B.Name, B.Price = Money, Name, Price
function B.LastScan() return lastScan end
function B.Scanning() return scanning end

function B.Lines()
  local lines = {}
  for _, sec in ipairs(BF.sections) do
    local r = results[sec]
    if r then
      local any = false
      for _, c in ipairs(sec.cats or {}) do
        local e = r[c.key]
        if e and e.best then
          if not any then lines[#lines + 1] = "|cffffd100" .. (sec.page or sec.title) .. "|r"; any = true end
          local s = L["  %s: best %s (%s, %s)"]:format(c.label, Name(e.best.id), Money(e.best.price), e.best.src and L[e.best.src] or "-")
          if e.cheap and e.cheap.id ~= e.best.id then
            s = s .. L[", cheapest %s (%s, %s)"]:format(Name(e.cheap.id), Money(e.cheap.price), L[e.cheap.src])
          end
          lines[#lines + 1] = s
        end
      end
    end
  end
  return lines
end

local function PrintAll()
  local lines = B.Lines()
  if #lines == 0 then
    P(L["no consumables found yet. Open the auction house with Auctionator (it scans prices), or visit a vendor."])
    return
  end
  P((Auctionator and L["best buys for level %d:"] or L["best buys for level %d (no Auctionator: vendor items and bags only):"]):format(UnitLevel("player")))
  for _, l in ipairs(lines) do print(l) end
end

-- /np best opens the window (NeutzeBestBuys_Window.lua); /np best print writes the list to chat.
BF.commands.best = function(rest)
  if (rest or ""):find("^%s*ah") then if B.ToAuctionator then B.Scan(B.ToAuctionator) end; return end
  if B.Toggle and not (rest or ""):find("print") then B.Toggle(); return end
  P(L["looking at prices..."]); B.Scan(PrintAll)
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("MERCHANT_SHOW")
ev:SetScript("OnEvent", function() C_Timer.After(0.2, RememberVendor) end)

-- ---------- options page ----------
local SEC = { display = 91, order = 97, page = L["Best Buys"], title = L["Best Buys: what to buy at your level"] }
SEC.custom = function(p, h)
  if not BF.HasPantry() then
    local n = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    n:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -6)
    n:SetText(L["Install Neutze's Pantry: Best Buys lists the best items for its macros."])
    SEC.height = 30
    return n
  end
  local intro = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  intro:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -6)
  intro:SetWidth(BF.CONTENT_W()); intro:SetJustifyH("LEFT")
  intro:SetText(L["The best item you can use at your level for each Pantry macro, and the cheapest one. Prices come from %s and from the vendors you've visited. /np best opens the shopping window, /np best print writes the list to chat, /np best ah makes Auctionator's shopping list of what you're short of."]:format(
    Auctionator and L["Auctionator (scan the auction house to refresh them)"] or ("|cffff8040" .. L["vendors only (install Auctionator for auction house prices)"] .. "|r")))
  local btn = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
  btn:SetSize(120, 22); btn:SetPoint("TOPLEFT", intro, "BOTTOMLEFT", 0, -8); btn:SetText(L["Rescan"])
  local open = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
  open:SetSize(140, 22); open:SetPoint("LEFT", btn, "RIGHT", 8, 0); open:SetText(L["Open the window"])
  open:SetScript("OnClick", function() if B.Show then B.Show() end end)
  local below = B.OptionBoxes and B.OptionBoxes(p, open)
  local body = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  body:SetPoint("TOPLEFT", below or btn, "BOTTOMLEFT", 0, -10)
  body:SetWidth(BF.CONTENT_W()); body:SetJustifyH("LEFT")
  local shownLines = 0
  local function show()                       -- fills the text in place and grows the page; no rebuild
    local lines = B.Lines()
    body:SetText(#lines > 0 and table.concat(lines, "\n") or L["Nothing found yet: open the auction house with Auctionator, or visit a vendor."])
    local extra = (math.max(1, #lines) - math.max(1, shownLines)) * 13
    shownLines = #lines
    if extra ~= 0 and p.GetHeight and p.SetHeight then p:SetHeight(p:GetHeight() + extra) end
  end
  btn:SetScript("OnClick", function() body:SetText(L["Looking at prices..."]); B.Scan(show) end)
  -- Pages are built at login: the price scan waits until this page is first shown.
  if lastScan then show()
  else
    body:SetText(L["Click Rescan to look at prices."])
    local scanned = false
    if p.HookScript then p:HookScript("OnShow", function()
      if not scanned and not lastScan then scanned = true; body:SetText(L["Looking at prices..."]); B.Scan(show) end
    end) end
  end
  local lines = #B.Lines()
  SEC.height = 60 + 30 + 26 + math.max(1, lines) * 13
  return body
end
BF.RegisterSection(SEC)
