-- Neutze's Companion: keeps the companion pet you typed in for this character summoned.
-- It only summons when you have NO pet out, so a pet you call by hand is left alone.
-- Never in combat, while stealthed or feigning death, mounted, on a flight path, dead,
-- casting, channeling, or eating/drinking. Optional: pause in dungeons, raids and battlegrounds.
NeutzeCompanion = NeutzeCompanion or {}
local NC = NeutzeCompanion
local _, ns = ...
local L = ns.L
local PREFIX = "|cff66ccffNeutze's Companion|r: "

local function DB()
  NeutzeCompanionDB = NeutzeCompanionDB or {}
  local d = NeutzeCompanionDB
  if d.pauseInstances == nil then d.pauseInstances = false end
  if d.dismissStealth == nil then d.dismissStealth = true end
  return d
end

-- ---------- pet lookup (pet journal; falls back to the old companion API) ----------
local function lower(s) return s and s:lower() or "" end

local function FindPet(name)
  if not name or name == "" then return nil end
  local want = lower(name)
  if C_PetJournal then
    if C_PetJournal.FindPetIDByName then
      local _, guid = C_PetJournal.FindPetIDByName(name)
      if guid then return { guid = guid, name = name } end
    end
    local n = C_PetJournal.GetNumPets and select(1, C_PetJournal.GetNumPets()) or 0
    for i = 1, n do
      local guid, _, owned, custom, _, _, _, species = C_PetJournal.GetPetInfoByIndex(i)
      if guid and owned ~= false and (lower(custom) == want or lower(species) == want) then
        return { guid = guid, name = (custom and custom ~= "" and custom) or species }
      end
    end
  elseif GetNumCompanions then
    for i = 1, GetNumCompanions("CRITTER") do
      local _, cname = GetCompanionInfo("CRITTER", i)
      if lower(cname) == want then return { index = i, name = cname } end
    end
  end
  return nil
end

local function SummonedGUID()
  if C_PetJournal and C_PetJournal.GetSummonedPetGUID then return C_PetJournal.GetSummonedPetGUID() end
  if GetNumCompanions then
    for i = 1, GetNumCompanions("CRITTER") do
      local _, _, _, _, active = GetCompanionInfo("CRITTER", i)
      if active then return "companion-" .. i end
    end
  end
  return nil
end

local function Summon(pet)
  if pet.guid then C_PetJournal.SummonPetByGUID(pet.guid)
  elseif pet.index then CallCompanion("CRITTER", pet.index) end
end

local function Dismiss()
  local cur = SummonedGUID()
  if not cur then return end
  if C_PetJournal and C_PetJournal.SummonPetByGUID and not tostring(cur):find("^companion%-") then
    C_PetJournal.SummonPetByGUID(cur)          -- summoning the active pet again puts it away
  elseif DismissCompanion then DismissCompanion("CRITTER") end
end

-- ---------- when is it OK to summon ----------
-- The eating and drinking buffs. Matched by name, so the game's own (translated) names of Food (433) and Drink (430)
-- are added to the English ones.
local FOOD = { ["Food"]=true, ["Drink"]=true, ["Food & Drink"]=true, ["Refreshment"]=true }
local function SpellName(id)
  if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(id) end
  if GetSpellInfo then return (GetSpellInfo(id)) end
end
for _, id in ipairs({ 433, 430 }) do
  local ok, n = pcall(SpellName, id)
  if ok and type(n) == "string" and n ~= "" then FOOD[n] = true end
end
local function EatingNow()
  for i = 1, 40 do
    local name = UnitBuff and UnitBuff("player", i)
    if not name then
      if C_UnitAuras and C_UnitAuras.GetBuffDataByIndex then
        local a = C_UnitAuras.GetBuffDataByIndex("player", i); name = a and a.name
      end
    end
    if not name then return false end
    if FOOD[name] then return true end
  end
  return false
end

