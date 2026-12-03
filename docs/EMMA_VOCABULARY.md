# EMMA vocabulary — prerecorded fragments (Operation 001)

EMMA, the rig's assistant, speaks only by stitching these fragments together
through event templates (`src/game/emma.gd`). There is no runtime speech
synthesis and no runtime ElevenLabs dependency.

**Status: no audio has been generated.** Recording these fragments needs the
owner's separate explicit approval of the ElevenLabs production budget
(ceiling 8,000 credits, voice "Abyssal - EMMA - AI Assistant",
`UjqjRAN1EAFliLpcoNOB`). Until then every line is shown as a subtitle
("EMMA: …") for its reading time, and the 5-minute offline reminder stays a
spoken line in the queue (subtitle only while its fragment is missing).

- 103 fragments, 2,740 characters in total: about **2,740 credits per take**
  (≈ 1 credit per character); two takes of everything ≈ 5,500.
- File names: `EMMA_<Category>_<Name>.wav`. The resolver looks for
  `custom/audio/emma/<name>.ogg|wav` (user override, next to the exported
  game), then `assets/audio/emma/<name>.wav` / `template_<name>.ogg`.
  Drop recordings there; no code change is needed.
- Priorities: 3 critical (always spoken, interrupts), 2 warning
  (interrupts routine lines), 1 routine (cooldown, dropped when stale).

### System

| File | Text |
|---|---|
| `EMMA_System_Offline.wav` | AI assistant offline. |
| `EMMA_System_LowPower.wav` | Supplemental power lost. I am switching to the low-power circuit. |
| `EMMA_System_Restored.wav` | Supplemental power restored. All my functions are available. |
| `EMMA_System_ReservesOnly.wav` | Primary power lost. Essential systems are on the emergency reserves. |
| `EMMA_System_PrimaryRestored.wav` | Primary power restored. |

### Greeting

| File | Text |
|---|---|
| `EMMA_Greeting_Morning.wav` | Good morning. |
| `EMMA_Greeting_Afternoon.wav` | Good afternoon. |
| `EMMA_Greeting_Evening.wav` | Good evening. |
| `EMMA_Greeting_ShiftStart.wav` | A new research shift begins. |
| `EMMA_Greeting_ShiftResume.wav` | Welcome back. Resuming your shift. |
| `EMMA_Greeting_AllNominal.wav` | All systems nominal. |
| `EMMA_Greeting_CheckOverview.wav` | Some equipment needs attention. The systems overview has the details. |

### Site

| File | Text |
|---|---|
| `EMMA_Site_Shelf.wav` | We are on the continental shelf, one hundred metres down. |
| `EMMA_Site_Deep.wav` | We are at fifteen hundred metres. |
| `EMMA_Site_Abyssal.wav` | We are on the abyssal plain, close to six thousand metres. |

### Equipment

| File | Text |
|---|---|
| `EMMA_Equipment_HeatExchanger.wav` | The heat exchanger |
| `EMMA_Equipment_SolarPlatform.wav` | The solar platform |
| `EMMA_Equipment_ThermalTether.wav` | The thermal feed tether |
| `EMMA_Equipment_SolarUmbilical.wav` | The solar umbilical |
| `EMMA_Equipment_Rov.wav` | The ROV |
| `EMMA_Equipment_RovTether.wav` | The ROV tether |
| `EMMA_Equipment_Scrubber.wav` | The CO2 scrubber |

### Condition

| File | Text |
|---|---|
| `EMMA_Condition_WearModerate.wav` | is showing moderate wear. |
| `EMMA_Condition_WearHigh.wav` | is heavily worn. Service it soon. |
| `EMMA_Condition_Failed.wav` | has failed. |
| `EMMA_Condition_ServiceRequired.wav` | Service is required. |
| `EMMA_Condition_Serviced.wav` | has been serviced. |
| `EMMA_Condition_Installed.wav` | The replacement part is installed. |
| `EMMA_Condition_ReplaceSoon.wav` | is near the end of its service life. I recommend a replacement. |

### Delivery

| File | Text |
|---|---|
| `EMMA_Delivery_Ordered.wav` | Replacement ordered. |
| `EMMA_Delivery_Expected.wav` | Delivery is expected in |
| `EMMA_Delivery_OneDay.wav` | one day. |
| `EMMA_Delivery_TwoDays.wav` | two days. |
| `EMMA_Delivery_ThreeDays.wav` | three days. |
| `EMMA_Delivery_FourDays.wav` | four days. |
| `EMMA_Delivery_SeveralDays.wav` | several days. |
| `EMMA_Delivery_Arrived.wav` | A replacement has arrived and is ready to install. |
| `EMMA_Delivery_AlreadyOrdered.wav` | A replacement is already on its way. |

### LifeSupport

| File | Text |
|---|---|
| `EMMA_LifeSupport_Co2Rising.wav` | Cabin carbon dioxide is rising. |
| `EMMA_LifeSupport_Co2Danger.wav` | Carbon dioxide is at a dangerous level. |
| `EMMA_LifeSupport_CheckScrubber.wav` | Check the scrubber. |
| `EMMA_LifeSupport_Co2Normal.wav` | Carbon dioxide is back to normal. |

### Rov

