# Playtest Register — Abyssal Shift

Cumulative, version-controlled record of owner playtests. Test IDs are permanent. New builds **append** tests and **reopen** affected cases; earlier results and owner observations stay in the history.

## Rules

- **Owner acceptance** (the *Owner* column) is recorded only from the owner's own reports. Claude never marks a gameplay test as passed on the owner's behalf.
- **Technical verification** (the *Tech* column) is Claude's automated or headless evidence: smoke checks, logic checks, screenshots. It is not acceptance.
- **Unknown** means "not tested or not observed". It is not a defect.
- Statuses:
  - Passed
  - Passed (tentative)
  - Refinement
  - Failed
  - Unknown
  - **Open** (new, awaiting the owner)
  - **Reopened** (affected by a later operation; awaiting the owner again)
- Smoke sections referenced below: `logic` (headless logic checks), `a1`, `deck`, `perf`, `ops`; run with `godot --path . -- --smoke=<section>`.

## Build history

| Build | Commit | Owner playtest |
|---|---|---|
| O001 "First Research Shift" | `ae5513e` (merged to `main`) | 2026-12-03: 37 cases — 21 Passed, 3 Refinement, 5 Failed, 8 Unknown |
| O002 "A Purpose Beneath" | see the O002 delivery report | pending |

---

## 01 — First impressions & rig

| ID | Test | O001 | Owner (current) | Tech (O002) | Notes |
|---|---|---|---|---|---|
| 1.1 | Main menu | Passed | **Reopened** | a1: menu static backdrop, loading screen | O001: "Main menu works; remove live game background." O002 OBS-001: static backdrop, world built behind a loading screen. |
| 1.2 | Observation compartment | Refinement | **Reopened** | deck: interlock, shutters, overlay gating | O001: "Double-airlocked observation deck with retractable exterior protection." O002 A3: observation deck. See 9.x. |
| 1.3 | Operating manual | Refinement | **Reopened** | a1: tabs | O001: "Manual needs tabs." O002 OBS-003. |
| 1.4 | Console chair position | Refinement | **Reopened** | a1: screenshot | O001: "Move office chair closer to console." O002 OBS-004. |
| 1.5 | Wet Porch floor flicker | Passed | Passed | — | O001: "Wet Porch floor flickering fixed." |

## 02 — Power, wear & tear

| ID | Test | O001 | Owner (current) | Tech (O002) | Notes |
|---|---|---|---|---|---|
| 2.1 | Wear & tear mechanics and interface | Passed | **Reopened** (interface only) | a1: inspection cards | O001: "Mechanics clear; interface needs graphical refinement." O002 OBS-005: graphical inspection cards; mechanics unchanged. |
| 2.2 | Maintenance and game-time advance | Passed | Passed | logic | O001: "work perfectly." |
| 2.3 | Replacement ordering and delivery windows | Passed | **Reopened** | logic, ops | O001: "work." O002 replaces fixed delivery windows with the transport timetable (orders cost credits and arrive by transport). |
| 2.4 | Supplemental power disconnect | Failed | **Reopened** | a1: breaker, schematic | O001: "Owner could not locate supplemental power disconnect controls." O002 OBS-006: labelled breaker in engineering, rig schematic (key M). |
| 2.5 | Supplemental power restoration | Failed | **Reopened** | a1: breaker | O001: "Owner could not locate supplemental power restoration controls." Same breaker. |
| 2.6 | Solar platform and geothermal installations | Passed | Passed | — | O001: "appear correct." |

## 03 — Personal diving

| ID | Test | O001 | Owner (current) | Tech (O002) | Notes |
|---|---|---|---|---|---|
| 3.1 | Exit the rig at 100 m | Passed | Passed | — | |
| 3.2 | Movement, controls and visibility | Passed | Passed | — | |
| 3.3 | Observe and photograph marine life | Passed | Passed | — | O002 renamed species to the Izu-Ogasawara region (see 15.2). |
| 3.4 | Return to the rig | Unknown | Unknown | ops: dive and return | O001: "Return to rig not tested." |
| 3.5 | Diving restricted at greater depths | Passed | Passed | — | |

