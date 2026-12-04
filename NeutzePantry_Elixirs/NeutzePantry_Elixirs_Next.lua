-- Next missing buff (macro NPelNext): one button that, each time you press it, uses the next elixir, flask, scroll
-- or juju in your bags whose buff you don't have, in the order of a priority list per character. Press it again and
-- it moves on to the next missing one, until every buff you carry an item for is up.
--
-- How it works: the macro body is rewritten (out of combat, like every Pantry macro) after each bag or aura change,
-- so it always holds "/use <the next item>". In a fight the game lets no add-on edit a macro, so there it keeps the
-- item it had until the fight ends.
--
-- Settings, per character (NeutzePantryCharDB.nextBuff): order = the priority list (nil = sorted for your spec, the
-- same stat order the other Pantry pages use), on = { ["elixir:str"] = true/false } overrides of the spec default.
-- Account-wide (NeutzePantryDB.nextBuff): refresh = also use it again with less than this many minutes left (0 = only
-- when missing), hold = after using an item whose buff then doesn't show, skip it this many minutes (two buffs that
-- replace each other never loop), glow = light the button with Neutze's Glow while a buff is missing (default off), say = a chat
-- line when you press it with every buff up.
local BF = NeutzePantry
if not BF or not BF.RegisterSection then return end
local API = BF.API
-- Translations: the texts this module shows, by their English wording; a language without an entry shows English.
local L = setmetatable({}, { __index = function(_, k) return k end })
if GetLocale() == "deDE" then
  L["Next Missing Buff"] = "Nächster fehlender Buff"
  L["Next missing buff"] = "Nächster fehlender Buff"
  L["Elixir"] = "Elixier"
  L["Flask"] = "Fläschchen"
  L["Scroll"] = "Rolle"
  L["Juju"] = "Juju"
  L["One button for all your elixirs, flasks, scrolls and juju: each press uses the next item in your bags whose buff you don't have, top of the list first, until every buff is up. It updates out of combat; in a fight it keeps the item it had."] = "Ein Knopf für alle Elixiere, Fläschchen, Rollen und Juju: jeder Druck benutzt das nächste Item in deinen Taschen, dessen Buff dir fehlt, von oben nach unten, bis alle Buffs aktiv sind. Er aktualisiert sich außerhalb des Kampfes; im Kampf behält er das Item, das er hatte."
  L["Create / pick up NPelNext"] = "NPelNext erstellen / aufnehmen"
  L["Light up the button while a buff is missing (needs Neutze's Glow)"] = "Knopf leuchten lassen, solange ein Buff fehlt (braucht Neutze's Glow)"
  L["Say so in chat when you press it and every buff is up"] = "Im Chat melden, wenn du drückst und alle Buffs aktiv sind"
  L["Also use it again with less than this many minutes left (0 = only when missing):"] = "Auch erneut benutzen, wenn weniger als so viele Minuten übrig sind (0 = nur wenn er fehlt):"
  L["After using an item whose buff then doesn't show, skip it for minutes:"] = "Ein Item, dessen Buff nach dem Benutzen nicht erscheint, so viele Minuten überspringen:"
  L["Priority (top first). Tick what the button may use, move with the arrows. Grey: none in your bags."] = "Reihenfolge (oben zuerst). Haken = darf benutzt werden, Pfeile verschieben. Grau: keins in den Taschen."
  L["Reset to my spec"] = "Für meine Spezialisierung zurücksetzen"
  L["nothing to use: every buff you have an item for is up (or was just used)."] = "nichts zu benutzen: alle Buffs, für die du ein Item hast, sind aktiv (oder gerade benutzt)."
  L["Uses now: %s"] = "Benutzt jetzt: %s"
  L["Nothing missing."] = "Nichts fehlt."
  L["your General macro tab is full."] = "dein Allgemein-Makro-Reiter ist voll."
end