| File | Text |
|---|---|
| `EMMA_Rov_Launching.wav` | Launching the ROV. |
| `EMMA_Rov_InWater.wav` | The ROV is in the water. |
| `EMMA_Rov_Returning.wav` | The ROV is returning along its tether. |
| `EMMA_Rov_WinchHauling.wav` | The winch is hauling it in. |
| `EMMA_Rov_AtMoonPool.wav` | The ROV is at the moon pool. |
| `EMMA_Rov_Secured.wav` | The ROV is secured on its cradle. |
| `EMMA_Rov_ContactSeabed.wav` | Contact. The ROV struck the bottom. |
| `EMMA_Rov_ContactRig.wav` | Contact. The ROV touched the rig. |
| `EMMA_Rov_DepthLimit.wav` | The ROV is at its depth rating. |
| `EMMA_Rov_TetherLimit.wav` | The tether is fully paid out. |
| `EMMA_Rov_Lost.wav` | The tether has parted. We have lost the ROV. |
| `EMMA_Rov_SignalLost.wav` | Signal lost. |
| `EMMA_Rov_SampleSecured.wav` | Sample secured. |
| `EMMA_Rov_BasketFull.wav` | The sample basket is full. |
| `EMMA_Rov_SamplesLogged.wav` | Samples logged. |
| `EMMA_Rov_Fault.wav` | The ROV has a fault. Recall it with the winch. |
| `EMMA_Rov_NoVehicle.wav` | There is no vehicle on the cradle. |
| `EMMA_Rov_Replaced.wav` | The replacement ROV is ready. |

### Tether

| File | Text |
|---|---|
| `EMMA_Tether_Snag.wav` | The tether is lying over rock. |
| `EMMA_Tether_Obstructed.wav` | Tether obstruction. |
| `EMMA_Tether_Advice.wav` | Climb, or back up over the snag. |
| `EMMA_Tether_Damaged.wav` | The tether is damaged. |
| `EMMA_Tether_FreeItNow.wav` | Free it now. |
| `EMMA_Tether_Cleared.wav` | Snag cleared. |
| `EMMA_Tether_Clear.wav` | The tether is running clear. |

### Research

| File | Text |
|---|---|
| `EMMA_Research_NewEntry.wav` | New journal entry. |
| `EMMA_Research_Again.wav` | Another sighting recorded. |
| `EMMA_Research_PhotoSaved.wav` | Photograph saved to the journal. |

### Species

| File | Text |
|---|---|
| `EMMA_Species_Herring.wav` | Atlantic herring. |
| `EMMA_Species_Saithe.wav` | Saithe. |
| `EMMA_Species_Cod.wav` | Atlantic cod. |
| `EMMA_Species_ThornbackRay.wav` | Thornback ray. |
| `EMMA_Species_LionsMane.wav` | Lion's mane jellyfish. |
| `EMMA_Species_Lophelia.wav` | Lophelia reef coral. |
| `EMMA_Species_Minke.wav` | Minke whale. |
| `EMMA_Species_Grenadier.wav` | Roundnose grenadier. |
| `EMMA_Species_Atolla.wav` | Atolla jellyfish. |
| `EMMA_Species_Sixgill.wav` | Bluntnose sixgill shark. |
| `EMMA_Species_GlassSponge.wav` | Glass sponge. |
| `EMMA_Species_BambooCoral.wav` | Bamboo coral. |
| `EMMA_Species_Amphipod.wav` | Giant scavenging amphipod. |
| `EMMA_Species_Snailfish.wav` | Abyssal snailfish. |
| `EMMA_Species_SeaPig.wav` | Sea pig. |
| `EMMA_Species_Xenophyophore.wav` | Xenophyophore. |

### Overlay

| File | Text |
|---|---|
| `EMMA_Overlay_Online.wav` | Biosignature overlay online. |
| `EMMA_Overlay_Offline.wav` | Overlay off. |
| `EMMA_Overlay_Low.wav` | Overlay reserve low. |
| `EMMA_Overlay_Depleted.wav` | Overlay reserve depleted. Recharging. |
| `EMMA_Overlay_NoCharge.wav` | The overlay cannot recharge without supplemental power. |
| `EMMA_Overlay_Charged.wav` | Overlay reserve fully charged. |

### Silent

| File | Text |
|---|---|
| `EMMA_Silent_On.wav` | Silent running. Floodlights off, machinery throttled down. |
| `EMMA_Silent_Off.wav` | Silent running ended. |

### Dive

| File | Text |
|---|---|
| `EMMA_Dive_Start.wav` | Diver lock flooded. Stay within sixty metres of the hatch. |
| `EMMA_Dive_Range.wav` | You are at the limit of your dive range. Turn back. |
| `EMMA_Dive_End.wav` | Welcome back aboard. |
| `EMMA_Dive_Sealed.wav` | The diver hatch stays sealed at this depth. |

### Wildlife

| File | Text |
|---|---|
| `EMMA_Wildlife_LargeContact.wav` | Large biological contact. |
| `EMMA_Wildlife_Whale.wav` | A whale is passing the rig. |
| `EMMA_Wildlife_Shark.wav` | A large shark is close to the bow. |

### Word

| File | Text |
|---|---|
| `EMMA_Word_Warning.wav` | Warning. |
| `EMMA_Word_Caution.wav` | Caution. |
