-- Neutze's Hush: hides the red error messages that only repeat what you already know
-- ("Not enough mana", "Another action is in progress", "Out of range", "Ability is not ready yet", ...),
-- and keeps the ones that tell you something ("Inventory is full", "You can't carry any more of those items").
-- A hidden error also stays silent (no "Not enough mana!" voice). Errors not on the list always show.
NeutzeHush = NeutzeHush or {}
local NH = NeutzeHush
local PREFIX = "|cff66ccffNeutze's Hush|r: "
local _, ns = ...
local L = ns.L

-- The list. key = the game's global string (so it matches in every language),
-- text = the English text, used when the client has no such global.
-- hide = the default. Groups are only for the options page.
NH.LIST = {
  { group = "Resources" },
  { key = "ERR_OUT_OF_MANA",                text = "Not enough mana",                       hide = true },
  { key = "ERR_OUT_OF_RAGE",                text = "Not enough rage",                       hide = true },
  { key = "ERR_OUT_OF_ENERGY",              text = "Not enough energy",                     hide = true },
  { key = "ERR_OUT_OF_FOCUS",               text = "Not enough focus",                      hide = true },
  { key = "SPELL_FAILED_NO_COMBO_POINTS",   text = "That ability requires combo points",    hide = true },
  { group = "Cooldowns and casting" },
  { key = "ERR_ABILITY_COOLDOWN",           text = "Ability is not ready yet.",             hide = true },
  { key = "ERR_SPELL_COOLDOWN",             text = "Spell is not ready yet.",               hide = true },
  { key = "ERR_ITEM_COOLDOWN",              text = "Item is not ready yet.",                hide = true },
  { key = "SPELL_FAILED_SPELL_IN_PROGRESS", text = "Another action is in progress",         hide = true },
  { key = "SPELL_FAILED_NOT_READY",         text = "Not yet recovered",                     hide = true },
  { key = "SPELL_FAILED_CASTER_AURASTATE",  text = "You can't do that yet",                 hide = true },
  { key = "SPELL_FAILED_TARGET_AURASTATE",  text = "You can't do that yet",                 hide = true },
  { key = "NH_ALREADY_IN_USE",              text = "That is already being used.",           hide = true },  -- no known global: English text
  { key = "SPELL_FAILED_MOVING",            text = "Can't do that while moving",            hide = true },
  { key = "SPELL_FAILED_INTERRUPTED",       text = "Interrupted",                           hide = true },
  { group = "Range and position" },
  { key = "SPELL_FAILED_OUT_OF_RANGE",      text = "Out of range",                          hide = true },
  { key = "ERR_OUT_OF_RANGE",               text = "Out of range.",                         hide = true },
  { key = "ERR_BADATTACKPOS",               text = "You are too far away!",                 hide = true },
  { key = "SPELL_FAILED_TOO_CLOSE",         text = "Target too close",                      hide = true },
  { key = "ERR_BADATTACKFACING",            text = "You are facing the wrong way!",         hide = true },
  { key = "SPELL_FAILED_UNIT_NOT_INFRONT",  text = "Target needs to be in front of you.",   hide = true },
  { key = "SPELL_FAILED_NOT_BEHIND",        text = "You must be behind your target.",       hide = true },
  { key = "SPELL_FAILED_LINE_OF_SIGHT",     text = "Target not in line of sight",           hide = true },
  { group = "Targets" },
  { key = "ERR_GENERIC_NO_TARGET",          text = "You have no target.",                   hide = true },
  { key = "ERR_NO_ATTACK_TARGET",           text = "There is nothing to attack.",           hide = true },
  { key = "SPELL_FAILED_BAD_TARGETS",       text = "Invalid target",                        hide = true },
  { key = "SPELL_FAILED_BAD_IMPLICIT_TARGETS", text = "No target",                          hide = true },
  { key = "ERR_INVALID_ATTACK_TARGET",      text = "You cannot attack that target.",        hide = true },
  { key = "SPELL_FAILED_TARGETS_DEAD",      text = "Your target is dead",                   hide = true },
  { group = "Stances and forms" },
  { key = "SPELL_FAILED_ONLY_SHAPESHIFT",   text = "Must be in %s",                         hide = true },
  { key = "SPELL_FAILED_NOT_SHAPESHIFT",    text = "You are in shapeshift form",            hide = true },
  { group = "Worth reading (shown by default)" },
  { key = "SPELL_FAILED_NO_AMMO",           text = "Ammo needs to be in the paper doll ammo slot before it can be fired.", hide = false },
  { key = "ERR_INV_FULL",                   text = "Inventory is full.",                    hide = false },
  { key = "ERR_ITEM_MAX_COUNT",             text = "You can't carry any more of those items.", hide = false },
  { key = "ERR_BAG_FULL",                   text = "That bag is full.",                     hide = false },
  { key = "ERR_NOT_IN_COMBAT",              text = "You can't do that while in combat",     hide = false },
  { key = "ERR_NOT_EQUIPPABLE",             text = "You can't equip that item.",            hide = false },
  { key = "SPELL_FAILED_REAGENTS",          text = "Missing reagent: %s",                   hide = false },
  { key = "SPELL_FAILED_REQUIRES_SPELL_FOCUS", text = "Requires %s",                        hide = false },
  { key = "ERR_FISH_NOT_HOOKED",            text = "No fish are hooked.",                   hide = false },
}

