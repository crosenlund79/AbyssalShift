Abyssal Shift - Operation 002 "A Purpose Beneath" + Poly Haven assets
======================================================================

Portable Windows x64 build: extract the folder anywhere and run
AbyssalShift.exe. No installation needed. Click into the window to
capture the mouse. The world is built after New Shift / Continue behind
a loading screen.

Main menu: New Shift (choose the site: A Hachijo shelf 100 m, B Myojin
Knoll caldera 1,500 m, C Izu-Ogasawara Trench rim 6,000 m), Continue (the
single autosave; one save is one site and one career), Graphics (Low /
Medium / High, remembered separately from the save), Quit. The operating
manual (in tabs) is in the menu and in the binder on the ROV desk.
Saves from Operation 001 continue (they are migrated on load).

Controls (F1 shows them in game; the manual's Controls tab has them all)
  WASD move, Shift brisk walk, mouse look
  E      interact / sit / stand up
  F      handheld torch
  Tab    systems overview          J  research journal
  M      rig schematic (where everything is)
  Q      document an organism or a survey feature (observation deck seat,
         ROV camera, diving)
  H      biosignature overlay (observation deck seat, shutters open)
  X      watch an arriving transport (when offered); Esc / Space skips
  Z      silent running
  L B N  floodlights / blackout test / interior lights
  C      exterior inspection camera
  Inspection panels: 1 / 2 select, S service, O order, I install, E close
  Comms console (control room): 1-4 pages (assignments, store, cargo,
         ledger), W / S select, Enter accept, X abandon, O order,
         L lease a loaner ROV, R call topside
  Logistics panel (wet porch): L load cargo, D dispatch the transport
  ROV (launch panel on the wet porch, pilot station in the control room):
         WASD, Space / Ctrl, mouse, F lights, G manipulator, V gas sampler,
         Q document, R recover, + / - zoom, E leave
  Diving (diver hatch on the wet porch, 100 m site only): WASD where you
         look, Space / Ctrl, F suit lamp, G sample at a marked stake (two
         per dive), Q document, E at the hatch to lock in
  F3     performance overlay       F12 screenshot (saved to
         %APPDATA%\Godot\app_userdata\Abyssal Shift\screenshots)
  Esc    pause menu

Settings: operation.cfg next to AbyssalShift.exe holds the tuning values
(time ratio, ROV and tether, overlay, EMMA cooldowns, wildlife, prices
and payouts, transport timetable). Edit it and restart the game. Delete it
to return to the built-in defaults.

EMMA, the rig's assistant, speaks with her recorded voice and every line
is also subtitled. Recordings dropped into custom/audio/emma/ (e.g.
EMMA_System_Offline.ogg or .wav) replace hers after a restart.

Graphics: Forward+ (Vulkan, falling back to Direct3D 12, then OpenGL).
If the game struggles, choose Graphics: Low in the main menu.

custom/ : drop your own sounds here to replace the packaged ones without
rebuilding, e.g. custom/audio/foley/step.ogg or step_1.ogg ... step_12.ogg
(OGG Vorbis, WAV or MP3), or custom/graphics/ui/menu_backdrop.png for the
menu picture. Restart the game to apply.

Source commit {COMMIT}

Art credits: models and textures from Poly Haven (polyhaven.com), CC0
public domain. List: assets/polyhaven/CATALOGUE.md in the source.
