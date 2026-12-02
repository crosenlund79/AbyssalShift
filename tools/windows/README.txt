Abyssal Shift - Visual Prototype 002 "Into the Depths"
======================================================

Portable Windows x64 build: extract the folder anywhere and run
AbyssalShift.exe. No installation needed. Click into the window to
capture the mouse. The world is generated at start-up: allow a few
seconds of black screen.

Controls
  WASD move, Shift brisk walk, mouse look
  E      interact / sit beneath the observation dome / stand up
  F      handheld torch
  L      exterior floodlights on / off
  B      blackout demonstration (again to restore power early)
  N      interior lights: normal / night / off
  1 2 3  depth: continental shelf 100 m / deep ocean 1,500 m /
         Challenger Deep 10,935 m  (also the selector on the nav console)
  C      exterior inspection camera (WASD, Space / Ctrl up / down,
         Shift fast, R camera lamp, C to return)
  F1     key help    F12 screenshot (saved to %APPDATA%\Godot\app_userdata\Abyssal Shift\screenshots)
  Esc    release the mouse

Graphics: Forward+ (Vulkan, falling back to Direct3D 12, then OpenGL).
Volumetric lighting and many live displays are used throughout; a recent
dedicated GPU is recommended.

custom/ : drop your own sounds here to replace the packaged ones without
rebuilding, e.g. custom/audio/foley/step.ogg or step_1.ogg ... step_12.ogg
(OGG Vorbis, WAV or MP3). Restart the game to apply.

Source commit {COMMIT}
