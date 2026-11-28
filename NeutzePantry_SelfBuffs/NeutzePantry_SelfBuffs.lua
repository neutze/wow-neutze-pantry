-- Neutze's Self Buffs: one macro per buff you put on yourself. With Neutze's Alerts the macro glows golden when the
-- buff is missing or has less than N minutes left (default 15, set per buff, for all characters).
--  * NPsbBag:   uses the Cozy Sleeping Bag. Glows only when the bag is in your bags.
--  * NPsbCamp:  uses the Basic Campfire Kit, same rules.
--  * NPsbShout: casts Battle Shout (warriors). Glows only when you know the spell.
--  * NPsbVictory: casts Victory Rush (warriors); glows whenever it can be used (after a killing blow, off cooldown).
--  * NPsbHerbs, NPsbMinerals, NPsbTreasure: Find Herbs, Find Minerals, Find Treasure (dwarves). Only one tracking can
--    be on at a time, so these glow together when none of them is on (no minutes).
local BF = NeutzePantry
local A_ = BF.API
local GetItemCount, GetSpellInfo, GetSpellCooldown, IsUsableSpell, GetSpellTexture =
  A_.GetItemCount, A_.GetSpellInfo, A_.GetSpellCooldown, A_.IsUsableSpell, A_.GetSpellTexture
local P = BF.Print

local BUFFS = {
  { key = "bag",   macro = "NPsbBag",   label = "Cozy Sleeping Bag", item = "Cozy Sleeping Bag",
    auras = { "cozy sleeping bag", "sleeping bag", "cozy" }, body = "#showtooltip\n/use Cozy Sleeping Bag" },
  { key = "camp",  macro = "NPsbCamp",  label = "Campfire Kit", item = "Basic Campfire Kit",
    auras = { "campfire", "camp fire" }, body = "#showtooltip\n/use Basic Campfire Kit" },
  { key = "shout", macro = "NPsbShout", label = "Battle Shout", spell = "Battle Shout", class = "WARRIOR",
    auras = { "battle shout" }, body = "#showtooltip\n/cast Battle Shout" },
  { key = "vrush", macro = "NPsbVictory", label = "Victory Rush", spell = "Victory Rush", class = "WARRIOR", ready = true,
    body = "#showtooltip\n/cast Victory Rush" },
  { key = "herbs",    macro = "NPsbHerbs",    label = "Find Herbs",    spell = "Find Herbs",    track = true, body = "#showtooltip\n/cast Find Herbs" },
  { key = "minerals", macro = "NPsbMinerals", label = "Find Minerals", spell = "Find Minerals", track = true, body = "#showtooltip\n/cast Find Minerals" },
  { key = "treasure", macro = "NPsbTreasure", label = "Find Treasure", spell = "Find Treasure", track = true, race = "Dwarf",
    body = "#showtooltip\n/cast Find Treasure" },
}

-- Account-wide (Johannes, 2026-11-28): the macros are on the General tab and the settings are shared by every
-- character; a character without the bag, the spell or the race simply never glows.
local function DB()
  NeutzePantryDB = NeutzePantryDB or {}
  local d = NeutzePantryDB.selfBuffs
  if not d then d = {}; NeutzePantryDB.selfBuffs = d end
  for _, b in ipairs(BUFFS) do d[b.key] = d[b.key] or { on = true, minutes = 15 } end
  return d
end

local function Usable(b)
  if b.class and select(2, UnitClass("player")) ~= b.class then return false end
  if b.race and select(2, UnitRace("player")) ~= b.race then return false end
  if b.item then return (GetItemCount(b.item) or 0) > 0 end
  if b.spell then return GetSpellInfo(b.spell) ~= nil end
  return true
end

local function Left(b, auras)
  local left
  for _, a in ipairs(auras) do
    local n = (a.name or ""):lower()
    for _, w in ipairs(b.auras) do
      if n == w or n:find(w, 1, true) then left = math.max(left or 0, a.left); break end
    end
  end
  return left
end

-- Is this tracking on? The tracking list where the client has one, else the tracking shows as a buff.
local function Tracking(b, auras)
  local M = C_Minimap
  if M and M.GetNumTrackingTypes and M.GetTrackingInfo then
    for i = 1, M.GetNumTrackingTypes() do
      local a, b2, c = M.GetTrackingInfo(i)
      local name, active = a, c
      if type(a) == "table" then name, active = a.name, a.active end
      if name == b.spell then return active and true or false end
    end
  end
  if GetTrackingTexture then
    local t = GetTrackingTexture()
    if t and t == GetSpellTexture(b.spell) then return true end
  end
  for _, a in ipairs(auras) do if a.name == b.spell then return true end end
  return false
end

