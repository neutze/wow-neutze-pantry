-- Neutze's Restock: at a vendor, buys what you keep in your bags, and keeps the shopping list.
--  * Drinks, plain food and ammunition: N stacks of the best one the vendor sells that you can use.
--  * Pet food (with Neutze's Pantry's Pet Food, hunters): N stacks for your pet's diet.
--  * Shopping list: every Pantry macro below its "keep at least" number (/np shop), and a chat line when the open
--    vendor sells one of them.
--  * Auctionator (if installed): the shopping list becomes Auctionator's "Neutze's Pantry" list (button, /np shop ah,
--    and by itself when the auction house opens; a setting).
--  * Optional: spend at most N gold per vendor visit (0 = no limit, the default).
-- Hold Shift when you open the vendor to skip. Every purchase is printed with the total spent.
-- Per character; settings live in NeutzePantryCharDB.alerts.restock (the name from when this was part of Alerts).
local BF = NeutzePantry
if not BF or not BF.Needs or not BF.Needs("Neutze's Restock", 2) or BF.Replaces("Neutze's Restock", "NeutzePantry_Alerts") then return end
local GetItemInfo = BF.API.GetItemInfo
local P, ItemName = BF.Printer("Neutze's Restock"), BF.ItemName
local _, ns = ...
local L = ns.L
-- Hunters: the ammo target is what your quiver or ammo pouch holds plus one stack, so you
-- always carry a bit more than fits. Typing a number in the Ammunition box sets a fixed count instead. Buying itself
-- stays off until you switch it on: no add-on spends gold unasked.
local function DB()
  local d = BF.StockDB()
  local a = d.restock and d.restock.ammo
  if a and not a._hunterV and select(2, UnitClass("player")) == "HUNTER" then
    a._hunterV, a.auto = 1, true
  end
  return d
end
local function NumSlots(bag)
  if C_Container and C_Container.GetContainerNumSlots then return C_Container.GetContainerNumSlots(bag) or 0 end
  return GetContainerNumSlots and GetContainerNumSlots(bag) or 0
end
local function BagType(bag)
  local _, t
  if C_Container and C_Container.GetContainerNumFreeSlots then _, t = C_Container.GetContainerNumFreeSlots(bag)
  else _, t = GetContainerNumFreeSlots(bag) end
  return t or 0
end
-- slots of your quivers and ammo pouches (bag family 1 = quiver, 2 = ammo pouch)
local function QuiverSlots()
  local n = 0
  for bag = 1, 4 do local t = BagType(bag); if t == 1 or t == 2 then n = n + NumSlots(bag) end end
  return n
end
BF.QuiverSlots = QuiverSlots
BF.restockPage = true

-- ---------- ammunition ----------
local AMMO_FOR = { [2] = 2, [18] = 2, [3] = 3 }   -- weapon subclass (bow, crossbow, gun) -> projectile subclass (arrow, bullet)
local function AmmoKind()
  local id = GetInventoryItemID("player", 18)
  if not id then return end
  local classID, sub = BF.ItemClass(id)
  return classID == 2 and AMMO_FOR[sub] or nil
end

-- ---------- what an item is ----------
local function ReqLevel(text) return tonumber(text:match("requires level (%d+)")) or 0 end
local function Value(use) local m = 0; for s in (use:gsub(",", "")):gmatch("(%d+)") do m = math.max(m, tonumber(s)) end; return m end

-- A vendor/bag item: "drink", "food", "ammo" (plus its strength) or nil.
local function Kind(name, text, id)
  local classID, sub = BF.ItemClass(id)
  if classID == 6 then
    local dps = tonumber(text:match("([%d%.]+) damage per second")) or 0
    return "ammo", dps, sub
  end
  local p = text:find("use:", 1, true)
  local use = p and text:sub(p) or ""
  if use ~= "" and text:find("remain seated", 1, true) and not text:find("well fed", 1, true) then
    if use:find("mana", 1, true) then return "drink", Value(use) end
    if use:find("health", 1, true) then return "food", Value(use) end
  end
end

