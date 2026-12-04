-- Neutze's Cooldowns (every class and every race): with Neutze's Glow, your class cooldowns and your race's ability glow golden on your bar (the
-- spell itself or a macro of yours that shows it) when they are ready: learned, off cooldown, and usable (enough
-- rage, the right stance). Interrupts glow only while your target casts; Overpower, Revenge and Execute whenever
-- the game lets you use them. By default only in combat or with an enemy targeted, so the bar isn't lit all day.
-- Each spell has its own box on the Glow page (Race and Class). Settings for all characters: NeutzePantryDB.cooldowns.
local BF = NeutzePantry
if not BF or not BF.Needs or not BF.Needs("Neutze's Cooldowns", 2) then return end
local G = BF.Glow
if not (G and G.buffChecks) then return end
local API = BF.API
local GetSpellInfo, GetSpellCooldown, IsUsableSpell = API.GetSpellInfo, API.GetSpellCooldown, API.IsUsableSpell
local _, ns = ...
local L = ns.L

-- spell: the English name, which is also the key of the spell's switch in the saved settings, so a switch survives a
-- change of the game's language. id: the spell ID, which gives the name in the game's own language (see LocalName).
-- kind: nil = a cooldown, "interrupt" = only while the target casts, "reactive" = whenever usable (procs, Execute)
local CLASS = {
  WARRIOR = {
    { spell = "Bloodrage", id = 2687 }, { spell = "Berserker Rage", id = 18499 }, { spell = "Death Wish", id = 12292 }, { spell = "Recklessness", id = 1719 },
    { spell = "Sweeping Strikes", id = 12328 }, { spell = "Shield Wall", id = 871 }, { spell = "Retaliation", id = 20230 }, { spell = "Last Stand", id = 12975 },
    { spell = "Shield Block", id = 2565, off = true }, { spell = "Intimidating Shout", id = 5246, off = true }, { spell = "Challenging Shout", id = 1161, off = true },
    { spell = "Pummel", id = 6552, kind = "interrupt" }, { spell = "Shield Bash", id = 72, kind = "interrupt" },
    { spell = "Overpower", id = 7384, kind = "reactive" }, { spell = "Revenge", id = 6572, kind = "reactive" }, { spell = "Execute", id = 5308, kind = "reactive" },
  },
  HUNTER = {
    { spell = "Rapid Fire", id = 3045 }, { spell = "Bestial Wrath", id = 19574 }, { spell = "Intimidation", id = 19577 }, { spell = "Aimed Shot", id = 19434, off = true },
    { spell = "Scatter Shot", id = 19503 }, { spell = "Deterrence", id = 19263 }, { spell = "Feign Death", id = 5384, off = true }, { spell = "Disengage", id = 781, off = true },
    { spell = "Mongoose Bite", id = 1495, kind = "reactive" }, { spell = "Counterattack", id = 19306, kind = "reactive" },
  },
  SHAMAN = {
    { spell = "Elemental Mastery", id = 16166 }, { spell = "Nature's Swiftness", id = 16188 }, { spell = "Stormstrike", id = 17364, off = true }, { spell = "Mana Tide Totem", id = 16190 },
    { spell = "Grounding Totem", id = 8177, off = true },
    { spell = "Earth Shock", id = 8042, kind = "interrupt" },
  },
  -- The other classes (spell names of the English client; a spell this character doesn't know never glows).
  ROGUE = {
    { spell = "Adrenaline Rush", id = 13750 }, { spell = "Blade Flurry", id = 13877 }, { spell = "Cold Blood", id = 14177 }, { spell = "Preparation", id = 14185 },
    { spell = "Evasion", id = 5277 }, { spell = "Sprint", id = 2983, off = true }, { spell = "Vanish", id = 1856, off = true }, { spell = "Blind", id = 2094, off = true },
    { spell = "Kick", id = 1766, kind = "interrupt" }, { spell = "Riposte", id = 14251, kind = "reactive" },
  },
  MAGE = {
    { spell = "Arcane Power", id = 12042 }, { spell = "Presence of Mind", id = 12043 }, { spell = "Combustion", id = 11129 }, { spell = "Cold Snap", id = 12472 },
    { spell = "Evocation", id = 12051 }, { spell = "Ice Block", id = 11958, off = true }, { spell = "Frost Nova", id = 122, off = true }, { spell = "Blink", id = 1953, off = true },
    { spell = "Counterspell", id = 2139, kind = "interrupt" },
  },
  PRIEST = {
    { spell = "Power Infusion", id = 10060 }, { spell = "Inner Focus", id = 14751 }, { spell = "Desperate Prayer", id = 13908 },
    { spell = "Psychic Scream", id = 8122, off = true }, { spell = "Fear Ward", id = 6346, off = true },
    { spell = "Silence", id = 15487, kind = "interrupt" },
  },
  WARLOCK = {
    { spell = "Amplify Curse", id = 18288 }, { spell = "Fel Domination", id = 18708 }, { spell = "Death Coil", id = 6789, off = true },
    { spell = "Howl of Terror", id = 5484, off = true }, { spell = "Shadowburn", id = 17877, off = true },
  },
  DRUID = {
    { spell = "Innervate", id = 29166 }, { spell = "Nature's Swiftness", id = 17116 }, { spell = "Barkskin", id = 22812 }, { spell = "Frenzied Regeneration", id = 22842 },
    { spell = "Enrage", id = 5229, off = true }, { spell = "Dash", id = 1850, off = true }, { spell = "Tranquility", id = 740, off = true },
    { spell = "Bash", id = 5211, kind = "interrupt" },
  },
  PALADIN = {
    { spell = "Divine Favor", id = 20216 }, { spell = "Lay on Hands", id = 633 }, { spell = "Holy Shield", id = 20925 }, { spell = "Repentance", id = 20066 },
    { spell = "Divine Shield", id = 642, off = true }, { spell = "Blessing of Protection", id = 1022, off = true }, { spell = "Blessing of Freedom", id = 1044, off = true },
    { spell = "Hammer of Justice", id = 853, kind = "interrupt" }, { spell = "Hammer of Wrath", id = 24275, kind = "reactive" },
  },
}
local RACE = {   -- by the race's file name (UnitRace 2nd value)
  NightElf = { { spell = "Shadowmeld", id = 20580 }, { spell = "Elune's Light" } },
  Dwarf    = { { spell = "Stoneform", id = 20594 } },
  Gnome    = { { spell = "Escape Artist", id = 20589 } },
  Human    = { { spell = "Perception", id = 20600 } },
  Orc      = { { spell = "Blood Fury", id = 20572 } },
  Scourge  = { { spell = "Will of the Forsaken", id = 7744 } },
  Tauren   = { { spell = "War Stomp", id = 20549 } },
  Troll    = { { spell = "Berserking", id = 20554 } },
}

local function DB()
  NeutzePantryDB = NeutzePantryDB or {}
  local d = NeutzePantryDB.cooldowns
  if not d then d = { when = "fight", on = {} }; NeutzePantryDB.cooldowns = d end
  d.on = d.on or {}
  return d
end
local function On(s)
  local v = DB().on[s.spell]
  if v == nil then return not s.off end
  return v
end

local mine = {}
do
  local _, class = UnitClass("player")
  local _, race = UnitRace("player")
  for _, s in ipairs(CLASS[class] or {}) do s.group = "class"; mine[#mine + 1] = s end
  for _, s in ipairs(RACE[race] or {}) do s.group = "race"; mine[#mine + 1] = s end
end
-- The spell's name in the game's language: the action bar, the spell book and macros all use it. An English client
-- keeps the English name, so a wrong ID can never break it there; /np cooldowns shows where the two disagree.
local ENGLISH = GetLocale() == "enUS" or GetLocale() == "enGB"
local function IdName(s) return s.id and GetSpellInfo(s.id) or nil end
local function LocalName(s)
  if ENGLISH then return s.spell end
  local ok, n = pcall(IdName, s)
  return (ok and n) or s.spell
end
for _, s in ipairs(mine) do s.name = LocalName(s) end
if #mine == 0 then return end

local function Known(name)
  local _, _, _, _, _, _, id = GetSpellInfo(name)
  if not id then return false end
  if IsPlayerSpell then return IsPlayerSpell(id) end
  if IsSpellKnown then return IsSpellKnown(id) end
  return true
end
local function TargetCasts()
  if not UnitExists("target") or not UnitCanAttack("player", "target") then return false end
  return (UnitCastingInfo and UnitCastingInfo("target")) or (UnitChannelInfo and UnitChannelInfo("target")) or false
end
local function Fighting()
  if UnitAffectingCombat("player") then return true end
  return UnitExists("target") and UnitCanAttack("player", "target") and not UnitIsDeadOrGhost("target")
end

-- seconds until the next cooldown we watch is over: Glow is told then, the game sends no event for it
local nextReady
local function Ready(s)
  local usable = IsUsableSpell(s.name)
  if not usable then return false end
  local start, dur = GetSpellCooldown(s.name)
  start, dur = start or 0, dur or 0
  if start == 0 or dur <= 1.5 then return true end            -- off cooldown (or only the global one)
  local left = start + dur - GetTime()
  if left > 0 and (not nextReady or left < nextReady) then nextReady = left end
  return false
end

-- Everything follows "when" by default (quiet in town). "Race abilities always" lets your race's
-- abilities glow whenever they are ready (Shadowmeld can't even be used in a fight).
local function Check()
  local d, keys = DB(), {}
  nextReady = nil
  if UnitIsDeadOrGhost("player") or UnitOnTaxi("player") then return keys end
  local fight = d.when == "always" or (d.when == "combat" and UnitAffectingCombat("player")) or (d.when == "fight" and Fighting())
  for _, s in ipairs(mine) do
    if (fight or (s.group == "race" and d.raceAlways)) and On(s) and Known(s.name) then
      local ok, ready = pcall(Ready, s)          -- the client may hide cooldowns from add-ons: then just no glow
      if ok and ready and (s.kind ~= "interrupt" or TargetCasts()) then keys[#keys + 1] = "spell:" .. s.name:lower() end
    end
  end
  return keys
end
-- /np cooldowns: what the game tells about each spell, to see why one doesn't glow.
BF.commands.cooldowns = function()
  for _, s in ipairs(mine) do
    local name, _, _, _, _, _, id = GetSpellInfo(s.name)
    local okU, usable = pcall(IsUsableSpell, s.name)
    local okC, start, dur = pcall(GetSpellCooldown, s.name)
    local okI, idName = pcall(IdName, s)
    local check = (okI and idName and idName ~= s.name) and (" |cffff5555(" .. s.id .. " is " .. tostring(idName) .. ")|r") or ""
    print(string.format("  %s: %s, known %s, usable %s, cooldown %s, switch %s%s", s.name, name and ("id " .. tostring(id)) or "|cffff5555not found|r",
      tostring(Known(s.name)), okU and tostring(usable) or "hidden", okC and string.format("%.0f/%.0f", start or 0, dur or 0) or "hidden", On(s) and "on" or "off", check))
  end
end
table.insert(G.buffChecks, Check)

if G.AddSwitch then
  for i, s in ipairs(mine) do
    G.AddSwitch({ label = s.name, group = s.group, order = 50 + i,
      get = function() return On(s) end, set = function(v) DB().on[s.spell] = v end })
  end
end

-- Refresh Glow when a cooldown starts or ends, rage changes what's usable, the target starts casting, a fight starts.
local ev, queued, timer = CreateFrame("Frame"), false, nil
for _, e in ipairs({ "SPELL_UPDATE_COOLDOWN", "SPELL_UPDATE_USABLE", "PLAYER_TARGET_CHANGED", "PLAYER_REGEN_DISABLED",
                     "PLAYER_REGEN_ENABLED", "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_CHANNEL_START",
                     "UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_INTERRUPTED" }) do
  pcall(ev.RegisterEvent, ev, e)
end
local function Soon(delay)
  if queued then return end
  queued = true
  C_Timer.After(delay or 0.1, function()
    queued = false
    G.Refresh()
    if nextReady and nextReady < 600 then        -- wake up when the soonest cooldown is over
      if timer then timer:Cancel() end
      timer = C_Timer.NewTimer(nextReady + 0.05, function() timer = nil; Soon(0) end)
    end
  end)
end
ev:SetScript("OnEvent", function(_, e, unit)
  if e:find("^UNIT_SPELLCAST") and unit ~= "target" then return end
  Soon()
end)

-- ---------- options page ----------
local WHEN = {
  { "fight",  L["In combat or with an enemy targeted"] },
  { "combat", L["Only in combat"] },
  { "always", L["Always"] },
}
local SEC = { group = "glow", display = 92, order = 96, page = L["Cooldowns"], title = L["Cooldowns: glow when ready"] }
SEC.custom = function(p, h)
  if BF.SetupButton then BF.SetupButton(p, "cooldowns", h) end
  local d = DB()
  local intro = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  intro:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -6)
  intro:SetWidth(BF.CONTENT_W()); intro:SetJustifyH("LEFT")
  intro:SetText(L["Your class cooldowns and your race's abilities glow golden on your bar when they are ready (as set below). Interrupts (Pummel, Shield Bash, Earth Shock) only while your target casts. Switch single spells on or off on the Glow page, under Race and Class. /np cooldowns shows what the game says about each. They glow:"])
  local boxes, prev = {}, intro
  for i, w in ipairs(WHEN) do
    local cb = CreateFrame("CheckButton", nil, p, "UIRadioButtonTemplate")
    cb:SetSize(16, 16); cb:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", i == 1 and 4 or 0, i == 1 and -8 or -6)
    local fs = cb.text or cb.Text or p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:ClearAllPoints(); fs:SetPoint("LEFT", cb, "RIGHT", 4, 0); fs:SetFontObject("GameFontHighlightSmall"); fs:SetText(w[2])
    cb:SetChecked(d.when == w[1])
    cb:SetScript("OnClick", function()
      d.when = w[1]
      for j, b in ipairs(boxes) do b:SetChecked(WHEN[j][1] == d.when) end
      G.Refresh()
    end)
    if BF.Native then BF.Native(cb, fs) end
    boxes[i], prev = cb, cb
  end
  local rcb = CreateFrame("CheckButton", nil, p, "UICheckButtonTemplate")
  rcb:SetSize(24, 24); rcb:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", -8, -6)
  if type(rcb.text) == "table" and rcb.text.SetText then rcb.text:SetText("") end
  rcb:SetChecked(d.raceAlways and true or false)
  rcb:SetScript("OnClick", function(self) d.raceAlways = self:GetChecked() and true or false; G.Refresh() end)
  local rfs = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  rfs:SetPoint("LEFT", rcb, "RIGHT", 2, 0); rfs:SetText(L["Race abilities (Shadowmeld, Stoneform ...) glow always when ready"])
  if BF.Native then BF.Native(rcb, rfs) end
  local list = {}
  for _, s in ipairs(mine) do list[#list + 1] = s.name end
  local n = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  n:SetPoint("TOPLEFT", rcb, "BOTTOMLEFT", 4, -8)
  n:SetWidth(BF.CONTENT_W()); n:SetJustifyH("LEFT")
  n:SetText("|cffa0a0a0" .. L["For this character (only the ones you have learned glow): %s."]:format(table.concat(list, ", ")) .. "|r")
  SEC.height = 60 + #WHEN * 22 + 70
  return n
end
BF.RegisterSection(SEC)

-- ---------- setup window (asked once per account; Core's BF.RegisterSetup) ----------
if BF.RegisterSetup then
  BF.RegisterSetup({
    key = "cooldowns", order = 13, title = L["Neutze's Cooldowns"],
    intro = L["Your class cooldowns and your race's abilities glow golden on your bar when they are ready. You can change it later on its options page."],
    build = function(ui)
      local d = DB()
      ui:Text(L["They glow:"], "GameFontNormalSmall")
      local when = ui:Radio(WHEN, d.when or "fight")
      local race = ui:Check(L["Race abilities whenever they are ready"], d.raceAlways)
      return function() return { when = when(), raceAlways = race() } end
    end,
    apply = function(v)
      local d = DB()
      if v.when ~= nil then d.when = v.when end
      if v.raceAlways ~= nil then d.raceAlways = v.raceAlways end
      if BF.Glow and BF.Glow.Refresh then pcall(BF.Glow.Refresh) end
    end,
  })
end