## 04 — ROV operations

| ID | Test | O001 | Owner (current) | Tech (O002) | Notes |
|---|---|---|---|---|---|
| 4.1 | Launch and pilot | Passed | **Reopened** | a1: launch panel | O002 OBS-009: dedicated launch / recovery panel on the porch wall. |
| 4.2 | Movement, camera and lighting | Passed | Passed | — | |
| 4.3 | Physical sample collection | Unknown | Unknown | ops: claw and gas samples | O001: "not tested." O002 extends sampling (see 11.x). |
| 4.4 | Maximum tether range | Unknown | Unknown | logic | O001: "not tested." |
| 4.5 | Rocky terrain and tether consequences | Unknown | Unknown | logic | O001: "Passed rocky terrain without apparent tether consequences." O002 improves tether feedback only (see 14.x). |
| 4.6 | Tether snag | Unknown | Unknown | logic | O001: "No tether snag encountered." Snag frequency deliberately unchanged in O002. |
| 4.7 | Docking and recovery | Passed | **Reopened** | a1: launch panel | Recovery now uses the launch panel. |
| 4.8 | ROV loss and replacement | Unknown | Unknown | logic, ops | O001: "not encountered." O002: replacement costs credits; loaner ROV (see 10.x). |

## 05 — Observation & research

| ID | Test | O001 | Owner (current) | Tech (O002) | Notes |
|---|---|---|---|---|---|
| 5.1 | Biosignature overlay activation | Passed | **Reopened** | deck: overlay only with shutters open | The seat is now on the observation deck. |
| 5.2 | Shimmer and biological highlighting | Passed | Passed | — | |
| 5.3 | Preservation of darkness | Passed | Passed | — | |
| 5.4 | Overlay depletion and recharge | Unknown | Unknown | logic | O001: "not observed." |
| 5.5 | Silent running and wildlife reactions | Unknown | Unknown | — | O001: "not tested." |
| 5.6 | Photography and journal entries | Passed | Passed | ops | Journal species now regional (see 15.2). |
| 5.7 | Wildlife density and variety | Passed | Passed | — | |

## 06 — EMMA & persistence

| ID | Test | O001 | Owner (current) | Tech (O002) | Notes |
|---|---|---|---|---|---|
| 6.1 | Normal EMMA voice | Failed | **Reopened** | see 13.x | O001: "Normal EMMA voice apparently unavailable." Cause: no recorded fragments shipped in O001 (text subtitles only). O002 produces the recordings. |
| 6.2 | Assembled voice fragments play | Failed | **Reopened** | see 13.x | O001: "Assembled voice fragments did not play." Same cause. |
| 6.3 | Normal announcements heard | Failed | **Reopened** | see 13.x | O001: "Normal announcements not heard." |
| 6.4 | Spoken "AI assistant offline" reminder | Passed (tentative) | **Reopened** | logic | O001: "Offline announcement may have played; reconfirm." Reopened per the O002 commission. |
| 6.5 | Exit and Continue | Passed | **Reopened** | ops: save v2 | Save format v2; v1 saves migrate (see 15.4). |
| 6.6 | Journal, equipment and delivery persistence | Passed | **Reopened** | logic, ops | Deliveries now travel by transport (see 12.x). |

---

# O002 "A Purpose Beneath" — new tests

## 07 — Usability (A1)

| ID | Test | Owner | Tech | Notes |
|---|---|---|---|---|
| 7.1 | Rig schematic (key M, and from the manual) helps locate consoles, breaker, launch panel, comms console and logistics panel | Open | a1 | OBS-006 |
| 7.2 | Inspection cards: condition bars, risk level, recommendation, service actions, replacement price and transport ETA | Open | a1 | OBS-005 |
| 7.3 | Subtitle stack: EMMA and TOPSIDE lines are labelled, stack and do not overwrite each other | Open | a1 | OBS-010 |
| 7.4 | Japanese / English labels and JST clock read naturally | Open | — | Regional identity |