-- How many of this kind you carry that are at least as good as `minValue`.
local function Carried(kind, minValue, ammoSub)
  local n = 0
  for bag = 0, 4 do
    for slot = 1, (BF.GetNumSlots(bag) or 0) do
      local id = BF.GetItemID(bag, slot)
      if id then
        local name, text = BF.BagText(bag, slot)
        local k, v, sub = Kind(name, text, id)
        if k == kind and v >= minValue and (kind ~= "ammo" or sub == ammoSub) then n = n + BF.SlotCount(bag, slot) end
      end
    end
  end
  return n
end

-- The built-in buyers; Pet Food adds its own to BF.restockProviders.
local LABEL = { drink = L["Drinks"], food = L["Food (plain)"], ammo = L["Ammunition"] }
local BUILTIN = {}
for _, kind in ipairs({ "drink", "food", "ammo" }) do
  BUILTIN[#BUILTIN + 1] = {
    key = kind, label = LABEL[kind], ammo = kind == "ammo",
    on = function() return DB().restock[kind].on end,
    stacks = function()
      local r = DB().restock[kind]
      if kind == "ammo" and r.auto then local q = QuiverSlots(); if q > 0 then return q + 1 end end
      return r.stacks or 0
    end,
    set = function(on, stacks)
      local r = DB().restock[kind]
      if on ~= nil then r.on = on end
      if stacks and stacks ~= (kind == "ammo" and r.auto and QuiverSlots() > 0 and QuiverSlots() + 1) then r.stacks, r.auto = stacks, nil end
    end,
    match = function(i, id, name, text)
      local k, v, sub = Kind(name, text, id)
      if k ~= kind or ReqLevel(text) > UnitLevel("player") then return end
      if kind == "ammo" and sub ~= AmmoKind() then return end
      return v, sub
    end,
    carried = function(pick) return Carried(kind, pick.value, pick.sub) end,
  }