local MACRO = "NPelNext"
local KIND_ORDER = { flask = 1, elixir = 2, scroll = 3, juju = 4 }   -- same stat: flask first, juju last
local KIND_LABEL = { flask = L["Flask"], elixir = L["Elixir"], scroll = L["Scroll"], juju = L["Juju"] }
local TARGETED = { scroll = true, juju = true }                      -- used on a target: always on you
-- Buffs whose aura name is not the item's spell name (Glow knows the same ones).
local EXTRA_NAMES = { ["elixir:armor"] = { "Lesser Armor", "Armor", "Greater Armor" } }

local function Char()
  NeutzePantryCharDB = NeutzePantryCharDB or {}
  local d = NeutzePantryCharDB.nextBuff
  if type(d) ~= "table" then d = {}; NeutzePantryCharDB.nextBuff = d end
  d.on = d.on or {}
  return d
end
-- Defaults are read through, not written into the saved table, so a value set elsewhere first (a preset) stays.
local ACC_DEFAULTS = { refresh = 0, hold = 10, glow = false, say = true }   -- glow off: Glow already lights each elixir macro
local function Acc()
  NeutzePantryDB = NeutzePantryDB or {}
  local s = NeutzePantryDB.nextBuff
  if type(s) ~= "table" then s = {}; NeutzePantryDB.nextBuff = s end
  if not getmetatable(s) then setmetatable(s, { __index = ACC_DEFAULTS }) end
  return s
end

