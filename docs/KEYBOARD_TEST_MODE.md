# Keyboard-only test mode

A development and playtesting utility for sessions where the mouse cannot be captured reliably (for
example Shadow PC in a browser). Turn it on in **Settings → Keyboard-only test mode**; it is saved in
`user://settings.cfg` and stays on until switched off. The standard (mouse) controls are unchanged
when it is off.

While it is on, the mouse is never captured or needed: no cursor capture, no mouse look, no click
required. Mouse look is the only mouse-dependent input the game has; every other action was already on
the keyboard, so all existing bindings are kept.

## Gameplay

| Key | Action |
|---|---|
| **Arrow keys** | Look (walking, seated at the dome, diving, inspection camera); in the ROV pilot view Left / Right turn the vehicle and Up / Down tilt its camera. Hold for smooth, continuous turning that ramps in and out. Speed: **Settings → Keyboard look speed** (20–360 °/s, default 110). Invert Y applies. |
| WASD | Move / swim / drive, as before (Space / Ctrl up and down, Shift faster) |
| E | Interact, sit / stand, leave the ROV pilot view (as before) |
| F | Torch; ROV lights; suit lamp (as before) |
| Q | Document an organism or feature (as before) |
| + / − | ROV camera zoom (replaces the mouse wheel) |
| Tab, J, M, H, Z, X, C, L, N, B, G, V, R, 1–4, F1, F3, F12 | Unchanged — see the manual's Controls tab |
| Esc | Close the open panel, or open the pause menu |

There are no primary / secondary mouse-button actions in this game, so F and Q keep their existing
roles (torch / lights and document). While the journal or the comms console is open the arrow keys
select entries there (as before), and look is paused.

## Menus, settings and the manual

| Key | Action |
|---|---|
| Tab / Shift+Tab, or Up / Down | Move between buttons and settings (the first item has focus when a menu opens) |
| Enter or Space | Activate a button, toggle a checkbox, open a drop-down (arrows choose, Enter confirms) |
| Left / Right | Adjust the focused slider |
| Esc | Back: settings → menu, manual → menu, site choice → main menu; in the pause menu, resume |
| Q / E | Manual: previous / next page; Up / Down, Page Up / Page Down scroll the page |