-- pcall: right after a fight the game can still hide a buff's name; when it can't be read, wait for the next check.
local function EatingOrDrinking()
  local ok, eating = pcall(EatingNow)
  return (not ok) or eating
end

local function Hidden()
  return (IsStealthed and IsStealthed()) or (UnitIsFeignDeath and UnitIsFeignDeath("player"))
end

local function CanSummon()
  local d = DB()
  if InCombatLockdown() or UnitAffectingCombat("player") then return false end
  if UnitIsDeadOrGhost("player") or Hidden() then return false end
  if IsMounted() or (UnitOnTaxi and UnitOnTaxi("player")) or (UnitInVehicle and UnitInVehicle("player")) then return false end
  if (UnitCastingInfo and UnitCastingInfo("player")) or (UnitChannelInfo and UnitChannelInfo("player")) then return false end
  if EatingOrDrinking() then return false end
  if d.pauseInstances then
    local inInst, kind = IsInInstance()
    if inInst and (kind == "party" or kind == "raid" or kind == "pvp" or kind == "arena") then return false end
  end
  return true
end

-- Summons in a row that brought no pet out (the game can refuse one); the 5 s check stops after three.
local tries, triedName = 0, nil
local RETRY = { PLAYER_ENTERING_WORLD = true, ZONE_CHANGED_NEW_AREA = true, PLAYER_UNGHOST = true, PLAYER_ALIVE = true,
                PLAYER_REGEN_ENABLED = true, PLAYER_MOUNT_DISPLAY_CHANGED = true }

function NC.Check()
  local d = DB()
  if d.dismissStealth and Hidden() and SummonedGUID() and not InCombatLockdown() then Dismiss(); return end
  if not d.name or d.name == "" then return end
  if d.name ~= triedName then tries, triedName = 0, d.name end
  if SummonedGUID() then tries = 0; return end      -- a pet is out (yours or one you called by hand)
  if not CanSummon() then return end
  if tries >= 3 then return end                     -- three summons brought no pet: wait for the next zone, fight or mount
  local pet = FindPet(d.name)
  if pet then tries = tries + 1; pcall(Summon, pet) end
end

-- ---------- events ----------
local pending = false
local function Soon(delay)
  if pending then return end
  pending = true
  C_Timer.After(delay or 1.5, function() pending = false; NC.Check() end)
end

local f = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "PLAYER_UNGHOST", "PLAYER_ALIVE",
                     "PLAYER_REGEN_ENABLED", "PLAYER_MOUNT_DISPLAY_CHANGED", "UPDATE_STEALTH",
                     "COMPANION_UPDATE", "PLAYER_CONTROL_GAINED", "UNIT_SPELLCAST_STOP" }) do
  pcall(f.RegisterEvent, f, e)
end
f:SetScript("OnEvent", function(_, e, unit)
  if e == "UNIT_SPELLCAST_STOP" and unit ~= "player" then return end
  if (e == "PLAYER_ENTERING_WORLD" and not NC.macroDone) or (e == "PLAYER_REGEN_ENABLED" and NC.macroPending) then
    NC.macroDone, NC.macroPending = true, false
    if C_Timer and NC.WriteMacro then C_Timer.After(3, NC.WriteMacro) end   -- keep the "NPcoPet" macro current
  end
  if RETRY[e] then tries = 0 end
  Soon(e == "PLAYER_ENTERING_WORLD" and 4 or 1.5)
end)
if C_Timer and C_Timer.NewTicker then C_Timer.NewTicker(5, function() NC.Check() end) end  -- after eating, landing, ...

-- ---------- options panel ----------
local panel = CreateFrame("Frame")
panel.name = "Neutze's Companion"
local status, box

