-- Neutze's Cooldowns (warriors, hunters, shamans and every race): with Neutze's Glow, your class cooldowns and your race's ability glow golden on your bar (the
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

-- kind: nil = a cooldown, "interrupt" = only while the target casts, "reactive" = whenever usable (procs, Execute)
local CLASS = {
  WARRIOR = {
    { spell = "Bloodrage" }, { spell = "Berserker Rage" }, { spell = "Death Wish" }, { spell = "Recklessness" },
    { spell = "Sweeping Strikes" }, { spell = "Shield Wall" }, { spell = "Retaliation" }, { spell = "Last Stand" },
    { spell = "Shield Block", off = true }, { spell = "Intimidating Shout", off = true }, { spell = "Challenging Shout", off = true },
    { spell = "Pummel", kind = "interrupt" }, { spell = "Shield Bash", kind = "interrupt" },
    { spell = "Overpower", kind = "reactive" }, { spell = "Revenge", kind = "reactive" }, { spell = "Execute", kind = "reactive" },
  },
  HUNTER = {
    { spell = "Rapid Fire" }, { spell = "Bestial Wrath" }, { spell = "Intimidation" }, { spell = "Aimed Shot" },
    { spell = "Scatter Shot" }, { spell = "Deterrence" }, { spell = "Feign Death", off = true }, { spell = "Disengage", off = true },
    { spell = "Mongoose Bite", kind = "reactive" }, { spell = "Counterattack", kind = "reactive" },
  },
  SHAMAN = {
    { spell = "Elemental Mastery" }, { spell = "Nature's Swiftness" }, { spell = "Stormstrike" }, { spell = "Mana Tide Totem" },
    { spell = "Grounding Totem", off = true },
    { spell = "Earth Shock", kind = "interrupt" },
  },
}
local RACE = {   -- by the race's file name (UnitRace 2nd value)
  NightElf = { { spell = "Shadowmeld" }, { spell = "Elune's Light" } },
  Dwarf    = { { spell = "Stoneform" } },
  Gnome    = { { spell = "Escape Artist" } },
  Human    = { { spell = "Perception" } },
  Orc      = { { spell = "Blood Fury" } },
  Scourge  = { { spell = "Will of the Forsaken" } },
  Tauren   = { { spell = "War Stomp" } },
  Troll    = { { spell = "Berserking" } },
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
  local usable = IsUsableSpell(s.spell)
  if not usable then return false end
  local start, dur = GetSpellCooldown(s.spell)
  start, dur = start or 0, dur or 0
  if start == 0 or dur <= 1.5 then return true end            -- off cooldown (or only the global one)
  local left = start + dur - GetTime()
  if left > 0 and (not nextReady or left < nextReady) then nextReady = left end
  return false
end

-- Your race's abilities glow whenever they are ready (Shadowmeld can't even be used in a fight), class cooldowns
-- only when "when" allows it.
local function Check()
  local d, keys = DB(), {}
  nextReady = nil
  if UnitIsDeadOrGhost("player") or UnitOnTaxi("player") then return keys end
  local fight = d.when == "always" or (d.when == "combat" and UnitAffectingCombat("player")) or (d.when == "fight" and Fighting())
  for _, s in ipairs(mine) do
    if (fight or s.group == "race") and On(s) and Known(s.spell) then
      local ok, ready = pcall(Ready, s)          -- the client may hide cooldowns from add-ons: then just no glow
      if ok and ready and (s.kind ~= "interrupt" or TargetCasts()) then keys[#keys + 1] = "spell:" .. s.spell:lower() end
    end
  end
  return keys
end
-- /np cooldowns: what the game tells about each spell, to see why one doesn't glow.
BF.commands.cooldowns = function()
  for _, s in ipairs(mine) do
    local name, _, _, _, _, _, id = GetSpellInfo(s.spell)
    local okU, usable = pcall(IsUsableSpell, s.spell)
    local okC, start, dur = pcall(GetSpellCooldown, s.spell)
    print(string.format("  %s: %s, known %s, usable %s, cooldown %s, switch %s", s.spell, name and ("id " .. tostring(id)) or "|cffff5555not found|r",
      tostring(Known(s.spell)), okU and tostring(usable) or "hidden", okC and string.format("%.0f/%.0f", start or 0, dur or 0) or "hidden", On(s) and "on" or "off"))
  end
end
table.insert(G.buffChecks, Check)

if G.AddSwitch then
  for i, s in ipairs(mine) do
    G.AddSwitch({ label = s.spell, group = s.group, order = 50 + i,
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
  { "fight",  "In combat or with an enemy targeted" },
  { "combat", "Only in combat" },
  { "always", "Always" },
}
local SEC = { group = "glow", display = 92, order = 96, page = "Cooldowns", title = "Cooldowns: glow when ready" }
SEC.custom = function(p, h)
  local d = DB()
  local intro = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  intro:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -6)
  intro:SetWidth(BF.CONTENT_W()); intro:SetJustifyH("LEFT")
  intro:SetText("Your class cooldowns and your race's abilities glow golden on your bar when they are ready (race abilities always, class cooldowns as set below). Interrupts (Pummel, Shield Bash, Earth Shock) only while your target casts. Switch single spells on or off on the Glow page, under Race and Class. /np cooldowns shows what the game says about each. Class cooldowns glow:")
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
  local list = {}
  for _, s in ipairs(mine) do list[#list + 1] = s.spell end
  local n = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  n:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", -4, -10)
  n:SetWidth(BF.CONTENT_W()); n:SetJustifyH("LEFT")
  n:SetText("|cffa0a0a0For this character (only the ones you have learned glow): " .. table.concat(list, ", ") .. ".|r")
  SEC.height = 60 + #WHEN * 22 + 40
  return n
end
BF.RegisterSection(SEC)
