-- Neutze's Glow: lights up your action buttons.
--  * Golden, moving (the game's own "ready" glow): Well Fed, an elixir, a flask or a weapon buff (stone, oil,
--    poison) is missing or about to run out, a Self Buff is missing (Neutze's Self Buffs), or a spell like Victory
--    Rush can be used.
--  * Steady border and a count: a Neutze's Pantry macro is below its "keep at least" number (orange low, red empty
--    or its main item gone).
-- It lights Neutze macros, and also the spells, items and your own macros you put on the bar yourself: Battle Shout
-- as a spell, a whetstone as an item, a macro of yours that shows a whetstone. Items are recognised by the
-- installed Pantry modules (BF.Classify). Per character; settings live in NeutzePantryCharDB.alerts.
local BF = NeutzePantry
if not BF or not BF.Needs or not BF.Needs("Neutze's Glow", 2) or BF.Replaces("Neutze's Glow", "NeutzePantry_Alerts") then return end
local API = BF.API
local GetItemInfo, GetItemCount, GetSpellInfo = API.GetItemInfo, API.GetItemCount, API.GetSpellInfo
local A = {}
BF.Glow, BF.Alerts = A, A          -- BF.Alerts: the old name, still read by add-ons built for it
local P = BF.Printer("Neutze's Glow")
local _, ns = ...
local L = ns.L
local HasMacro = BF.HasMacro

-- When a buff starts to glow: with minutes set (> 0) at that many minutes left; with 0 (the default) at 1:30 left
-- or 5% of the buff's full time, whichever is longer.
function A.Threshold(minutes, duration)
  if (minutes or 0) > 0 then return minutes * 60 end
  return math.max(90, 0.05 * (duration or 0))
end

-- One place for how reminders reach you: chat, on screen, sound, for Glow's consumables and
-- Self Buffs alike. On screen: the line in the middle of the screen, like a raid warning (off by default).
function A.Screen(msg)
  if RaidNotice_AddMessage and RaidWarningFrame then
    pcall(RaidNotice_AddMessage, RaidWarningFrame, msg, ChatTypeInfo and ChatTypeInfo.RAID_WARNING or { r = 1, g = .82, b = 0 })
  end
end
local function DB()
  local d = BF.StockDB()
  d.buff = d.buff or {}
  if not d.glowV then d.glowV = 3; if d.minutes == 2 then d.minutes = 0 end end   -- old default 2 minutes -> the 1:30 / 5% rule
  if d.buff.weapon == nil then d.buff.weapon = true end
  return d
end
A.DB = DB

-- ---------- what is on the bars ----------
local BARS = { "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton", "MultiBarRightButton",
               "MultiBarLeftButton", "BT4Button", "DominosActionButton" }

