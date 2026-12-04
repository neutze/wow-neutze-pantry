-- Neutze's Cursor Fix: brings the mouse cursor back when it is stuck or has vanished. It switches mouselook on and
-- straight off again one frame later, which makes the game take the mouse back (the well-known "cursorfix" macro).
--  * Key Bindings > AddOns > Neutze's Cursor Fix > "Fix cursor": no key is set, pick your own.
--  * By itself after every loading screen and every cinematic (each on by default).
--  * Watch: when the game is turning the camera with the mouse but no mouse button is held (the cursor is stuck),
--    it lets go by itself after a moment (on by default; /cursor watch to switch).
--  * /cursor: fix it now.
local _, ns = ...
local L = ns.L
local PREFIX = "|cff66ccffNeutze's Cursor Fix|r: "

BINDING_HEADER_NEUTZECURSOR = "Neutze's Cursor Fix"
BINDING_NAME_NEUTZECURSOR_FIX = L["Fix cursor"]

local DEFAULTS = {
  auto = true,        -- fix after every loading screen
  cinematic = true,   -- fix after a cinematic or movie ends
  watch = false,      -- let go of a stuck mouselook (camera turning with no button held)
  watchDelay = 1.0,   -- seconds a stuck mouselook may last before the watch lets go
  tell = false,       -- say in chat when the watch had to fix the cursor
  heldLimit = 20,     -- seconds of camera turning with a button that looks held before the watch lets go (0 = never).
                      -- Switching away from the game while a button is down can leave the game believing it is still
                      -- held; then the cursor stays stuck and only /cursor or a reload frees it (reported 2026-12-04).
}

local function DB()
  NeutzeCursorDB = NeutzeCursorDB or {}
  local db = NeutzeCursorDB
  for k, v in pairs(DEFAULTS) do if db[k] == nil then db[k] = v end end
  return db
end

local function AnyButtonDown()
  return IsMouseButtonDown and IsMouseButtonDown() and true or false
end

-- The fix itself. "auto" is a fix nobody asked for at that moment: it waits while a mouse button is held, so it never
-- ends a camera turn you are doing. A fix you ask for (/cursor or the key) always runs: when the cursor is stuck the
-- game can still believe a button is held, and that must not block it.
function NeutzeCursor_Fix(auto)
  if auto and AnyButtonDown() then return end
  if not auto and NeutzeCursorDB then
    -- What the stuck state looked like when you fixed it by hand: tells whether the watch could have seen it.
    NeutzeCursorDB.lastFix = { when = date("%Y-%m-%d %H:%M"),
      mouselook = (IsMouselooking and IsMouselooking()) and true or false, button = AnyButtonDown() }
  end
  if IsMouselooking and IsMouselooking() then
    MouselookStop()
    return
  end
  MouselookStart()
  C_Timer.After(0, function() MouselookStop() end)
end

-- No clean-up of old macros or key bindings here: the one-time clean-up of the old "cursorfix" macro ran on one
-- account only, and an add-on others install must never delete their macros or unbind their keys.

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("CINEMATIC_STOP")
pcall(ev.RegisterEvent, ev, "STOP_MOVIE")
ev:SetScript("OnEvent", function(_, event)
  local db = DB()
  if event == "PLAYER_LOGIN" then
    db.seen = nil   -- 0.0.x kept a list of character names here; a public add-on stores none
  elseif event == "PLAYER_ENTERING_WORLD" then
    if db.auto then C_Timer.After(0.5, function() NeutzeCursor_Fix(true) end) end
  elseif db.cinematic then
    C_Timer.After(0.5, function() NeutzeCursor_Fix(true) end)
  end
end)

-- The watch: mouselook on with no mouse button held is the stuck cursor (the camera follows the mouse and the pointer is
-- gone). After watchDelay seconds of that it lets go. Checked five times a second, nothing else.
local stuckSince, heldSince, elapsed = nil, nil, 0
ev:SetScript("OnUpdate", function(_, dt)
  elapsed = elapsed + dt
  if elapsed < 0.2 then return end
  elapsed = 0
  local db = NeutzeCursorDB
  if not (db and db.watch) or not IsMouselooking then stuckSince, heldSince = nil, nil; return end
  local limit = tonumber(db.heldLimit) or 0
  if IsMouselooking() and AnyButtonDown() and limit > 0 then
    local now = GetTime()
    heldSince = heldSince or now
    if now - heldSince >= limit then
      heldSince = nil
      MouselookStop()
      if db.tell then print(PREFIX .. L["the cursor was stuck; fixed it."]) end
    end
  else
    heldSince = nil
  end
  if IsMouselooking() and not AnyButtonDown() then
    local now = GetTime()
    if not stuckSince then
      stuckSince = now
    elseif now - stuckSince >= (tonumber(db.watchDelay) or 1) then
      stuckSince = nil
      MouselookStop()
      if db.tell then print(PREFIX .. L["the cursor was stuck; fixed it."]) end
    end
  else
    stuckSince = nil
  end
end)