-- ---------- settings (account-wide) ----------
local function DB()
  NeutzeHushDB = NeutzeHushDB or {}
  local d = NeutzeHushDB
  if d.enabled == nil then d.enabled = true end
  d.hide = d.hide or {}          -- [key] = true/false, only what you changed from the default
  d.extra = d.extra or {}        -- [exact message] = true: errors you hid with /hush last
  return d
end

-- The message as this client says it (localized global), or the English fallback.
function NH.Text(e) local g = e.key and _G[e.key]; return (type(g) == "string" and g ~= "") and g or e.text end

function NH.IsHidden(e)
  local v = DB().hide[e.key]
  if v == nil then return e.hide end
  return v
end

function NH.SetHidden(e, on)
  local d = DB()
  if on == e.hide then d.hide[e.key] = nil else d.hide[e.key] = on and true or false end
  NH.Rebuild()
end

-- "Must be in %s" -> "^Must be in .+$"; plain text -> exact match.
local function ToPattern(s)
  local p = s:gsub("%%%d?%$?[sd]", "\001"):gsub("[%^%$%(%)%.%[%]%*%+%-%?%%]", "%%%0"):gsub("\001", ".+")
  return "^" .. p .. "$"
end

-- "Out of range" and "Out of range." are one message: ignore a trailing full stop or "!".
local function Norm(s) return (s:gsub("[%.!]+$", "")) end

