# EMMA vocabulary — prerecorded fragments

EMMA, the rig's assistant, speaks only by stitching these fragments together
through event templates (`src/game/emma.gd`, the source of truth for the
texts). There is no runtime speech synthesis and no runtime ElevenLabs
dependency: the recordings ship inside the exported game.

**Status (Operation 002): all 127 fragments recorded** — voice "Abyssal -
EMMA - AI Assistant" (`UjqjRAN1EAFliLpcoNOB`), model `eleven_multilingual_v2`,
one take each, 3,695 characters (approved ceiling for EMMA: 8,000 credits).

- Packaged files: `assets/audio/emma/template_EMMA_<Category>_<Name>.ogg`
  (mono, 44.1 kHz Vorbis, silence trimmed, -18 LUFS, -2 dBTP ceiling, a
  faint machine colour: high-pass plus one 5 ms reflection).
- Raw takes: `assets/audio/emma_source/*.mp3` (ignored by Godot, not exported),
  kept so the processing can be redone without new generation.
- Tools: `tools/emma/generate.py` (requests only fragments that have no take
  yet, so reruns cost nothing) and `tools/emma/process.py` (trim, colour,
  loudness, speech plausibility check). Export the fragment table from
  `Emma.FRAGMENTS` to JSON first.
- Override: drop `custom/audio/emma/EMMA_<Category>_<Name>.ogg|wav` next to
  the exported game (or in the project's `custom/`); it wins after a restart.
  A fragment without any recording falls back to its subtitle.
- Priorities: 3 critical (always spoken, interrupts), 2 warning (interrupts
  routine lines), 1 information, 0 routine (cooldown, dropped when stale).
- Changing a text means a new take of that fragment: delete its raw take,
  rerun both tools.

### System

| Fragment | Text |
|---|---|
| `EMMA_System_Offline` | AI assistant offline. |
| `EMMA_System_LowPower` | Supplemental power lost. I am switching to the low-power circuit. |
| `EMMA_System_Restored` | Supplemental power restored. All my functions are available. |
| `EMMA_System_ReservesOnly` | Primary power lost. Essential systems are on the emergency reserves. |
| `EMMA_System_PrimaryRestored` | Primary power restored. |

### Greeting

| Fragment | Text |
|---|---|
| `EMMA_Greeting_Morning` | Good morning. |
| `EMMA_Greeting_Afternoon` | Good afternoon. |
| `EMMA_Greeting_Evening` | Good evening. |
| `EMMA_Greeting_ShiftStart` | A new research shift begins. |
| `EMMA_Greeting_ShiftResume` | Welcome back. Resuming your shift. |
| `EMMA_Greeting_AllNominal` | All systems nominal. |
| `EMMA_Greeting_CheckOverview` | Some equipment needs attention. The systems overview has the details. |

### Site

| Fragment | Text |
|---|---|
| `EMMA_Site_Shelf` | We are on the Hachijo shelf, one hundred metres down. |
| `EMMA_Site_Deep` | We are at fifteen hundred metres, in the Myojin Knoll caldera. |
| `EMMA_Site_Abyssal` | We are on the abyssal plain at the rim of the Izu-Ogasawara Trench, close to six thousand metres. |

### Equipment

| Fragment | Text |
|---|---|
| `EMMA_Equipment_HeatExchanger` | The heat exchanger |
| `EMMA_Equipment_SolarPlatform` | The solar platform |
| `EMMA_Equipment_ThermalTether` | The thermal feed tether |
| `EMMA_Equipment_SolarUmbilical` | The solar umbilical |
| `EMMA_Equipment_Rov` | The ROV |
| `EMMA_Equipment_RovTether` | The ROV tether |
| `EMMA_Equipment_Scrubber` | The CO2 scrubber |

### Condition

| Fragment | Text |
|---|---|
| `EMMA_Condition_WearModerate` | is showing moderate wear. |
| `EMMA_Condition_WearHigh` | is heavily worn. Service it soon. |
| `EMMA_Condition_Failed` | has failed. |
| `EMMA_Condition_ServiceRequired` | Service is required. |
| `EMMA_Condition_Serviced` | has been serviced. |
| `EMMA_Condition_Installed` | The replacement part is installed. |
| `EMMA_Condition_ReplaceSoon` | is near the end of its service life. I recommend a replacement. |

### Delivery

| Fragment | Text |
|---|---|
| `EMMA_Delivery_Ordered` | Replacement ordered. It travels with the next transport. |
| `EMMA_Delivery_Expected` | Delivery is expected in |
| `EMMA_Delivery_Today` | less than a day. |
| `EMMA_Delivery_OneDay` | one day. |
| `EMMA_Delivery_TwoDays` | two days. |
| `EMMA_Delivery_ThreeDays` | three days. |
| `EMMA_Delivery_FourDays` | four days. |
| `EMMA_Delivery_SeveralDays` | several days. |
| `EMMA_Delivery_Arrived` | A replacement has arrived and is ready to install. |
| `EMMA_Delivery_AlreadyOrdered` | A replacement is already on its way. |

### LifeSupport

| Fragment | Text |
|---|---|
| `EMMA_LifeSupport_Co2Rising` | Cabin carbon dioxide is rising. |
| `EMMA_LifeSupport_Co2Danger` | Carbon dioxide is at a dangerous level. |
| `EMMA_LifeSupport_CheckScrubber` | Check the scrubber. |
| `EMMA_LifeSupport_Co2Normal` | Carbon dioxide is back to normal. |

### Rov

| Fragment | Text |
|---|---|
| `EMMA_Rov_Launching` | Launching the ROV. |
| `EMMA_Rov_InWater` | The ROV is in the water. |
| `EMMA_Rov_Returning` | The ROV is returning along its tether. |
| `EMMA_Rov_WinchHauling` | The winch is hauling it in. |
| `EMMA_Rov_AtMoonPool` | The ROV is at the moon pool. |
| `EMMA_Rov_Secured` | The ROV is secured on its cradle. |
| `EMMA_Rov_ContactSeabed` | Contact. The ROV struck the bottom. |
| `EMMA_Rov_ContactRig` | Contact. The ROV touched the rig. |
| `EMMA_Rov_DepthLimit` | The ROV is at its depth rating. |
| `EMMA_Rov_TetherLimit` | The tether is fully paid out. |
| `EMMA_Rov_Lost` | The tether has parted. We have lost the ROV. |
| `EMMA_Rov_SignalLost` | Signal lost. |
| `EMMA_Rov_SampleSecured` | Sample secured. |
| `EMMA_Rov_BasketFull` | The sample basket is full. |
| `EMMA_Rov_SamplesLogged` | Samples logged. |
| `EMMA_Rov_Fault` | The ROV has a fault. Recall it with the winch. |
| `EMMA_Rov_NoVehicle` | There is no vehicle on the cradle. |
| `EMMA_Rov_Replaced` | The replacement ROV is ready. |
| `EMMA_Rov_LoanerReady` | The loaner ROV is ready. It is slower, and its basket takes two samples. |

### Tether

| Fragment | Text |
|---|---|
| `EMMA_Tether_Snag` | The tether is lying over rock. |
| `EMMA_Tether_Obstructed` | Tether obstruction. |
| `EMMA_Tether_Advice` | Climb, or back up over the snag. |
| `EMMA_Tether_Damaged` | The tether is damaged. |
| `EMMA_Tether_FreeItNow` | Free it now. |
| `EMMA_Tether_Cleared` | Snag cleared. |
| `EMMA_Tether_Clear` | The tether is running clear. |

### Research

| Fragment | Text |
|---|---|
| `EMMA_Research_NewEntry` | New journal entry. |
| `EMMA_Research_Again` | Another sighting recorded. |
| `EMMA_Research_PhotoSaved` | Photograph saved to the journal. |
| `EMMA_Research_FeatureRecorded` | Feature photographed for the survey. |
| `EMMA_Research_StationReading` | Station reading logged. |
| `EMMA_Research_GasSample` | Gas sample bottled. |
| `EMMA_Research_RareFind` | That is a rare find. |

### Species

| Fragment | Text |
|---|---|
| `EMMA_Species_Herring` | Japanese jack mackerel. |
| `EMMA_Species_Saithe` | Japanese amberjack. |
| `EMMA_Species_Cod` | Red tilefish. |
| `EMMA_Species_ThornbackRay` | Red stingray. |
| `EMMA_Species_LionsMane` | Nozaki's jellyfish. |
| `EMMA_Species_Lophelia` | Japanese red coral. |
| `EMMA_Species_Minke` | Bryde's whale. |
| `EMMA_Species_Grenadier` | Pacific grenadier. |
| `EMMA_Species_Atolla` | Atolla jellyfish. |
| `EMMA_Species_Sixgill` | Bluntnose sixgill shark. |
| `EMMA_Species_GlassSponge` | Glass sponge. |
| `EMMA_Species_BambooCoral` | Bamboo coral. |
| `EMMA_Species_Amphipod` | Giant scavenging amphipod. |
| `EMMA_Species_Snailfish` | Izu-Ogasawara snailfish. |
| `EMMA_Species_SeaPig` | Sea pig. |
| `EMMA_Species_Xenophyophore` | Xenophyophore. |

### Overlay

| Fragment | Text |
|---|---|
| `EMMA_Overlay_Online` | Biosignature overlay online. |
| `EMMA_Overlay_Offline` | Overlay off. |
| `EMMA_Overlay_Low` | Overlay reserve low. |
| `EMMA_Overlay_Depleted` | Overlay reserve depleted. Recharging. |
| `EMMA_Overlay_NoCharge` | The overlay cannot recharge without supplemental power. |
| `EMMA_Overlay_Charged` | Overlay reserve fully charged. |
| `EMMA_Overlay_ShuttersClosed` | The overlay needs the shutters open. Go forward to the observation deck. |

### Silent

| Fragment | Text |
|---|---|
| `EMMA_Silent_On` | Silent running. Floodlights off, machinery throttled down. |
| `EMMA_Silent_Off` | Silent running ended. |

### Dive

| Fragment | Text |
|---|---|
| `EMMA_Dive_Start` | Diver lock flooded. Stay within sixty metres of the hatch. |
| `EMMA_Dive_Range` | You are at the limit of your dive range. Turn back. |
| `EMMA_Dive_End` | Welcome back aboard. |
| `EMMA_Dive_Sealed` | The diver hatch stays sealed at this depth. |
| `EMMA_Dive_SampleBagged` | Sample bagged. |
| `EMMA_Dive_BagFull` | Your sample bag is full. |

### Wildlife

| Fragment | Text |
|---|---|
| `EMMA_Wildlife_LargeContact` | Large biological contact. |
| `EMMA_Wildlife_Whale` | A whale is passing the rig. |
| `EMMA_Wildlife_Shark` | A large shark is close to the bow. |

### Economy

| Fragment | Text |
|---|---|
| `EMMA_Economy_FundsLow` | Our funds do not cover that order. |
| `EMMA_Economy_Advance` | The supplier advances it against future earnings. |
| `EMMA_Economy_PaymentReceived` | Payment received. |
| `EMMA_Economy_NewRovOrdered` | A new ROV is on order. |
| `EMMA_Economy_LoanerOrdered` | A loaner ROV is on its way. It is free, but part of every payout goes to the lease. |
| `EMMA_Economy_LeaseEnded` | The loaner lease has ended. |

### Assign

| Fragment | Text |
|---|---|
| `EMMA_Assign_Accepted` | Assignment accepted. |
| `EMMA_Assign_Progress` | Objective recorded. |
| `EMMA_Assign_Complete` | Assignment complete. |
| `EMMA_Assign_PaidOnShipment` | Payment follows when the samples ship. |

### Transport

| Fragment | Text |
|---|---|
| `EMMA_Transport_Inbound` | Transport inbound. It docks at module bay four in about thirty minutes. |
| `EMMA_Transport_Docked` | The transport has docked at bay four. |
| `EMMA_Transport_CratesUnloaded` | Crates are unloaded in the wet porch. |
| `EMMA_Transport_LoadCargo` | Load outbound cargo at the logistics panel. |
| `EMMA_Transport_Departed` | The transport has left. |

### Word

| Fragment | Text |
|---|---|
| `EMMA_Word_Warning` | Warning. |
| `EMMA_Word_Caution` | Caution. |
