Abyssal Shift - Operation 001 "First Research Shift" + Poly Haven assets
======================================================================

Portable Windows x64 build: extract the folder anywhere and run
AbyssalShift.exe. No installation needed. Click into the window to
capture the mouse. The world is generated at start-up: allow a few
seconds of black screen.

Main menu: New Shift (choose the site: A 100 m shelf, B 1,500 m deep
ocean, C 6,000 m abyssal plain), Continue (the single autosave), Quit.
The operating manual is in the menu and in the binder on the ROV desk.

Controls (F1 shows them in game)
  WASD move, Shift brisk walk, mouse look
  E      interact / sit at the bow viewport / stand up
  F      handheld torch
  Tab    systems overview (T there: wait 6 hours)
  J      research journal (W / S browse)
  Q      document an organism (from the dome seat, the ROV camera or diving)
  H      biosignature overlay (seated at the dome)
  Z      silent running
  L B N  floodlights / blackout test / interior lights
  C      exterior inspection camera
  Inspection panels: 1 / 2 select, S service, O order, I install,
         D (power panel) playtest disconnect of supplemental power
  ROV (pilot station in the control room): WASD, Space / Ctrl, mouse,
         F lights, G manipulator, Q document, R recall, + / - zoom, E leave
  Diving (diver hatch on the wet porch, 100 m site only): WASD where you
         look, Space / Ctrl, F suit lamp, Q document, E at the hatch to lock in
  F12    screenshot (saved to %APPDATA%\Godot\app_userdata\Abyssal Shift\screenshots)
  Esc    pause menu

Settings: operation.cfg next to AbyssalShift.exe holds the tuning values
(time ratio, ROV and tether, overlay, EMMA cooldowns, wildlife density /
encounters / activity per site). Edit it and restart the game. Delete it
to return to the built-in defaults.

EMMA, the rig's assistant, speaks in subtitles in this build: her voice
recordings have not been produced yet. Recordings dropped into
custom/audio/emma/ (e.g. EMMA_System_Offline.wav) are used automatically.

Graphics: Forward+ (Vulkan, falling back to Direct3D 12, then OpenGL).
Volumetric lighting and many live displays are used throughout; a recent
dedicated GPU is recommended.

custom/ : drop your own sounds here to replace the packaged ones without
rebuilding, e.g. custom/audio/foley/step.ogg or step_1.ogg ... step_12.ogg
(OGG Vorbis, WAV or MP3). Restart the game to apply.

Source commit {COMMIT}

Art credits: models and textures from Poly Haven (polyhaven.com), CC0
public domain. List: assets/polyhaven/CATALOGUE.md in the source.