local exact, patterns = {}, {}
function NH.Rebuild()
  exact, patterns = {}, {}
  for _, e in ipairs(NH.LIST) do
    if e.key then
      local t, hidden = Norm(NH.Text(e)), NH.IsHidden(e)
      if t:find("%%") then
        patterns[#patterns + 1] = { ToPattern(t), hidden }
      elseif exact[t] == nil or hidden then   -- two keys with one text ("You can't do that yet"): hide wins
        exact[t] = hidden
      end
    end
  end
  for msg, on in pairs(DB().extra) do if on then exact[Norm(msg)] = true end end
end

function NH.ShouldHide(msg)
  if not DB().enabled or type(msg) ~= "string" then return false end
  msg = Norm(msg)
  local v = exact[msg]
  if v ~= nil then return v end
  for _, p in ipairs(patterns) do if msg:find(p[1]) then return p[2] end end
  return false                                   -- not on the list: always shown
end

-- ---------- the filter ----------
-- UIErrorsFrame shows the red text and plays the error voice from its OnEvent handler,
-- so dropping the event there hides both. Everything else (yellow info messages, other errors)
-- goes through untouched.
NH.counts = {}
local function Install()
  if NH.installed or not UIErrorsFrame then return end
  local orig = UIErrorsFrame:GetScript("OnEvent")
  if not orig then return end
  NH.installed = true
  -- The game's own handler stays untouched: Hush takes the error event off the frame and hands on, from its own
  -- frame, every error that is not hidden. (Replacing the handler would make the whole frame the add-on's.)
  UIErrorsFrame:UnregisterEvent("UI_ERROR_MESSAGE")
  local relay = CreateFrame("Frame")
  relay:RegisterEvent("UI_ERROR_MESSAGE")
  relay:SetScript("OnEvent", function(_, event, a, b, ...)
    local msg = (type(a) == "string") and a or b    -- 1.12-style (message) or (messageType, message)
    NH.last = msg
    -- fails open: if the filter itself errors, the message shows as usual
    local ok, hide = pcall(NH.ShouldHide, msg)
    if ok and hide then
      NH.counts[msg] = (NH.counts[msg] or 0) + 1
      return
    end
    return orig(UIErrorsFrame, event, a, b, ...)
  end)
end

-- ---------- error voice (the game's own setting, shown here so it's easy to find) ----------
local VOICE = "Sound_EnableErrorSpeech"
local function GetCV(n) if C_CVar and C_CVar.GetCVar then return C_CVar.GetCVar(n) end return GetCVar and GetCVar(n) end
local function SetCV(n, v) if C_CVar and C_CVar.SetCVar then return C_CVar.SetCVar(n, v) end if SetCVar then SetCVar(n, v) end end
function NH.VoiceMuted() return GetCV(VOICE) == "0" end
function NH.SetVoiceMuted(on) SetCV(VOICE, on and "0" or "1") end

-- ---------- options page ----------
local panel = CreateFrame("Frame")
panel.name = "Neutze's Hush"
local checks = {}

local function Refresh()
  for _, cb in ipairs(checks) do
    if cb.entry then cb:SetChecked(NH.IsHidden(cb.entry))
    elseif cb.extra then cb:SetChecked(DB().extra[cb.extra] and true or false)
    elseif cb.getter then cb:SetChecked(cb.getter()) end
    if cb.entry or cb.extra then
      if DB().enabled then cb:Enable() else cb:Disable() end
    end
  end
end

local function Label(cb, text)
  local t = cb.Text or cb.text or _G[(cb.GetName and cb:GetName() or "") .. "Text"]
  if not t and cb.CreateFontString then t = cb:CreateFontString(nil, "ARTWORK", "GameFontHighlight"); t:SetPoint("LEFT", cb, "RIGHT", 2, 0) end
  if t then t:SetText(text) end
end

local function Check(parent, anchor, x, y, text, onClick, tip)
  local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
  cb:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", x, y)
  Label(cb, text)
  cb:SetScript("OnClick", function(self) onClick(self:GetChecked() and true or false); Refresh() end)
  cb.tooltipText = tip
  checks[#checks + 1] = cb
  return cb
end

local function Build(self)
  local scroll = CreateFrame("ScrollFrame", nil, self, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", 0, -4)
  scroll:SetPoint("BOTTOMRIGHT", -28, 4)
  local c = CreateFrame("Frame", nil, scroll)
  c:SetSize(600, 1)
  scroll:SetScrollChild(c)

  local title = c:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
  title:SetPoint("TOPLEFT", 16, -12)
  title:SetText("Neutze's Hush")
  local sub = c:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
  sub:SetWidth(570); sub:SetJustifyH("LEFT")
  sub:SetText(L["Ticked messages are hidden, and stay silent too. Errors that aren't listed always show. Type /hush last right after an error to hide (or show) exactly that one."])

  local master = Check(c, sub, -2, -10, L["Hide the ticked error messages"], function(on) DB().enabled = on end)
  master.getter = function() return DB().enabled end
  local voice = Check(c, master, 0, -2, L["Mute the error voice for every error (game setting \"Error speech\")"],
                      function(on) NH.SetVoiceMuted(on) end,
                      L["Hidden errors are always silent. This also silences the ones that still show."])
  voice.getter = NH.VoiceMuted

  local anchor = voice
  local h = 120
  for _, e in ipairs(NH.LIST) do
    if e.group then
      local g = c:CreateFontString(nil, "ARTWORK", "GameFontNormal")
      g:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", anchor == voice and 2 or (anchor.isHeader and 0 or -18), -12)
      g:SetText(L[e.group])
      g.isHeader = true
      anchor = g; h = h + 26
    elseif e.key then
      local cb = Check(c, anchor, anchor.isHeader and 18 or 0, anchor.isHeader and -2 or 4, NH.Text(e),
                       function(on) NH.SetHidden(e, on) end)
      cb.entry = e
      anchor = cb; h = h + 26
    end
  end

  -- errors you hid by hand with /hush last
  local extraHeader = c:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  extraHeader:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", anchor.isHeader and 0 or -18, -12)
  extraHeader:SetText(L["Hidden with /hush last"])
  extraHeader.isHeader = true
  panel.extraHeader, panel.content, panel.baseHeight = extraHeader, c, h + 30
  panel.extraChecks = {}
end

local function BuildExtras()
  local c, anchor = panel.content, panel.extraHeader
  for _, cb in ipairs(panel.extraChecks) do cb:Hide() end
  local list = {}
  for msg in pairs(DB().extra) do list[#list + 1] = msg end
  table.sort(list)
  local n = 0
  for i, msg in ipairs(list) do
    local cb = panel.extraChecks[i]
    if not cb then
      cb = Check(c, anchor, 0, 0, "", function(on) DB().extra[cb.extra] = on or nil; NH.Rebuild() end)
      panel.extraChecks[i] = cb
    end
    cb:ClearAllPoints()
    cb:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", i == 1 and 18 or 0, i == 1 and -2 or 4)
    Label(cb, msg); cb.extra = msg; cb:Show()
    anchor = cb; n = i
  end
  if not panel.none then
    panel.none = c:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    panel.none:SetPoint("TOPLEFT", panel.extraHeader, "BOTTOMLEFT", 18, -6)
    panel.none:SetText(L["None yet."])
  end
  if n == 0 then panel.none:Show() else panel.none:Hide() end
  c:SetHeight(panel.baseHeight + math.max(1, n) * 26 + 40)
end

panel:SetScript("OnShow", function(self)
  if not self.built then self.built = true; Build(self) end
  BuildExtras(); Refresh()
end)

-- options page under Neutze's (Options > AddOns > Neutze's > Neutze's Hush)
local OpenPanel = NeutzePantry.AddSubPage(panel)

-- ---------- /hush ----------
SLASH_NEUTZEHUSH1 = "/hush"
SLASH_NEUTZEHUSH2 = "/nh"
SlashCmdList.NEUTZEHUSH = function(msg)
  local word = (msg or ""):lower():match("^%s*(%S*)")
  local d = DB()
  if word == "on" or word == "off" then
    d.enabled = (word == "on")
    print(PREFIX .. (d.enabled and L["hiding the ticked error messages."] or L["off: every error message shows."]))
  elseif word == "last" then
    local m = NH.last
    if not m then print(PREFIX .. L["no error message yet this session."]); return end
    for _, e in ipairs(NH.LIST) do
      if e.key and Norm(NH.Text(e)) == Norm(m) then
        NH.SetHidden(e, not NH.IsHidden(e))
        print(PREFIX .. (NH.IsHidden(e) and L["\"%s\" is now hidden."] or L["\"%s\" is now shown."]):format(m))
        return
      end
    end
    d.extra[m] = (not d.extra[m]) or nil
    NH.Rebuild()
    print(PREFIX .. (d.extra[m] and L["\"%s\" is now hidden."] or L["\"%s\" is now shown."]):format(m))
  elseif word == "stats" then
    local any = false
    for m, n in pairs(NH.counts) do print(string.format("  %dx  %s", n, m)); any = true end
    print(PREFIX .. (any and L["hidden this session (above)."] or L["nothing hidden yet this session."]))
  elseif word == "reset" then
    d.hide, d.extra = {}, {}
    NH.Rebuild()
    print(PREFIX .. L["back to the default list."])
  elseif word == "help" or word == "?" then
    print(PREFIX .. L["/hush (options)  /hush on|off  /hush last (hide or show the last error)  /hush stats  /hush reset"])
  else
    OpenPanel()
  end
end

-- ---------- start ----------
local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function() DB(); NH.Rebuild(); Install() end)
