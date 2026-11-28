-- Neutze's Self Buffs: watches the buffs you put on yourself and tells Neutze's Glow when one is missing or has
-- less than N minutes left (set per buff, for all characters). Glow then lights the spell or item on your bar, your
-- own macro for it, or the NPsb macro this page makes (optional).
--  * Cozy Sleeping Bag (NPsbBag): only when the bag is in your bags. Default 15 minutes.
--  * Campfire (NPsbCamp): the Basic Campfire spell (Cooking) or the Basic Campfire Kit item. Default: when missing.
--  * Battle Shout (NPsbShout, warriors): only when you know the spell. Default: when missing (it lasts minutes only).
--  * NPsbVictory: casts Victory Rush (warriors); glows whenever it can be used (after a killing blow, off cooldown).
--  * NPsbHerbs, NPsbMinerals, NPsbTreasure: Find Herbs, Find Minerals, Find Treasure (dwarves). Only one tracking can
--    be on at a time, so these glow together when none of them is on (no minutes).
local BF = NeutzePantry
if not BF or not BF.Needs or not BF.Needs("Neutze's Self Buffs", 2) or BF.Replaces("Neutze's Self Buffs", "NeutzePantry_SelfBuffs") then return end
local A_ = BF.API
local GetItemCount, GetSpellInfo, GetSpellCooldown, IsUsableSpell, GetSpellTexture =
  A_.GetItemCount, A_.GetSpellInfo, A_.GetSpellCooldown, A_.IsUsableSpell, A_.GetSpellTexture
local P = BF.Print

local BUFFS = {
  { key = "bag",   macro = "NPsbBag",   label = "Cozy Sleeping Bag", item = "Cozy Sleeping Bag",
    auras = { "cozy sleeping bag", "sleeping bag", "cozy" }, body = "#showtooltip\n/use Cozy Sleeping Bag" },
  { key = "camp",  macro = "NPsbCamp",  label = "Campfire", item = "Basic Campfire Kit", spell = "Basic Campfire", either = true,
    auras = { "campfire", "camp fire", "cozy fire" }, body = "#showtooltip\n/cast Basic Campfire",
    itemBody = "#showtooltip\n/use Basic Campfire Kit", minutes = 0 },
  { key = "shout", macro = "NPsbShout", label = "Battle Shout", spell = "Battle Shout", class = "WARRIOR",
    auras = { "battle shout" }, body = "#showtooltip\n/cast Battle Shout", minutes = 0 },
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
  for _, b in ipairs(BUFFS) do d[b.key] = d[b.key] or { on = true, minutes = b.minutes or 15 } end
  if not d._v then          -- 2026-11-28: Battle Shout and the campfire no longer default to 15 minutes
    d._v = 2
    for _, b in ipairs(BUFFS) do if b.minutes and d[b.key].minutes == 15 then d[b.key].minutes = b.minutes end end
  end
  return d
end

local function Usable(b)
  if b.class and select(2, UnitClass("player")) ~= b.class then return false end
  if b.race and select(2, UnitRace("player")) ~= b.race then return false end
  local hasItem = b.item and (GetItemCount(b.item) or 0) > 0
  local knows = b.spell and GetSpellInfo(b.spell) ~= nil
  if b.either then return hasItem or knows end
  if b.item then return hasItem end
  if b.spell then return knows end
  return true
end
-- What Glow lights for a buff: the NPsb macro, the spell and the item, wherever they are on your bars.
local function Keys(b, out)
  out[#out + 1] = b.macro
  if b.spell then out[#out + 1] = "spell:" .. b.spell:lower() end
  if b.item then out[#out + 1] = "item:" .. b.item:lower() end
end
local function Fits(b)        -- class and race: a buff for another class or race never shows or glows
  if b.class and select(2, UnitClass("player")) ~= b.class then return false end
  if b.race and select(2, UnitRace("player")) ~= b.race then return false end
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
        if IsUsableSpell(b.spell) and ((start or 0) == 0 or (dur or 0) <= 1.5) then Keys(b, out) end
      end
    end
    return out
  end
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
  for _, b in ipairs(BUFFS) do
    local s = d[b.key]
    if b.ready and s.on and Usable(b) then
      local usable = IsUsableSpell(b.spell)
      local start, dur = GetSpellCooldown(b.spell)
      if usable and ((start or 0) == 0 or (dur or 0) <= 1.5) then Keys(b, out) end
    elseif not b.track and not b.ready and s.on and Usable(b) then
      local left = Left(b, auras)
      if not left or left < math.max((s.minutes or 15) * 60, 10) then
        local n = #out
        Keys(b, out)
        for i = n + 1, #out do lastAura[#lastAura + 1] = out[i] end
      end
    end
  end
  return out
end
local G = BF.Glow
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
    if GetNumMacros() >= (MAX_ACCOUNT_MACROS or 120) then P("your General macro tab is full."); return end
    local body = b.body
    if b.itemBody and not (b.spell and GetSpellInfo(b.spell)) then body = b.itemBody end
    id = CreateMacro(b.macro, BF.ICON, body, nil)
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
  intro:SetText("Put the spell or item on a bar yourself, or click a button to get a macro for it (General tab). "
    .. (BF.Glow and "It glows golden when the buff is missing or has less than the minutes you set (0 = only when it is gone). Only what fits this character is listed."
        or "|cffff8040Enable Neutze's Glow for the golden glow.|r"))
  local prev, shown = intro, 0
  for _, b in ipairs(BUFFS) do
    local s = d[b.key]
    if Fits(b) then
    shown = shown + 1
    local btn = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
    btn:SetSize(160, 22); btn:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, prev == intro and -10 or -6)
    btn:SetText(b.label)
    btn:SetScript("OnClick", function() MakeOrPickup(b) end)
    local cb = CreateFrame("CheckButton", nil, p, "UICheckButtonTemplate")
    cb:SetSize(24, 24); cb:SetPoint("LEFT", btn, "RIGHT", 10, 0)
    if type(cb.text) == "table" and cb.text.SetText then cb.text:SetText("") end
    cb:SetChecked(s.on)
    cb:SetScript("OnClick", function(self) s.on = self:GetChecked() and true or false; if BF.Glow then BF.Glow.Refresh() end end)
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
    local function apply(e) local n = tonumber(e:GetText()); if n then s.minutes = n end; e:SetText(tostring(s.minutes)); if BF.Glow then BF.Glow.Refresh() end end
    box:SetScript("OnEnterPressed", function(e) apply(e); e:ClearFocus() end)
    box:SetScript("OnEditFocusLost", apply)
    local m = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    m:SetPoint("LEFT", box, "RIGHT", 4, 0); m:SetText("minutes" .. (b.class and " (warriors)" or ""))
    prev = btn
    end
    end
  end
  SEC.height = 40 + shown * 28
  return prev
end
BF.RegisterSection(SEC)