## 08 — Performance presets (A2)

| ID | Test | Owner | Tech | Notes |
|---|---|---|---|---|
| 8.1 | Low / Medium / High selectable from the main menu, applied immediately | Open | perf | OBS-008 |
| 8.2 | Preset persists across restarts (stored separately from the save) | Open | perf | |
| 8.3 | F3 overlay shows FPS and frame time | Open | perf | |
| 8.4 | Low runs acceptably on the owner's laptop; darkness and readability preserved at every preset | Open | — | Owner hardware only |

## 09 — Observation deck (A3)

| ID | Test | Owner | Tech | Notes |
|---|---|---|---|---|
| 9.1 | About 1.2 m bow extension with the seat and viewport | Open | deck | |
| 9.2 | Interlocked hatches: only one open at a time | Open | deck | |
| 9.3 | Shutters open when entering, close after leaving, with sound | Open | deck | |
| 9.4 | Shutters stay where they are in a blackout | Open | deck | |
| 9.5 | Biosignature overlay works only with the shutters open; EMMA explains otherwise | Open | deck | |

## 10 — Economy (C)

| ID | Test | Owner | Tech | Notes |
|---|---|---|---|---|
| 10.1 | Shift starts with 40,000 cr; funds shown in the overview, inspection cards and comms ledger | Open | logic, ops | |
| 10.2 | Spare parts and ROV tether cost credits; unaffordable orders are refused with an explanation | Open | logic | |
| 10.3 | CO2 scrubber cartridges are always obtainable (advance when funds are short; repaid from later earnings) | Open | logic | No deadlock |
| 10.4 | Lost ROV: buy a new one (60,000 cr) or lease a loaner (slower, dimmer, 2-sample basket, no zoom, 30% payout deduction) | Open | logic | |
| 10.5 | Lease ends when a new ROV is bought and installed | Open | logic | |
| 10.6 | Balance never goes negative; no banking or debt beyond the scrubber advance | Open | logic | |

## 11 — Assignments and geology (B)

| ID | Test | Owner | Tech | Notes |
|---|---|---|---|---|
| 11.1 | Comms console shows 2–3 offers; at most 2 active; accept and abandon without penalty | Open | logic, ops | |
| 11.2 | Photo / documentation survey completes from the deck seat, ROV camera or diving; rare wildlife adds a bonus | Open | logic, ops | |
| 11.3 | Routine surveys repeat at the reduced rate | Open | logic | |
| 11.4 | Geological features are recognised when photographed (seep at A, vent field at B, weak seep near the trench edge at C) | Open | ops | |
| 11.5 | Monitoring stations record a reading when the ROV or diver holds position nearby | Open | ops | |
| 11.6 | ROV gas sampler (V) at seeps and vents | Open | ops | |
| 11.7 | Diver collects up to 2 samples per dive at the marked stakes (G) at 100 m | Open | ops | |
| 11.8 | Material samples (sulfides, cobalt crust, nodules, barite / quartz) and the rare find per site | Open | ops | |
| 11.9 | Digital results pay on completion; physical results pay after shipment | Open | logic, ops | |
| 11.10 | Exploring feels rewarding (owner judgement) | Open | — | |

## 12 — Transport logistics (D)

| ID | Test | Owner | Tech | Notes |
|---|---|---|---|---|
| 12.1 | Topside announces the transport, then EMMA confirms | Open | logic, ops | About every 2 game days |
| 12.2 | Optional arrival cinematic (X when announced); Esc / Space skips it; never forced | Open | ops | |
| 12.3 | Shuttle docks at Module Bay 4 (starboard aft) and stays about 2 hours | Open | ops | |
| 12.4 | Delivered parts appear as crates in the wet porch | Open | ops | |
| 12.5 | Logistics panel in the wet porch: load cargo (L), dispatch early (D) | Open | ops | |
| 12.6 | Departure pays for shipped items and physical assignment results exactly once | Open | logic, ops | |
| 12.7 | A time skip (servicing, waiting) never makes a transport arrive and leave unseen; grace period after a skip | Open | logic | |
| 12.8 | Orders join the next transport; the ETA is shown when ordering | Open | logic | |