-- Every action button to look at: the named bars above, plus every button made with LibActionButton-1.0 (ElvUI,
-- Bartender4 and other bar add-ons build their buttons with it). Setting: d.lab (default on).
local function Buttons()
  local list, seen = {}, {}
  local function put(b) if b and not seen[b] then seen[b] = true; list[#list + 1] = b end end
  for _, prefix in ipairs(BARS) do
    for i = 1, (prefix == "BT4Button" and 120 or prefix == "DominosActionButton" and 60 or 12) do put(_G[prefix .. i]) end
  end
  if A.DB().lab ~= false and LibStub then
    local ok, lab = pcall(LibStub, "LibActionButton-1.0", true)
    if ok and lab and type(lab.buttonRegistry) == "table" then
      for b in pairs(lab.buttonRegistry) do put(b) end
    end
  end
  return list
end
-- The action slot of a button: Blizzard buttons keep it in .action or the "action" attribute, LibActionButton
-- buttons in their state (only buttons of type "action" have a slot).
local function SlotOf(b)
  local slot = b.action or (b.GetAttribute and b:GetAttribute("action"))
  if type(slot) ~= "number" and b._state_type == "action" then slot = b._state_action end
  return slot
end

-- Every visible button by key: the macro name, "spell:<name>" and "item:<id>" / "item:<name>" (lower case) for
-- what the button casts or uses, including what one of your own macros shows. items = { [button] = itemID }.
local function Scan()
  local map, items = {}, {}
  local function add(k, b) if k then map[k] = map[k] or {}; table.insert(map[k], b) end end
  local function addItem(id, b)
    if not id then return end
    items[b] = id
    add("item:" .. id, b)
    local n = GetItemInfo(id)
    if n then add("item:" .. n:lower(), b) end
  end
  local function addSpell(id, b)
    local n = id and GetSpellInfo(id)
    if n then add("spell:" .. n:lower(), b) end
  end
  for _, b in ipairs(Buttons()) do
    do
      local slot = b.IsVisible and SlotOf(b)
      if b:IsVisible() and type(slot) == "number" and HasAction(slot) then
        local kind, id, sub = GetActionInfo(slot)
        if kind == "macro" then
          -- Newer clients return the spell or item the macro shows as `id` (sub "spell"/"item"), not the macro
          -- index, so the macro is found by the name on the button first.
          local name = GetActionText and GetActionText(slot)
          if not (name and HasMacro(name)) then name = (id and (sub == nil or sub == "")) and GetMacroInfo(id) or nil end
          add(name, b)
          -- Every spell the macro names, not only the one it shows now: a /castsequence (Thunder Clap, then
          -- Demoralizing Shout) shows one step at a time, and the glow must find the others too.
          local mi = name and GetMacroIndexByName(name)
          local body = mi and mi > 0 and select(3, GetMacroInfo(mi))
          if body then
            for line in body:gmatch("[^\n]+") do
              local rest = line:match("^#showtooltip%s+(.+)") or line:match("^/cast%s+(.+)") or line:match("^/castsequence%s+(.+)")
              if rest then
                rest = rest:gsub("%b[]", ""):gsub("reset=%S+", "")
                for part in rest:gmatch("[^,;]+") do
                  local sp = part:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%(.-%)", ""):gsub("%s+$", "")
                  if sp ~= "" and not sp:match("^%d+$") then add("spell:" .. sp:lower(), b) end
                end
              end
            end
          end
          if sub == "item" then addItem(id, b) elseif sub == "spell" then addSpell(id, b)
          elseif name then
            local mi = GetMacroIndexByName(name)
            if mi and mi > 0 then
              local link
              if GetMacroItem then local _, l = GetMacroItem(mi); link = l end   -- "a and f()" kept only the first value
              local iid = link and tonumber(tostring(link):match("item:(%d+)"))
              if iid then addItem(iid, b)
              else local sid = GetMacroSpell and GetMacroSpell(mi); if sid then addSpell(sid, b) end end
            end
          end
        elseif kind == "item" then addItem(id, b)
        elseif kind == "spell" then addSpell(id, b)
        end
      end
    end
  end
  return map, items
end

-- Which Pantry section an item belongs to (cached: the answer needs a tooltip read).
local kindOf = {}
local function KindOf(id)
  local k = kindOf[id]
  if k == nil then
    local sec = BF.Classify(id)
    if sec then k = sec.kind
    else
      local name = BF.ItemText(id)
      if not name or name == "" then   -- not loaded yet (an item on the bar with none in the bags): ask again later
        if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
        return nil
      end
      k = false
    end
    kindOf[id] = k
  end
  return k or nil
end

-- ---------- painting ----------
-- The game's own "spell is ready" glow (golden, moving), on our overlay frame so the bar's updates leave it alone.
local function Glow(f, on)
  if (f.glowing or false) == on then return end
  f.glowing = on
  local ok = false
  if ActionButton_ShowOverlayGlow then
    ok = pcall(on and ActionButton_ShowOverlayGlow or ActionButton_HideOverlayGlow, f)
  elseif ActionButtonSpellAlertManager then
    ok = pcall(ActionButtonSpellAlertManager[on and "ShowAlert" or "HideAlert"], ActionButtonSpellAlertManager, f)
  end
  f.glowFallback = on and not ok          -- no glow API: pulse the border instead
end

local deco = {}                  -- button -> our overlay frame
local function Deco(b)
  local f = deco[b]
  if f then return f end          -- a plain child frame (no secure template) may be created in combat too
  f = CreateFrame("Frame", nil, b)
  f:SetAllPoints(b); f:SetFrameLevel(b:GetFrameLevel() + 3)
  f.border = f:CreateTexture(nil, "OVERLAY")
  f.border:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
  f.border:SetBlendMode("ADD")
  f.border:SetPoint("CENTER"); f.border:SetSize(b:GetWidth() * 1.9, b:GetHeight() * 1.9)
  f.count = f:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
  f.count:SetPoint("TOPLEFT", 2, -2)
  f.pulse = f.border:CreateAnimationGroup()
  local a = f.pulse:CreateAnimation("Alpha")
  a:SetFromAlpha(1); a:SetToAlpha(0.25); a:SetDuration(0.6); a:SetSmoothing("IN_OUT")
  f.pulse:SetLooping("BOUNCE")
  deco[b] = f
  return f
end

local COLORS = { low = {1, .55, 0}, empty = {1, .15, .15} }
-- state per key (macro name, "spell:..", "item:.."): { stock = "low"|"empty"|nil, n = count, buff = true|nil }
local state = {}
A.state = state
local function Lit(key) state[key] = state[key] or {}; state[key].buff = true end
A.Lit = Lit

local function Paint(map)
  local want = {}
  for key, s in pairs(state) do
    if s.buff or s.stock then
      for _, b in ipairs(map[key] or {}) do
        local w = want[b]
        if not w then want[b] = { buff = s.buff, stock = s.stock, n = s.n }
        else w.buff = w.buff or s.buff; if s.stock and not w.stock then w.stock, w.n = s.stock, s.n end end
      end
    end
  end
  for b in pairs(want) do Deco(b) end
  for b, f in pairs(deco) do
    local s = want[b]
    if not s then f:Hide(); f.pulse:Stop(); Glow(f, false)
    else
      f:Show()
      -- Empty wins: with none left, the button is red, not golden, even when the buff is missing
      if s.stock == "empty" then s.buff = nil end
      Glow(f, s.buff and true or false)
      local c = s.stock and COLORS[s.stock] or {1, .85, .2}
      f.border:SetVertexColor(c[1], c[2], c[3])
      f.border:SetShown(s.stock ~= nil or f.glowFallback)
      if s.buff and f.glowFallback then if not f.pulse:IsPlaying() then f.pulse:Play() end
      else f.pulse:Stop(); f.border:SetAlpha(1) end
      -- The count can be switched off (Glow page).
      -- Or only a "0" when none is left (countOnlyEmpty).
      local d = DB()
      if s.stock and s.n and d.count ~= false and (not d.countOnlyEmpty or (s.stock == "empty" and s.n == 0)) then
        local k = COLORS[s.stock]
        f.count:SetText(tostring(s.n)); f.count:SetTextColor(k[1], k[2], k[3]); f.count:Show()
      else f.count:Hide() end
    end
  end
end

-- ---------- stock (from Core) ----------
local function Stock(items)
  local d = DB()
  for macro, s in pairs(BF.stock) do
    if not (s.sec and d.off[s.sec.kind]) then
      -- "low" (orange) can be switched off on this page; red (none left) stays (an orange
      -- frame on a macro can look like a pressed button).
      if s.stock ~= "low" or d.lowBorder ~= false then
        state[macro] = state[macro] or {}
        state[macro].stock, state[macro].n = s.stock, s.n
      end
    end
  end
  -- A Pantry macro whose body says "nothing left" is empty, whatever the stock table holds. This does not wait for
  -- Core's first bag scan after a /reload, which is what let the golden buff glow win there.
  for _, sec in ipairs(BF.sections) do
    if not (sec.kind and d.off[sec.kind]) then
      for _, c in ipairs(sec.cats or {}) do
        local i = GetMacroIndexByName(c.macro)
        if i and i > 0 then
          local _, _, body = GetMacroInfo(i)
          if BF.IsEmptyBody(body) then
            state[c.macro] = state[c.macro] or {}
            state[c.macro].stock, state[c.macro].n = "empty", 0
          end
        end
      end
    end
  end
  -- An item on the bar (or in a macro of yours) that a Pantry module knows: red when none is left.
  for _, id in pairs(items) do
    local kind = KindOf(id)
    if kind and not d.off[kind] and GetItemCount(id) == 0 then
      local key = "item:" .. id
      state[key] = state[key] or {}
      state[key].stock, state[key].n = "empty", 0
    end
  end
end

-- ---------- buffs ----------
-- BUFF_SECTIONS: the word an aura's name starts with when the buff isn't known from an item ("Elixir of ...",
-- "Flask of ..."), in the game's language. BUFF_LABEL: the name shown on the page and in reminders.
local BUFF_SECTIONS = { food = L["Well Fed"], elixir = L["Elixir"], flask = L["Flask"] }
local BUFF_LABEL = { food = L["Well Fed"], elixir = L["Elixir"], flask = L["Flask"], weapon = L["Weapon buff"] }
-- The Well Fed buff by its name in the game's language (spell 19705 is one of the Well Fed buffs), and the English one.
local WELL_FED = { ["Well Fed"] = true }
do
  local ok, n = pcall(GetSpellInfo, 19705)
  if ok and type(n) == "string" and n ~= "" then WELL_FED[n] = true end
end
-- In combat the client hides aura data from add-ons ("secret" values, an error when touched), so auras are read
-- out of combat only; ReadAuras returns nil when they can't be read and the glows keep their last state.
local function Auras()
  local list = {}
  for i = 1, 40 do
    local name, _, _, _, duration, expires, _, _, _, spellId
    if UnitBuff then name, _, _, _, duration, expires, _, _, _, spellId = UnitBuff("player", i)
    elseif C_UnitAuras and C_UnitAuras.GetBuffDataByIndex then
      local a = C_UnitAuras.GetBuffDataByIndex("player", i)
      if a then name, duration, expires, spellId = a.name, a.duration, a.expirationTime, a.spellId end
    end
    if not name then break end
    list[#list + 1] = { name = name, left = (expires and expires > 0) and (expires - GetTime()) or math.huge, id = spellId, dur = duration }
  end
  return list
end
local function ReadAuras()
  if InCombatLockdown() then return nil end
  local ok, list = pcall(Auras)
  return ok and list or nil
end
A.Auras = ReadAuras

-- Learns which buff each elixir/flask in your bags gives (the item's spell), so it also works after the bags run dry.
local function Learn(scan)
  NeutzePantryDB = NeutzePantryDB or {}
  local known = NeutzePantryDB.alertSpells or {}
  NeutzePantryDB.alertSpells = known
  for _, kind in ipairs({ "elixir", "flask" }) do
    known[kind] = known[kind] or {}
    for _, e in pairs(scan[kind] or {}) do
      for _, id in ipairs({ e.id, e.loId }) do
        local sname, sid = API.GetItemSpell(id)
        if sid then known[kind][sid] = true end
        if sname then known[kind][sname] = true end
      end
    end
  end
  return known
end

-- Seconds left on the main-hand weapon buff (stone, oil, poison), 0 when there is none, and its full time as far
-- as seen (the client only tells what is left). Readable in combat too.
local weaponFull = 0
local function WeaponLeft()
  if not GetWeaponEnchantInfo then return nil end
  local has, ms = GetWeaponEnchantInfo()
  if BF.Secret(has) or BF.Secret(ms) then return nil end   -- hidden in combat: no answer rather than an error
  if not has then weaponFull = 0; return 0 end
  local left = (ms or 0) / 1000
  weaponFull = math.max(weaponFull, left)
  return left, weaponFull
end
-- The weapon only counts when it can take a buff: a one- or two-handed weapon in the main hand.
local function HasWeapon()
  local id = GetInventoryItemID("player", 16)
  if not id then return false end
  local classID = BF.ItemClass(id)
  return classID == 2
end

local knownSpells                    -- Learn's answer, renewed only when the bags change
local remindAt, remindWhy = {}, {}   -- kind -> time and reason ("missing"/"expiring") of the last chat reminder
local lastScan = {}
local lastBuff = {}                  -- keys lit by the consumable glows at the last aura read

local function Remind(kind, left)
  local d = DB()
  local why = left and left > 0 and "expiring" or "missing"
  if InCombatLockdown() or (why == remindWhy[kind] and (GetTime() - (remindAt[kind] or -9999)) < 600) then return end
  remindAt[kind], remindWhy[kind] = GetTime(), why
  if d.chat then
    local what = "|cffffd100" .. BUFF_LABEL[kind] .. "|r"
    P(why == "expiring" and L["%s runs out in %d:%02d."]:format(what, math.floor(left / 60), math.floor(left % 60)) or L["%s is missing."]:format(what))
  end
  if d.sound and PlaySound then PlaySound(SOUNDKIT and SOUNDKIT.RAID_WARNING or 8959) end
  if d.screen then A.Screen((why == "expiring" and L["%s runs out soon"] or L["%s is missing"]):format(BUFF_LABEL[kind])) end
end

-- Elixirs stack, so each one glows when its own buff is missing, not when "an elixir" is missing
-- (otherwise the Defense elixir never glowed). Its buff comes from the item's spell, else from these names.
local ELIXIR_BUFFS = { armor = { "Lesser Armor", "Armor", "Greater Armor" } }
local function ItemBuffs(id, out)
  local sname, sid = API.GetItemSpell(id)
  if sname then out[sname] = true end
  if sid then out[sid] = true end
end
local function BuffLeft(auras, names)
  local left, dur
  for _, a in ipairs(auras) do
    if (names[a.name] or names[a.id]) and a.left > (left or -1) then left, dur = a.left, a.dur end
  end
  return left, dur
end
local catsOf = {}
local function ElixirKeys(items)
  local out, sec = {}, nil
  for _, s in ipairs(BF.sections) do if s.kind == "elixir" then sec = s end end
  local have = lastScan.elixir or {}
  for _, c in ipairs(sec and sec.cats or {}) do
    if HasMacro(c.macro) then
      local names = {}
      for _, n in ipairs(ELIXIR_BUFFS[c.key] or {}) do names[n] = true end
      local e = have[c.key]
      if e then ItemBuffs(e.id, names); if e.loId then ItemBuffs(e.loId, names) end end
      out[#out + 1] = { key = c.macro, names = names }
    end
  end
  for _, id in pairs(items) do
    if KindOf(id) == "elixir" then
      local names = {}
      ItemBuffs(id, names)
      local t = catsOf[id]
      if t == nil then local _, tt = BF.Classify(id); t = tt or false; catsOf[id] = t end   -- a tooltip read: once per item
      for _, c in ipairs(sec and sec.cats or {}) do
        if t and t[c.key] then for _, n in ipairs(ELIXIR_BUFFS[c.key] or {}) do names[n] = true end end
      end
      out[#out + 1] = { key = "item:" .. id, names = names }
    end
  end
  return out
end

-- Light every button for this kind: its Neutze macros (the ones you have items for first) and the bar items of it.
local function LightKind(kind, items, live)
  local sec
  for _, s in ipairs(BF.sections) do if s.kind == kind then sec = s end end
  local any, lit = false, {}
  if sec then
    local have = lastScan[kind] or {}
    local macros = {}
    for _, c in ipairs(sec.cats or {}) do if HasMacro(c.macro) then macros[#macros + 1] = c end end
    for _, c in ipairs(macros) do
      if have[BF.StockKey and BF.StockKey(sec, c) or c.key] or c.key == "any" or c.key == "auto" then lit[#lit + 1] = c.macro end
    end
    if #lit == 0 then for _, c in ipairs(macros) do lit[#lit + 1] = c.macro end end
  end
  for _, id in pairs(items) do if KindOf(id) == kind then lit[#lit + 1] = "item:" .. id end end
  for _, k in ipairs(lit) do Lit(k); if not live then lastBuff[k] = true end; any = true end
  return any
end

local function UpdateBuffs(items)
  local d = DB()
  local auras = ReadAuras()
  local away = UnitIsDeadOrGhost("player") or UnitOnTaxi("player")
  -- weapon buff: readable in combat, so always live
  if d.buff.weapon and not d.off.weapon and not away and HasWeapon() then
    local left, full = WeaponLeft()
    if left and left < A.Threshold(d.minutes, full) then
      if LightKind("weapon", items, true) then Remind("weapon", left) end
    else remindAt.weapon, remindWhy.weapon = nil, nil end
  end
  if not auras then                 -- in combat: keep what we knew
    for k in pairs(lastBuff) do Lit(k) end
    return
  end
  wipe(lastBuff)
  if away or (IsResting() and not d.resting) then return end
  local known = knownSpells or Learn(lastScan)
  for kind, label in pairs(BUFF_SECTIONS) do
    -- Glows even with nothing in your bags, so you see the buff ran out. Each kind has its own switch.
    if kind == "elixir" and d.buff.elixir and not d.off.elixir then
      local first
      for _, k in ipairs(ElixirKeys(items)) do
        local left, dur
        if next(k.names) then left, dur = BuffLeft(auras, k.names)
        else                                                     -- buff unknown: any "Elixir of ..." aura counts
          for _, a in ipairs(auras) do if a.name:find(label, 1, true) and a.left > (left or -1) then left, dur = a.left, a.dur end end
        end
        if not left or left < A.Threshold(d.minutes, dur) then
          Lit(k.key); lastBuff[k.key] = true
          if not first or (left or 0) < first then first = left or 0 end
        end
      end
      if first then Remind("elixir", first > 0 and first or nil) else remindAt.elixir, remindWhy.elixir = nil, nil end
    elseif kind ~= "elixir" and d.buff[kind] and not d.off[kind] then
      local left, dur
      for _, a in ipairs(auras) do
        local hit = (kind == "food" and WELL_FED[a.name]) or (known[kind] and (known[kind][a.id] or known[kind][a.name]))
                    or (kind ~= "food" and a.name:find(label, 1, true))   -- "Elixir of ...", "Flask of ...", never seen in bags
        if hit and a.left > (left or -1) then left, dur = a.left, a.dur end
      end
      if not left or left < A.Threshold(d.minutes, dur) then
        if LightKind(kind, items) then Remind(kind, left) end
      else
        remindAt[kind], remindWhy[kind] = nil, nil
      end
    end
  end
end

-- Other add-ons (Self Buffs) add checks: f(auras) returns the keys that should glow: macro names,
-- "spell:<name>" or "item:<name>" (lower case). auras = { { name, left, id }, ... }, or nil in combat (unreadable).
A.buffChecks = A.buffChecks or {}
-- On/off switches shown on the Glow page, in groups: "pantry" (food, elixirs, flasks, weapon buffs), "general"
-- (sleeping bag, campfire, tracking), "race" (this character's race) and "class" (this character's class).
-- s = { label, group, get(), set(on), order }. Self Buffs, Debuffs and Cooldowns add theirs.
A.switches = A.switches or {}
function A.AddSwitch(sw) A.switches[#A.switches + 1] = sw end
for i, k in ipairs({ "food", "elixir", "flask", "weapon" }) do
  A.AddSwitch({ label = BUFF_LABEL[k], group = "pantry", order = i,
    get = function() return DB().buff[k] end, set = function(v) DB().buff[k] = v end })
end
local function ExtraBuffs()      -- also in cities and inns: that is where you light a campfire or roll out the bag
  if UnitIsDeadOrGhost("player") or UnitOnTaxi("player") then return end
  local auras = ReadAuras()
  for _, f in ipairs(A.buffChecks) do
    local ok, keys = pcall(f, auras)
    for _, k in ipairs(ok and keys or {}) do Lit(k) end
  end
end

-- Refreshing is cheap now, so other add-ons may ask often: the bars are only walked again when they changed
-- (barsDirty), and refreshes are merged to at most five a second. In combat, rage and cooldown events can fire many
-- times a second; before, every one of them walked every bar button and made the game stutter.
local barMap, barItems, barsDirty = {}, {}, true
-- The game's own count (how many of the item you carry, bottom right) on a button that holds a Neutze's Pantry
-- macro: shown unless switched off on this page. Only its alpha
-- changes, so the bar's own count updates keep working and nothing protected is touched in combat.
local countHidden = {}
local function GameCounts(map)
  local hide = DB().gameCount == false
  local now = {}
  if hide then
    for _, sec in ipairs(BF.sections) do
      for _, c in ipairs(sec.kind and sec.cats or {}) do
        for _, b in ipairs(map[c.macro] or {}) do
          local fs = b.Count or (b.GetName and b:GetName() and _G[b:GetName() .. "Count"])
          if fs and fs.SetAlpha then now[b] = fs; fs:SetAlpha(0) end
        end
      end
    end
  end
  for b, fs in pairs(countHidden) do if not now[b] then fs:SetAlpha(1) end end
  countHidden = now
end
local function RefreshNow()
  wipe(state)
  if barsDirty then barMap, barItems = Scan(); barsDirty = false end
  Stock(barItems)
  UpdateBuffs(barItems)
  ExtraBuffs()
  Paint(barMap)
  GameCounts(barMap)
end
local queued, lastRun = false, 0
local function Refresh()
  if queued then return end
  queued = true
  local wait = math.max(0.05, 0.2 - (GetTime() - lastRun))
  C_Timer.After(wait, function() queued = false; lastRun = GetTime(); RefreshNow() end)
end
A.Refresh = Refresh
function A.BarsChanged() barsDirty = true; Refresh() end

table.insert(BF.onUpdate, function(scan) lastScan = scan; knownSpells = Learn(scan); barsDirty = true; Refresh() end)

-- ---------- events ----------
local BAR_EVENTS = { ACTIONBAR_SLOT_CHANGED = true, ACTIONBAR_PAGE_CHANGED = true, UPDATE_BONUS_ACTIONBAR = true,
                     UPDATE_SHAPESHIFT_FORM = true, UPDATE_MACROS = true, SKILL_LINES_CHANGED = true,
                     PLAYER_REGEN_ENABLED = true, PLAYER_REGEN_DISABLED = true }
local ev = CreateFrame("Frame")
for _, e in ipairs({ "UNIT_AURA", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED", "PLAYER_UPDATE_RESTING", "ACTIONBAR_SLOT_CHANGED",
                     "ACTIONBAR_PAGE_CHANGED", "UPDATE_BONUS_ACTIONBAR", "UPDATE_SHAPESHIFT_FORM", "UNIT_INVENTORY_CHANGED",
                     "PLAYER_DEAD", "PLAYER_UNGHOST", "UPDATE_MACROS", "SKILL_LINES_CHANGED", "GET_ITEM_INFO_RECEIVED" }) do
  pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", function(_, e, unit)
  if (e == "UNIT_AURA" or e == "UNIT_INVENTORY_CHANGED") and unit ~= "player" then return end
  if BAR_EVENTS[e] then barsDirty = true end
  Refresh()
end)
local ticks = 0
C_Timer.NewTicker(10, function()   -- buffs tick down without events; once a minute also look at the bars again
  ticks = ticks + 1
  if ticks % 6 == 0 then barsDirty = true end
  Refresh()
end)

-- ---------- options page ----------
local function Check(parent, anchor, x, y, text, get, set)
  local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
  cb:SetSize(24, 24)
  cb:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", x, y)
  if type(cb.text) == "table" and cb.text.SetText then cb.text:SetText("") end
  local fs = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  fs:SetPoint("LEFT", cb, "RIGHT", 2, 0); fs:SetText(text)
  cb:SetChecked(get())
  cb:SetScript("OnClick", function(self) set(self:GetChecked() and true or false); Refresh() end)
  if BF.Native then BF.Native(cb, fs) end
  return cb
end
local function Note(parent, anchor, y, text, font)
  local fs = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
  fs:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, y)
  fs:SetWidth(BF.CONTENT_W()); fs:SetJustifyH("LEFT"); fs:SetText(text)
  return fs
end

local SEC = { group = "glow", display = 90, order = 95, page = L["Glow"], title = L["Glow: buffs, ready spells and stock"] }
SEC.custom = function(p, h)
  if BF.SetupButton then BF.SetupButton(p, "glow", h) end
  local d = DB()
  local height = 0
  if not BF.HasPantry() and #A.buffChecks == 0 then
    local n = Note(p, h, -6, L["Nothing to light up yet: install Neutze's Pantry (food, elixirs, weapon buffs, ...) or Neutze's Self Buffs."])
    SEC.height = 30
    return n
  end
  local t = p:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  t:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -6)
  t:SetText(L["Glow golden (and a chat line out of combat) when one is missing or has less than (0 = 1:30 or 5% of its time)"])
  local box = CreateFrame("EditBox", nil, p, "InputBoxTemplate")
  box:SetSize(26, 20); box:SetAutoFocus(false); box:SetNumeric(true); box:SetMaxLetters(3)
  box:SetPoint("LEFT", t, "LEFT", (BF.TextWidth({ GetFontString = function() return t end })) + 10, 0)
  box:SetText(tostring(d.minutes))
  local function apply(b) local n = tonumber(b:GetText()); if n then d.minutes = n end; b:SetText(tostring(d.minutes)); Refresh() end
  box:SetScript("OnEnterPressed", function(b) apply(b); b:ClearFocus() end)
  box:SetScript("OnEditFocusLost", apply)
  local mins = p:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  mins:SetPoint("LEFT", box, "RIGHT", 4, 0); mins:SetText(L["minutes left:"])
  -- what glows: Pantry, General, then this character's race and class
  local prev = t
  for _, grp in ipairs({ { "pantry", L["Pantry"] }, { "general", L["General"] }, { "race", (UnitRace("player")) or L["Race"] },
                         { "class", (UnitClass("player")) or L["Class"] } }) do
    local list = {}
    for _, sw in ipairs(A.switches) do if sw.group == grp[1] then list[#list + 1] = sw end end
    table.sort(list, function(x, y) return (x.order or 50) < (y.order or 50) end)
    if #list > 0 then
      local head = Note(p, prev, -8, grp[2] .. ":", "GameFontNormalSmall")
      local rowAnchor, first, col = head, nil, 0
      for _, sw in ipairs(list) do
        local cb = Check(p, rowAnchor, col * 150, -2, sw.label, sw.get, sw.set)
        if col == 0 then first = cb end
        col = col + 1
        if col >= 4 then col, rowAnchor = 0, first end
      end
      prev = first
      height = height + 20 + math.ceil(#list / 4) * 26
    end
  end
  local rn = Note(p, prev, -8, L["Reminders (here and on the Self Buffs page) reach you by:"], "GameFontNormalSmall")
  local c2 = Check(p, rn, 0, -4, L["Chat message"], function() return d.chat end, function(v) d.chat = v end)
  Check(p, rn, 130, -4, L["On screen"], function() return d.screen end, function(v) d.screen = v end)
  Check(p, rn, 250, -4, L["Sound"], function() return d.sound end, function(v) d.sound = v end)
  Check(p, rn, 350, -4, L["Also in cities and inns"], function() return d.resting end, function(v) d.resting = v end)
  local c3 = Check(p, c2, 0, -2, L["Chat line when you use your last one or run out"], function() return d.lastOne ~= false end, function(v) d.lastOne = v end)
  local c4 = Check(p, c3, 0, -2, L["Show how many are left on the button (with the stock border)"], function() return d.count ~= false end, function(v) d.count = v; Refresh() end)
  local c6 = Check(p, c4, 20, -2, L["... but only a 0 when none is left"], function() return d.countOnlyEmpty end, function(v) d.countOnlyEmpty = v or nil; Refresh() end)
  local c5 = Check(p, c6, -20, -2, L["Show the game's own item count on Pantry macro buttons"], function() return d.gameCount ~= false end, function(v) d.gameCount = v; Refresh() end)
  c5 = Check(p, c5, 0, -2, L["Also ElvUI and other bars built on LibActionButton"], function() return d.lab ~= false end, function(v) d.lab = v; Refresh() end)
  height = height + 26
  c5 = Check(p, c5, 0, -2, L["Orange border when running low (below \"keep at least\"; red when none is left stays)"], function() return d.lowBorder ~= false end, function(v) d.lowBorder = v; Refresh() end)
  height = height + 20 + 26
  height = height + 20 + 26 + 26 + 26 + 26 + 26 + 26
  local last = c5

  -- per Pantry module: glow and border on or off
  if BF.HasPantry() then
    local m = Note(p, c5, -10, L["Light up these Pantry modules at all (buff glow and stock border):"], "GameFontNormalSmall")
    local col, rowAnchor, first, rows = 0, m, nil, 0
    for _, sec in ipairs(BF.sections) do
      if sec.kind and sec.cats then
        if col == 0 then rows = rows + 1 end
        local cb = Check(p, rowAnchor, col * 150, -2, sec.page or sec.title,
          function() return not d.off[sec.kind] end, function(v) d.off[sec.kind] = (not v) or nil end)
        if col == 0 then first = cb end
        col = col + 1
        if col >= 4 then col, rowAnchor = 0, first end
      end
    end
    last = first or m
    height = height + 24 + rows * 26

    local s = Note(p, last, -10, L["Keep at least (0 = no border). Below it the button gets a steady border (and the count, if on above): orange low, red empty or main item gone:"], "GameFontNormalSmall")
    local g, gh = BF.TargetGrid(p, s, Refresh)
    last = g
    height = height + 24 + gh
  end
  local n = Note(p, last, -10, L["Works on Neutze macros and on spells, items and your own macros on the Blizzard bars, Bartender4, Dominos and ElvUI (and other bars built on LibActionButton)."])
  SEC.height = height + 30
  return n
end
BF.RegisterSection(SEC)

-- ---------- setup window (asked once per account; Core's BF.RegisterSetup) ----------
if BF.RegisterSetup then
  BF.RegisterSetup({
    key = "glow", order = 10, title = L["Neutze's Glow"],
    intro = L["How should Glow remind you when a buff runs out or an item is used up? You can change it later on its options page."],
    build = function(ui)
      local d = DB()
      local chat = ui:Check(L["Chat message"], d.chat)
      local screen = ui:Check(L["On screen"], d.screen)
      local sound = ui:Check(L["Sound"], d.sound)
      local resting = ui:Check(L["Also in cities and inns"], d.resting)
      local count = ui:Check(L["Show how many are left on the button (with the stock border)"], d.count ~= false)
      return function() return { chat = chat(), screen = screen(), sound = sound(), resting = resting(), count = count() } end
    end,
    apply = function(v)
      local d = DB()
      for _, k in ipairs({ "chat", "screen", "sound", "resting", "count" }) do if v[k] ~= nil then d[k] = v[k] end end
      if BF.Glow and BF.Glow.Refresh then pcall(BF.Glow.Refresh) end
    end,
  })
end
