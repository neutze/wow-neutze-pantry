-- Translations. Every text the player sees is looked up here by its English wording; a language without an entry
-- shows the English text. To add a language, copy the deDE block, change the locale code and translate the right side.
local _, ns = ...
local L = setmetatable({}, { __index = function(_, k) return k end })
ns.L = L

local locale = GetLocale()
if locale == "deDE" then
  L["Fix cursor"] = "Mauszeiger reparieren"
  L["the cursor was stuck; fixed it."] = "der Mauszeiger hing fest; repariert."
  L["Brings a stuck or vanished mouse cursor back. Type /cursor, or set a key in Key Bindings > AddOns > Neutze's Cursor Fix (no key is set for you)."] =
    "Holt einen festhängenden oder verschwundenen Mauszeiger zurück. Tippe /cursor oder lege eine Taste fest unter Tastaturbelegung > AddOns > Neutze's Cursor Fix (es ist keine Taste vorbelegt)."
  L["Fix the cursor by itself after every loading screen"] = "Mauszeiger nach jedem Ladebildschirm von selbst reparieren"
  L["Fix the cursor by itself after a cinematic or movie"] = "Mauszeiger nach einer Zwischensequenz oder einem Film von selbst reparieren"
  L["Watch for a stuck cursor (camera turning with no mouse button held) and let go by itself"] =
    "Auf einen festhängenden Mauszeiger achten (Kamera dreht sich ohne gedrückte Maustaste) und ihn von selbst lösen"
  L["Say in chat when the watch fixed the cursor"] = "Im Chat melden, wenn die Überwachung den Mauszeiger repariert hat"
  L["on"] = "an"
  L["off"] = "aus"
  L["%s %s."] = "%s %s."
  L["the watch lets go after %s s."] = "die Überwachung löst nach %s s."
  L["a camera turn with a button held lets go after %s s."] = "eine Kameradrehung mit gedrückter Taste wird nach %s s gelöst."
  L["a camera turn with a button held is never ended by the watch."] = "eine Kameradrehung mit gedrückter Taste wird von der Überwachung nie beendet."
  L["/cursor fixes the cursor now. Switches: /cursor auto (after loading screens, %s), /cursor cinematic (%s), /cursor watch (stuck-cursor watch, %s, lets go after %s s; /cursor delay <s>), /cursor tell (%s). Key: Key Bindings > AddOns > Neutze's Cursor Fix."] =
    "/cursor repariert den Mauszeiger sofort. Schalter: /cursor auto (nach Ladebildschirmen, %s), /cursor cinematic (%s), /cursor watch (Überwachung, %s, löst nach %s s; /cursor delay <s>), /cursor tell (%s). Taste: Tastaturbelegung > AddOns > Neutze's Cursor Fix."
end
