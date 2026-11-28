-- Neutze's Cursor Fix: brings the mouse cursor back when it is stuck or has vanished. It switches mouselook on and
-- straight off again one frame later, which makes the game take the mouse back (the "cursorfix" macro, Johannes).
--  * Key Bindings > AddOns > Neutze's Cursor Fix > "Fix cursor": no key is set, pick your own.
--  * By itself after every loading screen (on by default; /cursor auto to switch).
--  * /cursor: fix it now.
local PREFIX = "|cff66ccffNeutze's Cursor Fix|r: "

BINDING_HEADER_NEUTZECURSOR = "Neutze's Cursor Fix"
BINDING_NAME_NEUTZECURSOR_FIX = "Fix cursor"

local function DB()
  NeutzeCursorDB = NeutzeCursorDB or {}
  if NeutzeCursorDB.auto == nil then NeutzeCursorDB.auto = true end
  return NeutzeCursorDB
end

-- Not while a mouse button is held: that would end the camera turn you are doing.
function NeutzeCursor_Fix()
  if IsMouseButtonDown and IsMouseButtonDown() then return end
  MouselookStart()
  C_Timer.After(0, function() MouselookStop() end)
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:SetScript("OnEvent", function()
  if DB().auto then C_Timer.After(0.5, NeutzeCursor_Fix) end
end)

SLASH_NEUTZECURSOR1 = "/cursor"
SlashCmdList.NEUTZECURSOR = function(msg)
  msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if msg == "auto" then
    local d = DB(); d.auto = not d.auto
    print(PREFIX .. "fix after loading screens " .. (d.auto and "on" or "off") .. ".")
  elseif msg == "help" then
    print(PREFIX .. "/cursor fixes the cursor now; /cursor auto switches the fix after loading screens ("
      .. (DB().auto and "on" or "off") .. "). Key: Key Bindings > AddOns > Neutze's Cursor Fix.")
  else
    NeutzeCursor_Fix()
  end
end