-- Alerts asks this every refresh: which of our macros should glow. auras is nil in combat (the client hides
-- them then): the buff and tracking buttons keep their last answer, Victory Rush is checked live.
local lastAura = {}
local function Check(auras)
  local d, out = DB(), {}
  if not auras then
    for _, m in ipairs(lastAura) do out[#out + 1] = m end
    for _, b in ipairs(BUFFS) do
      if b.ready and d[b.key].on and Usable(b) then
        local start, dur = GetSpellCooldown(b.spell)
        if IsUsableSpell(b.spell) and ((start or 0) == 0 or (dur or 0) <= 1.5) then out[#out + 1] = b.macro end
      end
    end
    return out
  end
  local tracks, anyOn = {}, false
  for _, b in ipairs(BUFFS) do
    if b.track and d[b.key].on and Usable(b) then
      tracks[#tracks + 1] = b.macro
      if Tracking(b, auras) then anyOn = true end
    end
  end
  if not anyOn then for _, m in ipairs(tracks) do out[#out + 1] = m end end
  for _, b in ipairs(BUFFS) do
    local s = d[b.key]
    if b.ready and s.on and Usable(b) then
      local usable = IsUsableSpell(b.spell)
      local start, dur = GetSpellCooldown(b.spell)
      if usable and ((start or 0) == 0 or (dur or 0) <= 1.5) then out[#out + 1] = b.macro end
    elseif not b.track and not b.ready and s.on and Usable(b) then
      local left = Left(b, auras)
      if not left or left < (s.minutes or 15) * 60 then out[#out + 1] = b.macro end
    end
  end
  wipe(lastAura)
  for _, m in ipairs(out) do
    local ready = false
    for _, b in ipairs(BUFFS) do if b.macro == m and b.ready then ready = true end end
    if not ready then lastAura[#lastAura + 1] = m end
  end
  return out
end
if BF.Alerts and BF.Alerts.buffChecks then
  table.insert(BF.Alerts.buffChecks, Check)
  -- Victory Rush lights up for a few seconds only: refresh as soon as a spell becomes usable or comes off cooldown.
  local ev, queued = CreateFrame("Frame"), false
  ev:RegisterEvent("SPELL_UPDATE_USABLE"); ev:RegisterEvent("SPELL_UPDATE_COOLDOWN"); ev:RegisterEvent("PLAYER_TARGET_CHANGED")
  ev:SetScript("OnEvent", function()
    if queued or select(2, UnitClass("player")) ~= "WARRIOR" then return end
    queued = true
    C_Timer.After(0.1, function() queued = false; BF.Alerts.Refresh() end)
  end)
end

local function MakeOrPickup(b)
  if InCombatLockdown() then return end
  local id = GetMacroIndexByName(b.macro)
  if not id or id == 0 then
    if GetNumMacros() >= (MAX_ACCOUNT_MACROS or 120) then P("your General macro tab is full."); return end
    id = CreateMacro(b.macro, BF.ICON, b.body, nil)
  end
  PickupMacro(id)
end

-- ---------- options page ----------
local SEC = { group = "selfbuffs", display = 8, order = 98, page = "Self Buffs", title = "Self Buffs: sleeping bag, shouts and tracking" }
SEC.custom = function(p, h)
  local d = DB()
  local intro = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  intro:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -6)
  intro:SetWidth(BF.CONTENT_W()); intro:SetJustifyH("LEFT")
  intro:SetText("Click a button to create its macro (General tab) and pick it up. "
    .. (BF.Alerts and "It glows golden when the buff is missing or has less than the minutes you set (with the bag or the spell available)."
        or "|cffff8040Enable Neutze's Alerts for the golden glow.|r"))
  local prev = intro
  for _, b in ipairs(BUFFS) do
    local s = d[b.key]
    local btn = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
    btn:SetSize(160, 22); btn:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, prev == intro and -10 or -6)
    btn:SetText(b.label)
    btn:SetScript("OnClick", function() MakeOrPickup(b) end)
    local cb = CreateFrame("CheckButton", nil, p, "UICheckButtonTemplate")
    cb:SetSize(24, 24); cb:SetPoint("LEFT", btn, "RIGHT", 10, 0)
    if type(cb.text) == "table" and cb.text.SetText then cb.text:SetText("") end
    cb:SetChecked(s.on)
    cb:SetScript("OnClick", function(self) s.on = self:GetChecked() and true or false; if BF.Alerts then BF.Alerts.Refresh() end end)
    local fs = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("LEFT", cb, "RIGHT", 2, 0)
    fs:SetText(b.track and "glow when no tracking is on" or b.ready and "glow when it can be used (warriors)" or "glow under")
    if b.track or b.ready then
      if b.race then local r = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r:SetPoint("LEFT", fs, "RIGHT", 4, 0); r:SetText("(dwarves)") end
      prev = btn
    else
    local box = CreateFrame("EditBox", nil, p, "InputBoxTemplate")
    box:SetSize(30, 20); box:SetAutoFocus(false); box:SetNumeric(true); box:SetMaxLetters(3)
    box:SetPoint("LEFT", fs, "RIGHT", 8, 0); box:SetText(tostring(s.minutes))
    local function apply(e) local n = tonumber(e:GetText()); if n then s.minutes = n end; e:SetText(tostring(s.minutes)); if BF.Alerts then BF.Alerts.Refresh() end end
    box:SetScript("OnEnterPressed", function(e) apply(e); e:ClearFocus() end)
    box:SetScript("OnEditFocusLost", apply)
    local m = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    m:SetPoint("LEFT", box, "RIGHT", 4, 0); m:SetText("minutes" .. (b.class and " (warriors)" or ""))
    prev = btn
    end
  end
  SEC.height = 40 + #BUFFS * 28
  return prev
end
BF.RegisterSection(SEC)
