class_name ManualText
extends RefCounted
## The onboard operating manual (main menu, pause menu and the binder on the
## ROV desk). Describes only what is implemented.

const TEXT := """[font_size=26][b]MRV-1 HALDANE  ·  OPERATING MANUAL[/b][/font_size]
Mobile deep-sea research rig  ·  one operator  ·  rated to 6,000 m

[b]1  CONTROLS[/b]
WASD move  ·  mouse look  ·  Shift brisk walk  ·  E interact / sit / stand
F torch (diving: suit lamp)  ·  Tab systems overview  ·  J research journal
Q document an organism (seated at the dome, ROV camera, diving)
H biosignature overlay (seated at the dome; also the switch beside the seat)
Z silent running  ·  L exterior floodlights  ·  N interior lights  ·  B blackout test
C exterior inspection camera (WASD, Space / Ctrl, R lamp, C return)
F1 key help  ·  F12 screenshot  ·  Esc pause menu

[b]2  THE SHIFT[/b]
Shift time runs ten times faster than real time (one real minute is ten minutes on board). The wall clock and the consoles show shift time. Servicing and installing parts take time: the shift skips ahead while you work. The shift is saved automatically every minute and whenever you service, order or install; Continue in the main menu resumes it. A new shift overwrites the saved one.

[b]3  RESEARCH SITES[/b]
A  Continental shelf, 100 m: daylight from above, cold-water coral, fish schools. Supplemental power from a floating solar platform at the surface. Personal diving is possible here only.
B  Deep ocean, 1,500 m: no light but the rig's. Glass sponges, bamboo coral, grenadiers. Geothermal power from a seabed heat exchanger.
C  Abyssal plain, 5,940 m: a manganese-nodule plain; to starboard the edge of a trench falls away below the rig's 6,000 m rating, within reach of the ROV. Geothermal power.

[b]4  POWER[/b]
Primary bus: the rig's own power (32 kW). Lost only in the blackout test; the emergency reserves carry the essentials meanwhile.
Supplemental power: the solar platform (100 m) or the seabed heat exchanger on its thermal feed tether (1,500 m and 6,000 m). EMMA's advanced functions and the recharge of the biosignature overlay need it. It is lost when the source or its tether fails, or when disconnected.
Playtest switch: the supplemental power panel on the systems console ([D]) disconnects and restores the supply.

[b]5  WEAR AND TEAR[/b]
Every tracked item has two indicators.
Wear: routine deterioration while the item operates. Servicing restores it completely. At 100 % wear the item fails and stays out of service until serviced. Moderate and high wear are warnings: nothing fails at random.
Tear: long-term degradation. It never causes a breakdown and never prevents a full service, but a worn item accumulates wear faster. Only a replacement part resets it.
Replacement parts are ordered from the inspection panels and arrive after the delivery window shown (free of charge for now). Install the part from the same panel: both indicators reset.
Tracked: heat exchanger or solar platform, the external power tether, the ROV, the ROV tether and winch, the CO2 scrubber. A failed scrubber lets cabin CO2 rise; the conventional alarm sounds at 5,000 ppm.
Inspection panels: systems console (supplemental power), wet porch (ROV and winch), engineering (CO2 scrubber). Keys in a panel: [1] / [2] select, [S] service, [O] order, [I] install, [E] close. The overview (Tab) lists everything; [T] there lets six hours pass (playtest).

[b]6  ROV TETHYS[/b]
Work-class ROV, rated to 6,500 m, on a 150 m tether from the winch over the moon pool. Pilot it from the ROV pilot station in the control room (the right-hand joystick): the winch lowers it through the moon pool and the full-screen camera takes over. The winch control in the wet porch launches or recalls it without the camera; the desk's left joystick switches its lights.
W / S forward and back  ·  A / D sideways  ·  mouse turns the vehicle and tilts the camera  ·  Space / Ctrl up and down  ·  Shift faster
F lights (off / low / high)  ·  mouse wheel or + / - zoom  ·  G manipulator: take a sample in front of the arm (basket of four)  ·  Q document an organism
R return along the tether and recover (samples are logged on recovery)  ·  E leave the pilot view (the ROV holds station)
The tether: every few seconds the rig checks whether the tether lies over rock. Those points can snag it, and descending after passing them builds up obstruction risk. Back up over the snag points to clear them. Rising risk brings warnings, then tether damage; at the limit the tether parts and the ROV is lost. Hard contact with the seabed wears the ROV. A failed ROV stops; recover it with R. A lost ROV is replaced through a delivery (order it on the ROV panel).
The tether's length (150 m) limits the range whatever the depth rating.

[b]7  DIVING (100 m SITE ONLY)[/b]
Use the diver hatch in the wet porch (suiting up and locking out take a quarter of an hour). Swim with WASD in the direction you look, Space / Ctrl up and down, Shift faster. F suit lamp, Q document an organism. Stay within 60 m of the hatch; return to it and press E to come back inside. Below 300 m the hatch stays sealed.

[b]8  RESEARCH JOURNAL[/b]
Frame an organism and press Q: a photograph is taken and the organism is entered in the journal with its scientific notes (first sighting, method, depth). Samples brought back by the ROV are recorded with the journal. J opens the journal: [W] / [S] browse, [J] / [Esc] close. Photographs are saved as PNG files with the save.

[b]9  BIOSIGNATURE OVERLAY[/b]
The observation dome's glass carries a holographic sensor-fusion overlay that marks living organisms in thermal-like colours. It works only through the dome glass and only while seated there: H, or the switch beside the seat. It runs on its own reserve: about 90 seconds of operation, recharged from supplemental power (about five minutes from empty).

[b]10  SILENT RUNNING[/b]
Floodlights off, interior on red night lighting, machinery throttled down. Over the following minutes animals come closer to the dome and are less wary of the ROV; ending silent running brings the floodlights back. Z or the switch on the systems console.

[b]11  EMMA[/b]
EMMA (Environmental Monitoring and Maintenance Assistant) reports equipment condition, power, deliveries, hazards, the ROV, diving and research, with a subtitle for every announcement. Warnings interrupt routine information, and she does not repeat herself. She needs supplemental power; without it a low-power circuit repeats "AI assistant offline" every five minutes. Conventional alarms work without her.
"""
