class_name ManualText
extends RefCounted
## The onboard operating manual (main menu, pause menu and the binder on the
## ROV desk), one tab per topic. Describes only what is implemented. The
## menu adds the rig schematic as a further tab.

const TITLE := "MRV-1 HALDANE  ·  OPERATING MANUAL"
const SUBTITLE := "Mobile deep-sea research rig  ·  one operator  ·  rated to 6,000 m  ·  Izu-Ogasawara survey area"

const TABS := [
	["Controls", """[b]ON BOARD[/b]
WASD move  ·  mouse look  ·  Shift brisk walk  ·  E interact / sit / stand
F torch  ·  Tab systems overview  ·  J research journal  ·  M rig schematic
Q document an organism or a survey feature (seated on the observation deck, ROV camera, diving)
H biosignature overlay (seated on the observation deck, shutters open)
X watch an arriving transport (when offered)  ·  Esc / Space skip the view
Z silent running  ·  L exterior floodlights  ·  N interior lights  ·  B blackout test
C exterior inspection camera (WASD, Space / Ctrl, R lamp, C return)
F1 key help  ·  F3 performance overlay  ·  F12 screenshot  ·  Esc pause menu

[b]INSPECTION PANELS[/b]
[1] / [2] select an item  ·  [S] service  ·  [O] order a replacement  ·  [I] install a delivered part  ·  [E] or [Esc] close

[b]ROV PILOT VIEW[/b]
W / S forward and back  ·  A / D sideways  ·  mouse turns the vehicle and tilts the camera  ·  Space / Ctrl up and down  ·  Shift faster
F lights  ·  mouse wheel or + / - zoom  ·  G manipulator  ·  V gas sampler  ·  Q document  ·  R recover  ·  E leave the pilot view

[b]COMMS CONSOLE AND LOGISTICS PANEL[/b]
[1]-[4] page  ·  [W] / [S] select  ·  [Enter] accept an assignment  ·  [X] abandon it  ·  [O] order a part  ·  [L] lease a loaner ROV (ROV lost)  ·  [R] call topside
Logistics panel (wet porch): [L] load everything aboard  ·  [D] dispatch the transport now

[b]DIVING[/b]
WASD swim where you look  ·  Space / Ctrl up and down  ·  Shift faster  ·  F suit lamp  ·  G take a sample at a marked stake  ·  Q document  ·  E at the hatch to lock in

[b]KEYBOARD-ONLY TEST MODE[/b] (Settings; for playtesting without a reliable mouse)
Arrow keys look / steer the ROV and tilt its camera (hold for smooth turning; speed in Settings)  ·  every other key as above; the mouse is never captured
While the journal or comms console is open the arrow keys select, as before  ·  + / - zoom the ROV camera
Menus and settings: Tab / Shift+Tab or the arrow keys move, Enter or Space activates, Left / Right adjust a slider, Esc goes back or pauses  ·  Manual: Q / E change page, Up / Down scroll
"""],
	["Shift & sites", """[b]THE SHIFT[/b]
Shift time runs ten times faster than real time (one real minute is ten minutes on board). Clocks on board and topside keep Japan Standard Time (JST). Servicing and installing parts take time: the shift skips ahead while you work. The shift is saved automatically every minute and whenever you service, order or install; Continue in the main menu resumes it. A new shift overwrites the saved one.

[b]RESEARCH SITES[/b]
The rig works the Izu-Ogasawara (Izu-Bonin) arc south of Tokyo for an international research consortium; topside support runs from the operations office.
A  Hachijo shelf, 100 m: daylight from above, red coral, fish schools; a cold seep south-west of the rig (bacterial mats, carbonate crust, a gas bubble stream, barite) with sampling stakes S1-S4 within diving range. Supplemental power from a floating solar platform at the surface. Personal diving is possible here only.
B  Myojin Knoll caldera, 1,500 m: no light but the rig's. Glass sponges, bamboo coral, grenadiers; a hydrothermal vent field to starboard (sulfide chimneys, a barite mound, stakes V1-V3) and a cobalt-rich crust outcrop on the mound to port (V4). Geothermal power from a seabed heat exchanger.
C  Abyssal plain, 5,940 m: a manganese-nodule plain (survey plot N1); to starboard the edge of the Izu-Ogasawara Trench falls away below the rig's 6,000 m rating, with a weak seep near the edge (T1) and crust on the terrace below it (T2), within reach of the ROV. Geothermal power.
Every site has two monitoring stations, M1 and M2 (yellow tripods), and something rare for the curious. One saved shift is one site and one career.
"""],
	["Power", """[b]PRIMARY BUS[/b]
The rig's own power (32 kW). Lost only in the blackout test (main breaker on the systems console, B); the emergency reserves carry the essentials meanwhile.

[b]SUPPLEMENTAL POWER[/b]
The solar platform (100 m) or the seabed heat exchanger on its thermal feed tether (1,500 m and 6,000 m). EMMA's advanced functions and the recharge of the biosignature overlay need it. It is lost when the source or its tether fails, or when disconnected.

[b]SUPPLEMENTAL POWER BREAKER  ·  補助電源[/b]
A large yellow breaker handle on the engineering bulkhead, beside switchboard DB-1 / DB-2 (see the rig schematic, M). Press E on the handle: it disconnects the supply, and again restores it. The handle position and the lamp above it show the state. The systems console still shows the supply's condition and servicing panel.
"""],
	["Maintenance", """[b]WEAR AND TEAR[/b]
Every tracked item has two indicators.
Wear: routine deterioration while the item operates. Servicing restores it completely. At 100 % wear the item fails and stays out of service until serviced. Moderate and high wear are warnings: nothing fails at random.
Tear: long-term degradation. It never causes a breakdown and never prevents a full service, but a worn item accumulates wear faster. Only a replacement part resets it.

[b]INSPECTION CARDS[/b]
Each card shows the item's condition bars, a risk level, the recommended action, the time a service or installation takes, and the replacement's price and the transport it travels with. Servicing is free; parts are paid from the funds, ordered from the card or the comms console store, and installed from the card once the transport has delivered them (crates in the wet porch): both indicators reset.
Tracked: heat exchanger or solar platform, the external power tether, the ROV, the ROV tether and winch, the CO2 scrubber. A failed scrubber lets cabin CO2 rise; the conventional alarm sounds at 5,000 ppm.
Inspection panels: systems console (supplemental power), wet porch (ROV and winch), engineering (CO2 scrubber). The overview (Tab) lists everything; [T] there lets six hours pass (playtest).
"""],
	["ROV", """[b]ROV TETHYS[/b]
Work-class ROV, rated to 6,500 m, on a 150 m tether from the winch over the moon pool. Pilot it from the ROV pilot station in the control room (the right-hand joystick): the winch lowers it through the moon pool and the full-screen camera takes over. The launch and recovery panel on the wet porch wall launches or recalls it without the camera; the desk's left joystick switches its lights.
G works the manipulator: it takes a sample in front of the arm into the basket (four places). R returns along the tether and recovers the vehicle; samples are logged on recovery. E leaves the pilot view (the ROV holds station).

[b]THE TETHER[/b]
Every few seconds the rig checks whether the tether lies over rock. Those points can snag it, and descending after passing them builds up obstruction risk. The pilot view shows each recorded snag point, the obstruction risk and the advice to back up over the snag points to clear them. Rising risk brings warnings, then tether damage; at the limit the tether parts and the ROV is lost. Hard contact with the seabed wears the ROV. A failed ROV stops; recover it with R. A lost ROV is replaced by buying a new one (60,000 cr) or, if the funds do not reach, by leasing a free loaner ([L] on the ROV card or in the store): slower, dimmer lights, a two-sample basket and no zoom, and 30 % of every payout goes to the lease until you buy a new ROV. The loaner still does every assignment.
V works the gas sampler (two bottles): hold the nozzle within two metres of a seep's bubble stream or a vent orifice.
The tether's length (150 m) limits the range whatever the depth rating.
"""],
	["Diving & research", """[b]DIVING (100 m SITE ONLY)[/b]
Use the diver hatch in the wet porch (suiting up and locking out take a quarter of an hour). Stay within 60 m of the hatch; return to it and press E to come back inside. Below 300 m the hatch stays sealed. A diver carries up to two samples per dive, taken by hand (G) at the marked sampling stakes.

[b]OBSERVATION DECK[/b]
The observation seat sits in the bow extension, behind a small isolation lock with two interlocked hatches: one opens only when the other is shut. Exterior clamshell shutters protect the viewport and open when you step onto the deck; they close shortly after you leave. Without main power they stay where they are. The viewport structure is pressure-compensated; the deck itself is at one atmosphere like the rest of the rig.

[b]RESEARCH JOURNAL[/b]
Frame an organism and press Q: a photograph is taken and the organism is entered in the journal with its scientific notes (first sighting, method, depth). Framing a geological feature records it for the survey assignments. Samples brought back by the ROV or a diver are recorded with the journal. J opens the journal: [W] / [S] browse, [J] / [Esc] close. Photographs are saved as PNG files with the save.

[b]BIOSIGNATURE OVERLAY[/b]
The observation viewport's glass carries a holographic sensor-fusion overlay that marks living organisms in thermal-like colours. It works only through the viewport, with the shutters open, while seated on the deck: H, or the switch beside the seat. It runs on its own reserve: about 90 seconds of operation, recharged from supplemental power (about five minutes from empty).

[b]SILENT RUNNING[/b]
Floodlights off, interior on red night lighting, machinery throttled down. Over the following minutes animals come closer to the dome and are less wary of the ROV; ending silent running brings the floodlights back. Z or the switch on the systems console.
"""],
	["Funds & assignments", """[b]FUNDS[/b]
The survey season starts with 40,000 credits. Parts, a new ROV and nothing else are paid from them; there is no banking and no debt. The balance never goes below zero: when the funds do not cover a CO2 scrubber, the supplier advances it and the cost is taken from the next earnings. The comms console's ledger lists every income and expense.

[b]ASSIGNMENTS (COMMS CONSOLE)[/b]
The science teams offer research assignments: photo surveys, sample recovery, geological surveys, mineral recovery, gas sampling, environmental monitoring and special investigations. Two or three are on offer at a time and two can be active. There are no deadlines and abandoning one costs nothing. Routine surveys (photo census, station readings) can be repeated at half the reward.
Digital results (photographs, readings) are paid as soon as an assignment is complete. Recovered items are paid when they ship topside with the transport: their value (nodule 400 cr; sulfide or crust 1,500-3,000; crystals 4,000-8,000; a rare find about 15,000) plus the reward of the assignment they belong to. The first photograph of each catalogued species earns a small contribution; rare wildlife is a bonus, never a requirement.
"""],
	["Transport", """[b]SUPPLY TRANSPORT TS-3[/b]
An autonomous cargo shuttle comes down from the support ship about every two days and docks at module bay 4 on the starboard quarter for about two hours. Topside announces it and EMMA confirms. Orders join the next sailing (unless placed within the last hour before it docks).
On arrival the inbound parts are unloaded as crates in the wet porch. Load the samples and finds aboard at the logistics panel in the wet porch ([L]); the shuttle leaves at the end of its window, or at once with [D]. Payment arrives when it departs.
When it is announced and you are free, X shows the arrival from outside (Esc or Space to skip). It never interrupts servicing, diving or ROV work; after a long job the shuttle waits a little before it leaves.
"""],
	["EMMA", """[b]EMMA[/b]
EMMA (Environmental Monitoring and Maintenance Assistant) reports equipment condition, power, deliveries, hazards, the ROV, diving and research. Every announcement is also shown as a subtitle with the speaker's name; EMMA's and topside's lines are stacked and never replace each other. Warnings interrupt routine information, and she does not repeat herself. She needs supplemental power; without it a low-power circuit repeats "AI assistant offline" every five minutes. Conventional alarms work without her.

[b]TOPSIDE[/b]
Topside (the operations office) calls on the radio and announces the transports. The office's own conversation can be heard faintly behind the transmissions.
"""],
]