end
local function Providers()
  local list = {}
  for _, r in ipairs(BUILTIN) do list[#list + 1] = r end
  for _, r in ipairs(BF.restockProviders) do list[#list + 1] = r end
  return list
end

local function FreeSlots(ammo)
  local free = 0
  for bag = 0, 4 do
    local n, t
    if C_Container and C_Container.GetContainerNumFreeSlots then n, t = C_Container.GetContainerNumFreeSlots(bag)
    else n, t = GetContainerNumFreeSlots(bag) end
    if (t or 0) == 0 or (ammo and t ~= 0) then free = free + (n or 0) end   -- quivers/ammo pouches only take ammo
  end
  return free
end

local function MerchantInfo(i)
  if GetMerchantItemInfo then local _, _, price, batch, avail = GetMerchantItemInfo(i); return price, batch, avail end
  local info = C_MerchantFrame and C_MerchantFrame.GetItemInfo and C_MerchantFrame.GetItemInfo(i) or {}
  return info.price, info.stackCount, info.numAvailable
end

-- ---------- buying ----------
local buying = false
local function Restock()
  if buying or IsShiftKeyDown() or InCombatLockdown() then return end
  local active = {}
  for _, r in ipairs(Providers()) do if r.on() and r.stacks() > 0 then active[#active + 1] = r end end
  if #active == 0 then return end                     -- nothing to restock: don't even look at the vendor
  local pick = {}                                    -- provider -> best vendor item
  for i = 1, (GetMerchantNumItems() or 0) do
    local link = GetMerchantItemLink(i)
    local id = link and tonumber(link:match("item:(%d+)"))
    if id then
      local price, batch, avail = MerchantInfo(i)
      if avail == nil or avail == -1 or avail > 0 then
        local name, text = BF.MerchantText(i)
        for _, r in ipairs(active) do
          local value, sub = r.match(i, id, name or "", text or "")
          if value then
            local cur = pick[r]
            if not cur or value > cur.value then pick[r] = { i=i, id=id, value=value, price=price or 0, batch=math.max(1, batch or 1), sub=sub } end
          end
        end
      end
    end
  end
  local queue, total = {}, 0
  -- Bag slots the purchases queued so far will fill. Quivers and ammo pouches only take ammunition, so they
  -- are counted apart: ammunition fills them first and only the rest lands in the normal bags.
  local usedNormal, usedAmmo = 0, 0
  local quiverFree = FreeSlots(true) - FreeSlots(false)
  local cap = (DB().restock.maxSpend or 0) * 10000
  local purse = cap > 0 and math.min(GetMoney(), cap) or GetMoney()
  for _, r in ipairs(active) do
    local p = pick[r]
    if p then
      local stack = select(8, GetItemInfo(p.id)) or (r.ammo and 200 or 20)
      local need = r.stacks() * stack - r.carried(p)
      if need > 0 then
        local slots = r.ammo and (FreeSlots(true) - usedNormal - usedAmmo) or (FreeSlots(false) - usedNormal)
        slots = math.max(0, slots)
        need = math.min(need, slots * stack)
        local buys = math.ceil(need / p.batch)                    -- purchases of `batch` items each
        local afford = p.price > 0 and math.floor((purse - total) / p.price) or buys
        buys = math.min(buys, afford)
        if buys > 0 then
          total = total + buys * p.price
          local fill = math.ceil(buys * p.batch / stack)
          if r.ammo then
            local inQuiver = math.min(fill, math.max(0, quiverFree - usedAmmo))
            usedAmmo, fill = usedAmmo + inQuiver, fill - inQuiver
          end
          usedNormal = usedNormal + fill
          queue[#queue + 1] = { p = p, buys = buys, count = buys * p.batch, stack = stack }
        elseif slots == 0 then P(L["bags full, no %s bought."]:format(r.label))
        elseif cap > 0 and GetMoney() - total >= p.price then P(L["spending limit reached, no %s bought."]:format(ItemName(p.id)))
        else P(L["not enough money for %s."]:format(ItemName(p.id))) end
      end
    end
  end
  if #queue == 0 then return end
  buying = true
  local steps = {}
  for _, q in ipairs(queue) do
    local left = q.count
    while left > 0 do
      local n
      if q.p.batch > 1 then n = 1; left = left - q.p.batch      -- batched items: one batch per click
      else n = math.min(left, q.stack); left = left - n end
      steps[#steps + 1] = { i = q.p.i, n = n }
    end
    P(string.format(L["buying %d x %s."], q.count, ItemName(q.p.id)))
  end
  local k = 0
  local before = GetMoney()
  local function step()
    k = k + 1
    local s = steps[k]
    if not s or not MerchantFrame or not MerchantFrame:IsShown() then
      buying = false
      -- what really left your purse, a moment later so the last purchase has arrived
      C_Timer.After(0.5, function()
        local spent = before - GetMoney()
        if spent > 0 then P(L["spent %s."]:format(BF.Money(spent))) end
      end)
      return
    end
    BuyMerchantItem(s.i, s.n)
    C_Timer.After(0.25, step)
  end
  step()
end

-- At a vendor: say which shopping-list items it sells.
BF.RestockNow = function() Restock() end

local function ShopHint()
  if DB().restock.hint == false then return end
  local ids = {}
  for _, s in ipairs(BF.shopping) do if s.id then ids[s.id] = s end end
  for i = 1, (GetMerchantNumItems() or 0) do
    local link = GetMerchantItemLink(i)
    local id = link and tonumber(link:match("item:(%d+)"))
    local s = id and ids[id]
    if s then P(string.format(L["this vendor sells %s (you have %d of %d)."], ItemName(id), s.have, s.want)) end
  end
end

-- ---------- low ammo warning ----------
local ammoWarnAt = 0
local function CheckAmmo()
  local d = DB()
  if not (d.restock.ammo and d.restock.ammo.on) or d.restock.ammoWarn == false or not AmmoKind() or InCombatLockdown() then return end
  local n = GetInventoryItemCount("player", 0) or 0
  if n > 0 and n < 200 and GetTime() - ammoWarnAt > 600 then
    ammoWarnAt = GetTime()
    P(L["%s (%d left)."]:format("|cffffd100" .. L["ammunition low"] .. "|r", n))
  end
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "MERCHANT_SHOW", "MERCHANT_CLOSED", "UNIT_INVENTORY_CHANGED" }) do ev:RegisterEvent(e) end
ev:SetScript("OnEvent", function(_, e, unit)
  if e == "MERCHANT_SHOW" then
    C_Timer.After(0.3, ShopHint)
    if not BF.Junk then C_Timer.After(0.3, Restock) end    -- with Neutze's Junk: it sells first, then calls BF.RestockNow
  elseif e == "MERCHANT_CLOSED" then buying = false
  elseif unit == "player" then CheckAmmo() end
end)

-- ---------- Auctionator ----------
-- The shopping list as Auctionator's shopping list "Neutze's Pantry": exact names, with how many you still need.
-- Only that one list is replaced; your own Auctionator lists are never touched.
local AH_LIST = "Neutze's Pantry"
local function AuctionatorAPI()
  local A = Auctionator and Auctionator.API and Auctionator.API.v1
  return A and A.CreateShoppingList and A or nil
end
BF.HasAuctionator = function() return AuctionatorAPI() ~= nil end
local function ToAuctionator(quiet)
  local A = AuctionatorAPI()
  if not A then if not quiet then P(L["Auctionator is not installed."]) end; return end
  BF.Update()
  local terms = {}
  for _, s in ipairs(BF.shopping) do
    local name = s.id and GetItemInfo(s.id)
    if name then
      local term
      if A.ConvertToSearchString then
        local ok, t = pcall(A.ConvertToSearchString, AH_LIST, { searchString = name, isExact = true, quantity = math.max(1, s.want - s.have) })
        if ok then term = t end
      end
      terms[#terms + 1] = term or ('"' .. name .. '"')
    end
  end
  if #terms == 0 then if not quiet then P(L["nothing to buy, so no Auctionator list."]) end; return end
  local ok, err = pcall(A.CreateShoppingList, AH_LIST, AH_LIST, terms)
  if not quiet or not ok then
    P(ok and string.format(L["Auctionator list \"%s\" updated (%d items)."], AH_LIST, #terms) or L["Auctionator said: %s"]:format(tostring(err)))
  end
end
BF.ShoppingToAuctionator = ToAuctionator
local ahev = CreateFrame("Frame")
pcall(ahev.RegisterEvent, ahev, "AUCTION_HOUSE_SHOW")
ahev:SetScript("OnEvent", function()
  if DB().restock.ahAuto ~= false and AuctionatorAPI() then C_Timer.After(0.5, function() ToAuctionator(true) end) end
end)

-- ---------- /np shop ----------
BF.commands.shop = function(arg)
  if arg and tostring(arg):lower():find("^%s*ah") then ToAuctionator(false); return end
  BF.Update()
  local lines = BF.ShoppingLines()
  if not BF.HasPantry() then P(L["install Neutze's Pantry for a shopping list."]); return end
  if #lines == 0 then P(L["nothing to buy, everything is above its target."]); return end
  P(L["shopping list:"])
  for _, l in ipairs(lines) do print("  " .. l) end
end

-- ---------- setup window (asked once per account; Core's BF.RegisterSetup) ----------
if BF.RegisterSetup then
  BF.RegisterSetup({
    key = "restock", order = 22, title = L["Neutze's Restock"],
    intro = L["Should Restock buy anything at vendors as your standard? Tick what to buy and how many stacks to keep; nothing ticked: it never buys. You can change it later on its options page."],
    build = function(ui)
      local get = {}
      for _, r in ipairs(Providers()) do
        get[r.key] = ui:Number(r.label .. " (" .. L["stacks"] .. ")", r.on() and r.stacks() or 0, r.ammo and 30 or 10)
      end
      return function()
        local v = {}
        for k, g in pairs(get) do local n = g(); v[k] = { on = n > 0, stacks = n > 0 and n or nil } end
        return v
      end
    end,
    apply = function(v)
      for _, r in ipairs(Providers()) do
        local x = v[r.key]
        if type(x) == "table" then r.set(x.on, x.stacks) end
      end
    end,
  })
end

-- ---------- options page ----------
local function Check(parent, anchor, x, y, text, get, set)
  local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
  cb:SetSize(24, 24)
  cb:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", x, y)
  if type(cb.text) == "table" and cb.text.SetText then cb.text:SetText("") end
  local fs = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  fs:SetPoint("LEFT", cb, "RIGHT", 2, 0); fs:SetText(text)
  cb:SetChecked(get())
  cb:SetScript("OnClick", function(self) set(self:GetChecked() and true or false) end)
  if BF.Native then BF.Native(cb, fs) end
  return cb
end
local function NumBox(parent, point, rel, x, y, get, set)
  local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
  box:SetSize(32, 20); box:SetAutoFocus(false); box:SetNumeric(true); box:SetMaxLetters(2)
  box:SetPoint(point, rel, x, y)
  box:SetText(tostring(get()))
  local function apply(b) local n = tonumber(b:GetText()); if n then set(n) end; b:SetText(tostring(get())) end
  box:SetScript("OnEnterPressed", function(b) apply(b); b:ClearFocus() end)
  box:SetScript("OnEditFocusLost", apply)
  return box
end
local function Note(parent, anchor, y, text, font)
  local fs = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
  fs:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, y)
  fs:SetWidth(BF.CONTENT_W()); fs:SetJustifyH("LEFT"); fs:SetText(text)
  return fs
end

local SEC = { display = 92, order = 96, page = L["Restock"], title = L["Restock: vendor buying and shopping list"] }
SEC.custom = function(p, h)
  local height = 0
  if BF.SetupButton then BF.SetupButton(p, "restock", h) end
  local v = Note(p, h, -6, L["At a vendor, keep this many stacks of the best one you can use (hold Shift when you open the vendor to skip):"], "GameFontNormalSmall")
  local list, prev = Providers(), v
  for i, r in ipairs(list) do
    local cb = Check(p, prev, ((i - 1) % 3) * 180, (i % 3 == 1) and -4 or 24, r.label, r.on, function(x) r.set(x, nil) end)
    NumBox(p, "LEFT", cb, 120, 0, r.stacks, function(n) r.set(nil, math.min(n, r.ammo and 30 or 10)) end)
    if i % 3 == 1 then prev = cb end
  end
  height = height + 24 + math.ceil(#list / 3) * 26
  local s = Note(p, prev, -10, L["Shopping list: keep at least this many of each Pantry macro (0 = not on the list):"], "GameFontNormalSmall")
  local g, gh = BF.TargetGrid(p, s)
  height = height + 24 + gh
  local R = DB().restock
  local o1 = Check(p, g, 0, -10, L["Say in chat when a vendor sells something on the list"], function() return R.hint ~= false end, function(x) R.hint = x end)
  local o2 = Check(p, o1, 0, 0, L["Warn when ammunition is low (hunters)"], function() return R.ammoWarn ~= false end, function(x) R.ammoWarn = x end)
  local o3 = Check(p, o2, 0, 0, L["Update Auctionator's \"Neutze's Pantry\" list when the auction house opens"], function() return R.ahAuto ~= false end, function(x) R.ahAuto = x end)
  local ahb = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
  ahb:SetSize(150, 22); ahb:SetPoint("LEFT", o3, "RIGHT", 420, 0); ahb:SetText(L["Send to Auctionator"])
  ahb:SetScript("OnClick", function() ToAuctionator(false) end)
  if not AuctionatorAPI() then ahb:Disable() end
  local capTxt = Note(p, o3, -8, L["Spend at most this much gold per vendor visit (0 = no limit):"])
  capTxt:SetWidth(360)
  local capBox = NumBox(p, "LEFT", capTxt, 370, 0, function() return R.maxSpend or 0 end, function(n) R.maxSpend = n end)
  capBox:SetMaxLetters(4); capBox:SetWidth(44)
  height = height + 4 * 26 + 10
  local sh = Note(p, capTxt, -14, L["Shopping list now (also /np shop; /np shop ah sends it to Auctionator):"], "GameFontNormalSmall")
  local lines = BF.ShoppingLines()
  local body = Note(p, sh, -4, #lines > 0 and table.concat(lines, "\n") or (BF.HasPantry() and L["Nothing to buy."] or L["Install Neutze's Pantry for a shopping list."]))
  local th = body.GetStringHeight and body:GetStringHeight()
  height = height + 30 + ((type(th) == "number" and th > 0) and th or math.max(1, #lines) * 13)
  SEC.height = height
  return body
end
BF.RegisterSection(SEC)