## 13 — EMMA audio (OBS-007)

| ID | Test | Owner | Tech | Notes |
|---|---|---|---|---|
| 13.1 | EMMA speaks normal announcements in the recorded voice | Open | logic | Reopens 6.1–6.3 |
| 13.2 | Voice character: youthful, female, slightly mechanical, restrained | Open | — | Owner judgement |
| 13.3 | Fragments join naturally (level and pacing) | Open | — | Owner judgement |
| 13.4 | Not too chatty | Open | — | Owner judgement |
| 13.5 | Spoken "AI assistant offline" reminder still plays; conventional alarms stay independent | Open | logic | Reopens 6.4 |

## 14 — Tether feedback

| ID | Test | Owner | Tech | Notes |
|---|---|---|---|---|
| 14.1 | Tether strain and snag state are clearly communicated (HUD, cable colour, sound, EMMA) | Open | logic | Feedback only; snag frequency and model unchanged |

## 15 — Regional identity and persistence

| ID | Test | Owner | Tech | Notes |
|---|---|---|---|---|
| 15.1 | Izu-Ogasawara setting: site names, personnel, JST | Open | — | |
| 15.2 | Regional species journal and photographs | Open | logic | |
| 15.3 | Topside office chatter uses existing recordings only | Open | — | No new Japanese voices |
| 15.4 | An O001 save (v1) continues in O002 (migration to v2) | Open | logic | |
| 15.5 | One save = one site and one career; New Shift warns before overwriting | Open | — | |

---

## Technical verification (O002, Claude — not owner acceptance)

Run on software rendering (lavapipe, 1280×720) in the development container, 2026-12-03:

| Section | Result | Covers |
|---|---|---|
| `--smoke=logic` (headless) | SMOKE OK, 0 failures | clock, config, power, equipment, save and v1 → v2 migration, tether incl. feedback, journal, EMMA templates and all 127 recordings packaged, economy, assignments, transport timetable |
| `--smoke=a1` | All passed except two stale checks, both since fixed: the journal species check re-passed in `logic`; the subtitle-expiry check was not re-run | menu backdrop / loading, tabs, chair, inspection cards, schematic, breaker, launch panel, subtitle stack |
| `--smoke=deck` | SMOKE OK, 0 failures | hatch interlock, shutters open / close / stationary in a blackout, overlay gating |
| `--smoke=perf` | SMOKE OK, 0 failures | presets keep research life, Low faster than High, persistence, F3 overlay |
| `--smoke=ops` | SMOKE OK, 0 failures | funds, comms console, EMMA speaking with recordings, station readings, feature recognition, sulfide and gas samples, transport announce / cinematic / skip / dock / crates, logistics load and dispatch with a single payout, save v2, diver samples at 100 m |

Performance (relative only; software renderer, ms per frame, draw calls):

| View | High (≈ O001 look) | Medium | Low |
|---|---|---|---|
| Control room | 5,561 ms · 3,743 | 3,972 ms · 3,188 | 2,576 ms · 2,447 |
| Observation deck | 3,120 ms · 1,674 | 2,701 ms · 1,664 | 1,693 ms · 1,273 |

Real frame rates need the owner's hardware (8.4).

## Delivery checklist (O002)

Focused owner checklist; previously passed tests that O002 does not affect need not be repeated.

1. **Previously failed or refined:** 1.1–1.4, 2.1, 2.4, 2.5, 6.1–6.3.
2. **Outstanding unverified:** 3.4, 4.3–4.6, 4.8, 5.4, 5.5, 6.4 (reopened).
3. **Previously passed, materially affected:** 2.3, 4.1, 4.7, 5.1, 6.5, 6.6.
4. **New O002 functionality:** 7.x–15.x.