-- ---------- the list: every elixir, flask, scroll and juju category of the modules you have ----------
local function Candidates()
  local list = {}
  for _, sec in ipairs(BF.sections) do
    if sec.kind and KIND_ORDER[sec.kind] then
      for i, c in ipairs(sec.cats or {}) do
        list[#list + 1] = { key = sec.kind .. ":" .. c.key, kind = sec.kind, cat = c.key, label = c.label, pos = i }
      end
    end
  end
  return list
end
-- How many stats the spec preset names: those are the ones the button uses unless you tick more.
local function SpecStats()
  local name = BF.SpecName()
  for _, sp in ipairs(BF.Specs()) do if sp[1] == name then return #sp[2] end end
  return 6
end
local function DefaultSorted(list)
  table.sort(list, function(a, b)
    local ra, rb = BF.Rank(a.cat), BF.Rank(b.cat)
    if ra ~= rb then return ra < rb end
    if KIND_ORDER[a.kind] ~= KIND_ORDER[b.kind] then return KIND_ORDER[a.kind] < KIND_ORDER[b.kind] end
    return a.pos < b.pos
  end)
  return list
end
local function DefaultOn(e)
  return e.kind ~= "juju" and BF.Rank(e.cat) <= SpecStats()      -- juju: rare and on a cooldown, so tick it yourself
end
-- The list in its order: your own order where you set one (categories new since then go after it), else the spec's.
local function Order()
  local all = DefaultSorted(Candidates())
  local d = Char()
  if type(d.order) ~= "table" then return all end
  local byKey, out, seen = {}, {}, {}
  for _, e in ipairs(all) do byKey[e.key] = e end
  for _, k in ipairs(d.order) do
    if byKey[k] and not seen[k] then out[#out + 1] = byKey[k]; seen[k] = true end
  end
  for _, e in ipairs(all) do if not seen[e.key] then out[#out + 1] = e end end
  return out
end
local function IsOn(e)
  local v = Char().on[e.key]
  if v == nil then return DefaultOn(e) end
  return v
end

-- ---------- auras (out of combat only: in a fight the client hides them from add-ons) ----------
local function ReadAuras()
  local list = {}
  for i = 1, 40 do
    local name, duration, expires, spellId
    if UnitBuff then
      local r = { UnitBuff("player", i) }
      name, duration, expires, spellId = r[1], r[5], r[6], r[10]
    elseif C_UnitAuras and C_UnitAuras.GetBuffDataByIndex then
      local a = C_UnitAuras.GetBuffDataByIndex("player", i)
      if a then name, duration, expires, spellId = a.name, a.duration, a.expirationTime, a.spellId end
    end
    if not name then break end
    list[#list + 1] = { name = name, id = spellId,
                        left = (expires and expires > 0) and (expires - GetTime()) or math.huge, dur = duration }
  end
  return list
end
local function Auras()
  if InCombatLockdown() then return nil end
  local ok, list = pcall(ReadAuras)
  return ok and list or nil
end

local function ItemSpell(id)
  local ok, name, sid = pcall(API.GetItemSpell, id)
  if ok then return name, sid end
end
-- True when the buff of this category is up with more than the refresh time left. It counts the strongest and the
-- weakest item of the category in your bags, so a weaker elixir of the same stat already up counts too.
local function Active(e, b, auras, refresh)
  local names, ids = {}, {}
  for _, id in ipairs({ b.id, b.loId }) do
    local n, sid = ItemSpell(id)
    if n then names[n] = true end
    if sid then ids[sid] = true end
  end
  for _, n in ipairs(EXTRA_NAMES[e.key] or {}) do names[n] = true end
  for _, a in ipairs(auras) do
    if (a.id and ids[a.id]) or names[a.name] then
      if a.left > refresh then return true end
    end
  end
  return false
end

-- ---------- which item the button uses ----------
local used = {}            -- category key -> GetTime() of the last use (or failed use) through this button
local pickKey, pickSpell, lastSuccess = nil, nil, 0
local lastResult           -- what Next() found last time the auras could be read

local function Held(key)
  local t = used[key]
  return t and (GetTime() - t) < (Acc().hold or 0) * 60
end
-- Returns pick { key, kind, id } (nil when nothing is missing), the item to show when nothing is missing, and whether
-- the auras could be read at all.
local function Next()
  local scan = BF.lastScan
  local auras = Auras()
  if not scan or not auras then
    if lastResult then return lastResult[1], lastResult[2], false end
    return nil, nil, false
  end
  local refresh = (Acc().refresh or 0) * 60
  local pick, show
  for _, e in ipairs(Order()) do
    if IsOn(e) then
      local b = scan[e.kind] and scan[e.kind][e.cat]
      if b then
        show = show or b.id
        if not pick and not Held(e.key) and not Active(e, b, auras, refresh) then
          pick = { key = e.key, kind = e.kind, id = b.id }
        end
      end
    end
  end
  lastResult = { pick, show }
  return pick, show, true
end
BF.NextBuff = Next

local function Body()
  local pick, show = Next()
  if pick then
    pickKey = pick.key
    pickSpell = select(2, ItemSpell(pick.id))
    BF.StockDB().last[MACRO] = pick.id       -- the empty-button icon then shows the last item it used
    return "#showtooltip\n/use " .. (TARGETED[pick.kind] and "[@player] " or "") .. "item:" .. pick.id
  end
  pickKey, pickSpell = nil, nil
  if show then
    -- Every buff is up: the button shows your top item and only says so. /script, not /run print, so Glow doesn't
    -- read it as "nothing left" and paint it red.
    local say = Acc().say and ("print(\"|cff66ccffNeutze's Pantry|r: " .. L["nothing to use: every buff you have an item for is up (or was just used)."] .. "\")") or "-- all up"
    return "#showtooltip item:" .. show .. "\n/script " .. say
  end
  -- nil: Core writes "nothing for Next missing buff in your bags" and gives the button its empty icon
end

local CAT = { key = "next", macro = MACRO, label = L["Next missing buff"], words = {} }

-- ---------- options page ----------
local function MakeOrPickup()
  if InCombatLockdown() then return end
  local idx = GetMacroIndexByName(MACRO)
  if not idx or idx == 0 then
    if GetNumMacros() >= (MAX_ACCOUNT_MACROS or 120) then BF.Print(L["your General macro tab is full."]); return end
    idx = CreateMacro(MACRO, BF.ICON, "#showtooltip", nil)
    BF.Update()
  end
  PickupMacro(idx)
end

local function Check(parent, anchor, x, y, text, get, set)
  local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
  cb:SetSize(24, 24); cb:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", x, y)
  if type(cb.text) == "table" and cb.text.SetText then cb.text:SetText("") end
  local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  fs:SetPoint("LEFT", cb, "RIGHT", 2, 0); fs:SetText(text)
  cb:SetChecked(get() and true or false)
  cb:SetScript("OnClick", function(self) set(self:GetChecked() and true or false) end)
  BF.Native(cb, fs)
  return cb, fs
end
local function Number(parent, anchor, text, get, set)
  local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  fs:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", anchor.GetObjectType and anchor:GetObjectType() == "CheckButton" and 4 or 0, -10)
  fs:SetText(text)
  local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
  box:SetSize(36, 20); box:SetAutoFocus(false); box:SetNumeric(true); box:SetMaxLetters(3)
  box:SetPoint("LEFT", fs, "RIGHT", 10, 0)
  box:SetText(tostring(get()))
  local function apply(b) local n = tonumber(b:GetText()); if n then set(n) end; b:SetText(tostring(get())); BF.UpdateSoon() end
  box:SetScript("OnEnterPressed", function(b) apply(b); b:ClearFocus() end)
  box:SetScript("OnEditFocusLost", apply)
  return fs
end

local function Build(content, sub)
  local s = Acc()
  local intro = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  intro:SetPoint("TOPLEFT", sub, "BOTTOMLEFT", 0, -10)
  intro:SetWidth(BF.CONTENT_W()); intro:SetJustifyH("LEFT")
  intro:SetText(L["One button for all your elixirs, flasks, scrolls and juju: each press uses the next item in your bags whose buff you don't have, top of the list first, until every buff is up. It updates out of combat; in a fight it keeps the item it had."])
  local btn = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
  btn:SetText(L["Create / pick up NPelNext"])
  btn:SetSize(BF.TextWidth(btn) + 30, 22)
  btn:SetPoint("TOPLEFT", intro, "BOTTOMLEFT", 0, -10)
  btn:SetScript("OnClick", MakeOrPickup)
  btn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine(MACRO)
    local pick = Next()
    GameTooltip:AddLine(pick and L["Uses now: %s"]:format(BF.ItemName(pick.id)) or L["Nothing missing."], 1, 1, 1, true)
    GameTooltip:Show()
  end)
  btn:SetScript("OnLeave", GameTooltip_Hide)

  local c1 = Check(content, btn, -4, -8, L["Light up the button while a buff is missing (needs Neutze's Glow)"],
    function() return s.glow end, function(v) s.glow = v; if BF.Glow and BF.Glow.Refresh then BF.Glow.Refresh() end end)
  local c2 = Check(content, c1, 0, 0, L["Say so in chat when you press it and every buff is up"],
    function() return s.say end, function(v) s.say = v; BF.UpdateSoon() end)
  local n1 = Number(content, c2, L["Also use it again with less than this many minutes left (0 = only when missing):"],
    function() return s.refresh end, function(v) s.refresh = v end)
  local n2 = Number(content, n1, L["After using an item whose buff then doesn't show, skip it for minutes:"],
    function() return s.hold end, function(v) s.hold = v end)

  local head = content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  head:SetPoint("TOPLEFT", n2, "BOTTOMLEFT", 0, -16)
  head:SetWidth(BF.CONTENT_W()); head:SetJustifyH("LEFT")
  head:SetText(L["Priority (top first). Tick what the button may use, move with the arrows. Grey: none in your bags."])
  local reset = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
  reset:SetText(L["Reset to my spec"])
  reset:SetSize(BF.TextWidth(reset) + 30, 22)
  reset:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, -6)

  -- One row per category; rows stay where they are and show whichever entry is at their place in the list.
  local rows, list = {}, Order()
  local function Paint()
    list = Order()
    local scan = BF.lastScan or {}
    for i, r in ipairs(rows) do
      local e = list[i]
      if e then
        local b = scan[e.kind] and scan[e.kind][e.cat]
        local text = i .. ". " .. KIND_LABEL[e.kind] .. ": " .. e.label
        if b then text = text .. "  |cffffffff" .. BF.ItemName(b.id) .. " x" .. (b.n or 0) .. "|r" end
        r.fs:SetText(text)
        r.fs:SetTextColor(b and 1 or .5, b and .82 or .5, b and 0 or .5)
        r.cb:SetChecked(IsOn(e))
        r.up:SetEnabled(i > 1); r.down:SetEnabled(i < #list)
        r:Show()
      else r:Hide() end
    end
  end
  local function Move(i, by)
    local keys = {}
    for k, e in ipairs(list) do keys[k] = e.key end
    local j = i + by
    if j < 1 or j > #keys then return end
    keys[i], keys[j] = keys[j], keys[i]
    Char().order = keys
    Paint(); BF.UpdateSoon()
  end
  local anchor = reset
  for i = 1, #list do
    local r = CreateFrame("Frame", nil, content)
    r:SetSize(BF.CONTENT_W(), 22)
    r:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, i == 1 and -6 or 0)
    r.up = CreateFrame("Button", nil, r, "UIPanelButtonTemplate"); r.up:SetSize(24, 20); r.up:SetPoint("LEFT", 0, 0); r.up:SetText("^")
    r.down = CreateFrame("Button", nil, r, "UIPanelButtonTemplate"); r.down:SetSize(24, 20); r.down:SetPoint("LEFT", r.up, "RIGHT", 2, 0); r.down:SetText("v")
    r.cb = CreateFrame("CheckButton", nil, r, "UICheckButtonTemplate"); r.cb:SetSize(22, 22); r.cb:SetPoint("LEFT", r.down, "RIGHT", 4, 0)
    if type(r.cb.text) == "table" and r.cb.text.SetText then r.cb.text:SetText("") end
    r.fs = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.fs:SetPoint("LEFT", r.cb, "RIGHT", 2, 0)
    r.up:SetScript("OnClick", function() Move(i, -1) end)
    r.down:SetScript("OnClick", function() Move(i, 1) end)
    r.cb:SetScript("OnClick", function(self) local e = list[i]; if e then Char().on[e.key] = self:GetChecked() and true or false; BF.UpdateSoon() end end)
    BF.Native(r.cb, r.fs)
    rows[i], anchor = r, r
  end
  reset:SetScript("OnClick", function() local d = Char(); d.order = nil; wipe(d.on); Paint(); BF.UpdateSoon() end)
  Paint()
  content:HookScript("OnShow", Paint)
  return anchor, 250 + #list * 22
end

local sec = { page = L["Next Missing Buff"], title = L["Next Missing Buff"], display = 3.2, order = 41, custom = true,
  cats = { CAT },
  body = function() return Body() end }
sec.custom = function(content, sub)
  local anchor, h = Build(content, sub)
  sec.height = h
  return anchor
end
BF.RegisterSection(sec)

-- ---------- after a use: update at once, and remember it so two buffs that replace each other don't loop ----------
local ev = CreateFrame("Frame")
for _, e in ipairs({ "UNIT_AURA", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_FAILED", "PLAYER_DEAD", "PLAYER_LOGIN" }) do
  pcall(ev.RegisterEvent, ev, e)
end
local function HasMacro() local i = GetMacroIndexByName(MACRO); return i and i > 0 end
ev:SetScript("OnEvent", function(_, e, unit, _, spellID)
  if e == "PLAYER_LOGIN" then
    -- Neutze's Glow: light the button while something is missing (Glow loads before or after this file).
    local G = BF.Glow
    if G and G.buffChecks then
      table.insert(G.buffChecks, function()
        if not Acc().glow or not HasMacro() then return end
        local pick = Next()
        if pick then return { MACRO } end
      end)
    end
    return
  end
  if e == "PLAYER_DEAD" then wipe(used); return end                -- buffs fall off on death: start again
  if unit ~= "player" or not HasMacro() then return end
  if e == "UNIT_AURA" then
    if not InCombatLockdown() then BF.UpdateSoon(0.3) end
    return
  end
  if BF.Secret(spellID) or not pickKey or not pickSpell or spellID ~= pickSpell then return end
  if e == "UNIT_SPELLCAST_SUCCEEDED" then
    used[pickKey], lastSuccess = GetTime(), GetTime()
  elseif GetTime() - lastSuccess > 1.6 then                       -- refused ("a more powerful spell"), not the GCD
    used[pickKey] = GetTime()
  else return end
  -- In a fight no macro can be edited: the use is only remembered here, and Core rewrites the macro the moment the
  -- fight ends (PLAYER_REGEN_ENABLED). Out of combat it moves on to the next item right away.
  if not InCombatLockdown() then BF.UpdateSoon(0.3) end
end)