-- A page below "Neutze's" in the options when Neutze's Core is installed (Cursor Fix itself does not need it).
local OpenPanel
if NeutzePantry and NeutzePantry.AddSubPage then
  local panel = CreateFrame("Frame")
  panel.name = "Neutze's Cursor Fix"
  panel:SetScript("OnShow", function(self)
    if self.made then return end
    self.made = true
    local t = self:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    t:SetPoint("TOPLEFT", 16, -16); t:SetText("Neutze's Cursor Fix")
    local s = self:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    s:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -8); s:SetWidth(560); s:SetJustifyH("LEFT")
    s:SetText(L["Brings a stuck or vanished mouse cursor back. Type /cursor, or set a key in Key Bindings > AddOns > Neutze's Cursor Fix (no key is set for you)."])
    local anchor = s
    local function Check(key, text)
      local cb = CreateFrame("CheckButton", nil, self, "UICheckButtonTemplate")
      cb:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", anchor == s and -2 or 0, -8)
      local label = cb.Text or cb.text
      if label and label.SetText then label:SetText(text) end
      cb:SetChecked(DB()[key])
      cb:SetScript("OnClick", function(b) DB()[key] = b:GetChecked() and true or false end)
      anchor = cb
    end
    Check("auto", L["Fix the cursor by itself after every loading screen"])
    Check("cinematic", L["Fix the cursor by itself after a cinematic or movie"])
    Check("watch", L["Watch for a stuck cursor (camera turning with no mouse button held) and let go by itself"])
    Check("tell", L["Say in chat when the watch fixed the cursor"])
  end)
  OpenPanel = NeutzePantry.AddSubPage(panel)
end

local function OnOff(v) return v and L["on"] or L["off"] end

SLASH_NEUTZECURSOR1 = "/cursor"
SlashCmdList.NEUTZECURSOR = function(msg)
  msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  local d = DB()
  local cmd, arg = msg:match("^(%S+)%s*(.-)$")
  if cmd == "auto" or cmd == "cinematic" or cmd == "watch" or cmd == "tell" then
    d[cmd] = not d[cmd]
    print(PREFIX .. L["%s %s."]:format(cmd, OnOff(d[cmd])))
  elseif cmd == "held" and tonumber(arg) then
    d.heldLimit = math.max(0, math.min(600, tonumber(arg)))
    print(PREFIX .. (d.heldLimit > 0 and L["a camera turn with a button held lets go after %s s."]:format(d.heldLimit)
      or L["a camera turn with a button held is never ended by the watch."]))
  elseif cmd == "delay" and tonumber(arg) then
    d.watchDelay = math.max(0.2, math.min(10, tonumber(arg)))
    print(PREFIX .. L["the watch lets go after %s s."]:format(d.watchDelay))
  elseif cmd == "options" and OpenPanel then
    OpenPanel()
  elseif cmd == "status" or cmd == "help" then
    print(PREFIX .. L["/cursor fixes the cursor now. Switches: /cursor auto (after loading screens, %s), /cursor cinematic (%s), /cursor watch (stuck-cursor watch, %s, lets go after %s s; /cursor delay <s>), /cursor tell (%s). Key: Key Bindings > AddOns > Neutze's Cursor Fix."]:format(
      OnOff(d.auto), OnOff(d.cinematic), OnOff(d.watch), d.watchDelay, OnOff(d.tell)))
  else
    NeutzeCursor_Fix(false)
  end
end

-- ---------- setup window (asked once per account; Core's BF.RegisterSetup) ----------
local BFs = NeutzePantry
if BFs and BFs.RegisterSetup then
  BFs.RegisterSetup({
    key = "cursor", order = 31, title = L["Neutze's Cursor Fix"],
    intro = L["Cursor Fix frees a cursor stuck in camera turning: by itself after loading screens, and with /cursor or its key. It can also watch for a stuck cursor all the time."],
    build = function(ui)
      local d = DB()
      local watch = ui:Check(L["Watch for a stuck cursor (camera turning with no mouse button held) and let go by itself"], d.watch)
      local tell = ui:Check(L["Say in chat when the watch fixed the cursor"], d.tell)
      return function() return { watch = watch(), tell = tell() } end
    end,
    apply = function(v)
      local d = DB()
      if v.watch ~= nil then d.watch = v.watch end
      if v.tell ~= nil then d.tell = v.tell end
    end,
  })
end