-- ---------- character macro "NPcoPet" (so the pet shows on your bar) ----------
local MACRO = "NPcoPet"            -- NP + module code, like the Pantry macros; was "Companion" before 0.0.2
local function PetIcon(pet)
  if pet.guid and C_PetJournal and C_PetJournal.GetPetInfoByPetID then
    local icon = select(9, C_PetJournal.GetPetInfoByPetID(pet.guid))
    if icon then return icon end
  end
  if pet.index and GetCompanionInfo then
    local _, _, _, icon = GetCompanionInfo("CRITTER", pet.index)
    if icon then return icon end
  end
  return 134400
end

local function MacroBody(pet)
  if pet.guid then
    return '/run local g="' .. pet.guid .. '" if C_PetJournal.GetSummonedPetGUID()~=g then C_PetJournal.SummonPetByGUID(g) end'
  end
  return "/run CallCompanion(\"CRITTER\"," .. pet.index .. ")"
end

-- Create or update the macro; returns a short note (or nil).
local function WriteMacro(pet)
  if not pet or not CreateMacro then return nil end
  if InCombatLockdown() then NC.macroPending = true; return L["Macro updates after combat."] end
  local idx = GetMacroIndexByName(MACRO)
  if idx and idx > 0 then EditMacro(idx, MACRO, PetIcon(pet), MacroBody(pet)); return nil end
  -- just try: the client knows its own cap (Forever allows 30 per character; MAX_CHARACTER_MACROS can say 18)
  local ok, made = pcall(CreateMacro, MACRO, PetIcon(pet), MacroBody(pet), true)
  if not ok or not made or made == 0 then
    return L["|cffff5555Character macro tab is full|r - free a slot for the \"NPcoPet\" macro."]
  end
  return L["Macro |cffffd200NPcoPet|r created on the character tab - drag it to your bar."]
end
NC.WriteMacro = function() return WriteMacro(FindPet(DB().name)) end

local function SetPet(name)
  local d = DB()
  NC.lastNote = nil
  local before = d.name
  d.name = name and name:gsub("^%s+", ""):gsub("%s+$", "") or ""
  local pet = FindPet(d.name)
  if d.name == "" then
    if status then status:SetText(L["No companion set for this character."]) end
  elseif pet then
    local note = WriteMacro(pet)
    if status then status:SetText(L["|cff33ff33Found:|r %s - it will be summoned whenever no pet is out."]:format(pet.name) .. (note and ("  " .. note) or "")) end
    NC.lastNote = note
    -- Swap to a newly chosen pet now; opening the options page (same name) leaves a pet you called by hand alone.
    if d.name ~= before and CanSummon() and (not pet.guid or SummonedGUID() ~= pet.guid) then Summon(pet) end
  else
    if status then status:SetText(L["|cffff5555Not found|r in your pet journal. Check the spelling (the pet's name as shown in the journal)."]) end
  end
  return pet
end

local function CurrentPetName()
  local cur = SummonedGUID()
  if not cur then return nil end
  if C_PetJournal and C_PetJournal.GetPetInfoByPetID and not tostring(cur):find("^companion%-") then
    local _, custom, _, _, _, _, _, species = C_PetJournal.GetPetInfoByPetID(cur)
    return (custom and custom ~= "") and custom or species
  end
  if GetCompanionInfo then
    local i = tonumber(tostring(cur):match("(%d+)"))
    if i then local _, n = GetCompanionInfo("CRITTER", i); return n end
  end
end

local function Check(label, key, anchor, tip)
  local cb = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
  cb:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -8)
  local t = cb.Text or cb.text or _G[(cb.GetName and cb:GetName() or "") .. "Text"]
  if not t and cb.CreateFontString then t = cb:CreateFontString(nil, "ARTWORK", "GameFontHighlight"); t:SetPoint("LEFT", cb, "RIGHT", 2, 0) end
  if t then t:SetText(label) end
  cb:SetChecked(DB()[key])
  cb:SetScript("OnClick", function(self) DB()[key] = self:GetChecked() and true or false; NC.Check() end)
  cb.tooltipText = tip
  return cb
