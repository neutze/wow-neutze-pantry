# Neutze's Cursor Fix

Brings the mouse cursor back when it is stuck or has vanished, the way the well-known "cursorfix" macro does:
mouselook on, and off again one frame later.

- **Key Bindings > AddOns > Neutze's Cursor Fix > Fix cursor**: no key is set; pick your own.
- **After every loading screen** it runs by itself. `/cursor auto` switches that off and on.
- **After a cinematic or movie** it runs by itself too. `/cursor cinematic` switches that.
- **Stuck-cursor watch** (off by default, since it would also stop a key you hold for mouselook): when the camera keeps turning with the mouse for a second while no mouse button is held, it lets go by itself. `/cursor watch` switches it, `/cursor delay <seconds>` sets the wait, `/cursor tell` adds a chat line each time. If you switch away from the game while a mouse button is down, the game can go on believing the button is held; with the watch on, such a camera turn lets go after 20 seconds (`/cursor held <seconds>`, `0` switches it off).
- `/cursor` fixes it right now, even when the game still thinks a mouse button is held. `/cursor status` shows every switch.

Works on its own; it needs no other Neutze add-on. With Neutze's Core installed its switches also sit on an options page under Neutze's (`/cursor options`).

Part of the Neutze add-ons for WoW Forever. They all come in one download, [Neutze's Pantry](https://github.com/neutze/wow-neutze-pantry) on CurseForge; switch off the ones you don't want in the AddOns list.

## Feedback and wishes

Feedback and wishes are welcome. Leave a comment on the Neutze's Pantry page on CurseForge or open an issue on GitHub. I read every one, and they decide what goes into the next version.