end

panel:SetScript("OnShow", function(self)
  if self.built then
    box:SetText(DB().name or ""); SetPet(DB().name)
    return
  end
  self.built = true
  local title = self:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
  title:SetPoint("TOPLEFT", 16, -16)
  title:SetText("Neutze's Companion")
  local sub = self:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
  sub:SetWidth(580); sub:SetJustifyH("LEFT")
  sub:SetText(L["Type the companion pet for THIS character. Whenever you have no pet out, it is summoned again (after login, loading screens, landing, dismounting, reviving, eating). A pet you call by hand is left alone."])

  local label = self:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  label:SetPoint("TOPLEFT", sub, "BOTTOMLEFT", 0, -16)
  label:SetText(L["Companion for this character:"])

  box = CreateFrame("EditBox", nil, self, "InputBoxTemplate")
  box:SetSize(260, 24)
  box:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 6, -6)
  box:SetAutoFocus(false)
  box:SetText(DB().name or "")
  box:SetScript("OnEnterPressed", function(b) SetPet(b:GetText()); b:ClearFocus() end)
  box:SetScript("OnEditFocusLost", function(b) SetPet(b:GetText()) end)
  box:SetScript("OnEscapePressed", function(b) b:SetText(DB().name or ""); b:ClearFocus() end)

  local use = CreateFrame("Button", nil, self, "UIPanelButtonTemplate")
  use:SetSize(150, 22)
  use:SetPoint("LEFT", box, "RIGHT", 8, 0)
  use:SetText(L["Use current pet"])
  use:SetScript("OnClick", function()
    local n = CurrentPetName()
    if n then box:SetText(n); SetPet(n) else status:SetText(L["Summon a pet first, then click this."]) end
  end)

  status = self:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  status:SetPoint("TOPLEFT", box, "BOTTOMLEFT", -6, -6)
  status:SetWidth(580); status:SetJustifyH("LEFT")

  local c1 = Check(L["Put the pet away while stealthed or feigning death"], "dismissStealth", status,
                   L["So it doesn't give you away."])
  Check(L["Pause in dungeons, raids and battlegrounds"], "pauseInstances", c1,
        L["No automatic summoning inside instances."])
  SetPet(DB().name)
end)

-- options page under Neutze's (Options > AddOns > Neutze's > Neutze's Companion)
local OpenPanel = NeutzePantry.AddSubPage(panel)

SLASH_NEUTZECOMPANION1 = "/nc"
SLASH_NEUTZECOMPANION2 = "/companion"
SlashCmdList.NEUTZECOMPANION = function(msg)
  msg = msg and msg:gsub("^%s+", ""):gsub("%s+$", "") or ""
  if msg ~= "" then
    local pet = SetPet(msg)
    print(PREFIX .. (pet and L["companion set to %s."]:format(pet.name) or L["no pet called \"%s\" in your pet journal."]:format(msg)))
    return
  end
  OpenPanel()
end

-- ---------- setup window (asked once per account; Core's BF.RegisterSetup) ----------
local BFs = NeutzePantry
if BFs and BFs.RegisterSetup then
  BFs.RegisterSetup({
    key = "companion", order = 30, title = L["Neutze's Companion"],
    intro = L["Companion keeps your chosen pet out. Which pet is set per character on its options page."],
    build = function(ui)
      local d = DB()
      local st = ui:Check(L["Put the pet away while stealthed or feigning death"], d.dismissStealth)
      local inst = ui:Check(L["Pause in dungeons, raids and battlegrounds"], d.pauseInstances)
      return function() return { dismissStealth = st(), pauseInstances = inst() } end
    end,
    apply = function(v)
      local d = DB()
      if v.dismissStealth ~= nil then d.dismissStealth = v.dismissStealth end
      if v.pauseInstances ~= nil then d.pauseInstances = v.pauseInstances end
    end,
  })
end
