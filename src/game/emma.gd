class_name Emma
extends Node
## Operation 001: EMMA (Environmental Monitoring and Maintenance Assistant).
## Event-driven announcements assembled from a fixed vocabulary of
## prerecorded fragments through templates: no language model, no runtime
## speech synthesis. Each fragment is the logical sound
## "emma/EMMA_<Category>_<Name>" resolved through the AssetResolver (user
## override in custom/audio/emma/, or the packaged recording made in
## Operation 002, assets/audio/emma/template_EMMA_*.ogg); every line is also
## subtitled, and a fragment without any recording falls back to its subtitle.
## Priorities: 0 routine, 1 information, 2 warning, 3 critical. Warnings and
## critical messages interrupt routine speech; each kind has a cooldown.
## Without supplemental power EMMA is offline: only the low-power circuit
## remains, which plays her recorded "AI assistant offline" at an interval.
## Conventional alarms are independent of her.

signal spoke(text: String, priority: int)

## id -> spoken text. ~120 fragments; the id is the file name.
const FRAGMENTS := {
	# system
	"EMMA_System_Offline": "AI assistant offline.",
	"EMMA_System_LowPower": "Supplemental power lost. I am switching to the low-power circuit.",
	"EMMA_System_Restored": "Supplemental power restored. All my functions are available.",
	"EMMA_System_ReservesOnly": "Primary power lost. Essential systems are on the emergency reserves.",
	"EMMA_System_PrimaryRestored": "Primary power restored.",
	"EMMA_Greeting_Morning": "Good morning.",
	"EMMA_Greeting_Afternoon": "Good afternoon.",
	"EMMA_Greeting_Evening": "Good evening.",
	"EMMA_Greeting_ShiftStart": "A new research shift begins.",
	"EMMA_Greeting_ShiftResume": "Welcome back. Resuming your shift.",
	"EMMA_Greeting_AllNominal": "All systems nominal.",
	"EMMA_Greeting_CheckOverview": "Some equipment needs attention. The systems overview has the details.",
	# sites
	"EMMA_Site_Shelf": "We are on the Hachijo shelf, one hundred metres down.",
	"EMMA_Site_Deep": "We are at fifteen hundred metres, in the Myojin Knoll caldera.",
	"EMMA_Site_Abyssal": "We are on the abyssal plain at the rim of the Izu-Ogasawara Trench, close to six thousand metres.",
	# equipment names
	"EMMA_Equipment_HeatExchanger": "The heat exchanger",
	"EMMA_Equipment_SolarPlatform": "The solar platform",
	"EMMA_Equipment_ThermalTether": "The thermal feed tether",
	"EMMA_Equipment_SolarUmbilical": "The solar umbilical",
	"EMMA_Equipment_Rov": "The ROV",
	"EMMA_Equipment_RovTether": "The ROV tether",
	"EMMA_Equipment_Scrubber": "The CO2 scrubber",
	# condition
	"EMMA_Condition_WearModerate": "is showing moderate wear.",
	"EMMA_Condition_WearHigh": "is heavily worn. Service it soon.",
	"EMMA_Condition_Failed": "has failed.",
	"EMMA_Condition_ServiceRequired": "Service is required.",
	"EMMA_Condition_Serviced": "has been serviced.",
	"EMMA_Condition_Installed": "The replacement part is installed.",
	"EMMA_Condition_ReplaceSoon": "is near the end of its service life. I recommend a replacement.",
	# deliveries
	"EMMA_Delivery_Ordered": "Replacement ordered. It travels with the next transport.",
	"EMMA_Delivery_Expected": "Delivery is expected in",
	"EMMA_Delivery_Today": "less than a day.",
	"EMMA_Delivery_OneDay": "one day.",
	"EMMA_Delivery_TwoDays": "two days.",
	"EMMA_Delivery_ThreeDays": "three days.",
	"EMMA_Delivery_FourDays": "four days.",
	"EMMA_Delivery_SeveralDays": "several days.",
	"EMMA_Delivery_Arrived": "A replacement has arrived and is ready to install.",
	"EMMA_Delivery_AlreadyOrdered": "A replacement is already on its way.",
	# life support
	"EMMA_LifeSupport_Co2Rising": "Cabin carbon dioxide is rising.",
	"EMMA_LifeSupport_Co2Danger": "Carbon dioxide is at a dangerous level.",
	"EMMA_LifeSupport_CheckScrubber": "Check the scrubber.",
	"EMMA_LifeSupport_Co2Normal": "Carbon dioxide is back to normal.",
	# ROV
	"EMMA_Rov_Launching": "Launching the ROV.",
	"EMMA_Rov_InWater": "The ROV is in the water.",
	"EMMA_Rov_Returning": "The ROV is returning along its tether.",
	"EMMA_Rov_WinchHauling": "The winch is hauling it in.",
	"EMMA_Rov_AtMoonPool": "The ROV is at the moon pool.",
	"EMMA_Rov_Secured": "The ROV is secured on its cradle.",
	"EMMA_Rov_ContactSeabed": "Contact. The ROV struck the bottom.",
	"EMMA_Rov_ContactRig": "Contact. The ROV touched the rig.",
	"EMMA_Rov_DepthLimit": "The ROV is at its depth rating.",
	"EMMA_Rov_TetherLimit": "The tether is fully paid out.",
	"EMMA_Rov_Lost": "The tether has parted. We have lost the ROV.",
	"EMMA_Rov_SignalLost": "Signal lost.",
	"EMMA_Rov_SampleSecured": "Sample secured.",
	"EMMA_Rov_BasketFull": "The sample basket is full.",
	"EMMA_Rov_SamplesLogged": "Samples logged.",
	"EMMA_Rov_Fault": "The ROV has a fault. Recall it with the winch.",
	"EMMA_Rov_NoVehicle": "There is no vehicle on the cradle.",
	"EMMA_Rov_Replaced": "The replacement ROV is ready.",
	# tether
	"EMMA_Tether_Snag": "The tether is lying over rock.",
	"EMMA_Tether_Obstructed": "Tether obstruction.",
	"EMMA_Tether_Advice": "Climb, or back up over the snag.",
	"EMMA_Tether_Damaged": "The tether is damaged.",
	"EMMA_Tether_FreeItNow": "Free it now.",
	"EMMA_Tether_Cleared": "Snag cleared.",
	"EMMA_Tether_Clear": "The tether is running clear.",
	# research
	"EMMA_Research_NewEntry": "New journal entry.",
	"EMMA_Research_Again": "Another sighting recorded.",
	"EMMA_Research_PhotoSaved": "Photograph saved to the journal.",
	"EMMA_Species_Herring": "Japanese jack mackerel.",
	"EMMA_Species_Saithe": "Japanese amberjack.",
	"EMMA_Species_Cod": "Red tilefish.",
	"EMMA_Species_ThornbackRay": "Red stingray.",
	"EMMA_Species_LionsMane": "Nozaki's jellyfish.",
	"EMMA_Species_Lophelia": "Japanese red coral.",
	"EMMA_Species_Minke": "Bryde's whale.",
	"EMMA_Species_Grenadier": "Pacific grenadier.",
	"EMMA_Species_Atolla": "Atolla jellyfish.",
	"EMMA_Species_Sixgill": "Bluntnose sixgill shark.",
	"EMMA_Species_GlassSponge": "Glass sponge.",
	"EMMA_Species_BambooCoral": "Bamboo coral.",
	"EMMA_Species_Amphipod": "Giant scavenging amphipod.",
	"EMMA_Species_Snailfish": "Izu-Ogasawara snailfish.",
	"EMMA_Species_SeaPig": "Sea pig.",
	"EMMA_Species_Xenophyophore": "Xenophyophore.",
	# overlay
	"EMMA_Overlay_Online": "Biosignature overlay online.",
	"EMMA_Overlay_Offline": "Overlay off.",
	"EMMA_Overlay_Low": "Overlay reserve low.",
	"EMMA_Overlay_Depleted": "Overlay reserve depleted. Recharging.",
	"EMMA_Overlay_NoCharge": "The overlay cannot recharge without supplemental power.",
	"EMMA_Overlay_Charged": "Overlay reserve fully charged.",
	"EMMA_Overlay_ShuttersClosed": "The overlay needs the shutters open. Go forward to the observation deck.",
	# silent running
	"EMMA_Silent_On": "Silent running. Floodlights off, machinery throttled down.",
	"EMMA_Silent_Off": "Silent running ended.",
	# diving
	"EMMA_Dive_Start": "Diver lock flooded. Stay within sixty metres of the hatch.",
	"EMMA_Dive_Range": "You are at the limit of your dive range. Turn back.",
	"EMMA_Dive_End": "Welcome back aboard.",
	"EMMA_Dive_Sealed": "The diver hatch stays sealed at this depth.",
	# wildlife
	"EMMA_Wildlife_LargeContact": "Large biological contact.",
	"EMMA_Wildlife_Whale": "A whale is passing the rig.",
	"EMMA_Wildlife_Shark": "A large shark is close to the bow.",
	# O002: funds
	"EMMA_Economy_FundsLow": "Our funds do not cover that order.",
	"EMMA_Economy_Advance": "The supplier advances it against future earnings.",
	"EMMA_Economy_PaymentReceived": "Payment received.",
	"EMMA_Economy_NewRovOrdered": "A new ROV is on order.",
	"EMMA_Economy_LoanerOrdered": "A loaner ROV is on its way. It is free, but part of every payout goes to the lease.",
	"EMMA_Economy_LeaseEnded": "The loaner lease has ended.",
	"EMMA_Rov_LoanerReady": "The loaner ROV is ready. It is slower, and its basket takes two samples.",
	# O002: assignments and survey work
	"EMMA_Assign_Accepted": "Assignment accepted.",
	"EMMA_Assign_Progress": "Objective recorded.",
	"EMMA_Assign_Complete": "Assignment complete.",
	"EMMA_Assign_PaidOnShipment": "Payment follows when the samples ship.",
	"EMMA_Research_FeatureRecorded": "Feature photographed for the survey.",
	"EMMA_Research_StationReading": "Station reading logged.",
	"EMMA_Research_GasSample": "Gas sample bottled.",
	"EMMA_Research_RareFind": "That is a rare find.",
	"EMMA_Dive_SampleBagged": "Sample bagged.",
	"EMMA_Dive_BagFull": "Your sample bag is full.",
	# O002: transport
	"EMMA_Transport_Inbound": "Transport inbound. It docks at module bay four in about thirty minutes.",
	"EMMA_Transport_Docked": "The transport has docked at bay four.",
	"EMMA_Transport_CratesUnloaded": "Crates are unloaded in the wet porch.",
	"EMMA_Transport_LoadCargo": "Load outbound cargo at the logistics panel.",
	"EMMA_Transport_Departed": "The transport has left.",
	# short words
	"EMMA_Word_Warning": "Warning.",
	"EMMA_Word_Caution": "Caution.",
}

const EQUIP := {"heat_exchanger": "HeatExchanger", "solar_platform": "SolarPlatform", "rov": "Rov", "rov_tether": "RovTether", "scrubber": "Scrubber"}
const SPECIES := {"herring": "Herring", "saithe": "Saithe", "cod": "Cod", "thornback_ray": "ThornbackRay", "lions_mane": "LionsMane", "lophelia": "Lophelia", "minke": "Minke", "grenadier": "Grenadier", "atolla": "Atolla", "sixgill": "Sixgill", "glass_sponge": "GlassSponge", "bamboo_coral": "BambooCoral", "amphipod": "Amphipod", "snailfish": "Snailfish", "sea_pig": "SeaPig", "xenophyophore": "Xenophyophore"}

var op: Operation
var hud: Hud
var online := true
var current := {}            ## {frags, priority, kind, i}
var queue: Array = []        ## {frags, priority, kind, t}
var _player: AudioStreamPlayer
var _last := {}              ## kind -> time of the last announcement
var _now := 0.0
var _gap_t := 0.0
var _offline_t := 0.0
var _line_t := 0.0
var _frag_t := -1.0          ## pause between fragments


func setup(p_op: Operation, p_hud: Hud) -> void:
	op = p_op
	hud = p_hud
	_player = AudioStreamPlayer.new()
	_player.bus = "Voice"
	_player.volume_db = -2.0
	add_child(_player)
	_player.finished.connect(func() -> void: _frag_t = GameConfig.num("emma", "gap", 0.12))
	op.event.connect(_on_event)


static func text_of(frags: Array) -> String:
	var parts := []
	for f in frags:
		parts.append(String(FRAGMENTS.get(f, f)))
	return " ".join(parts)


static func sound_name(frag: String) -> String:
	return "emma/" + frag


## Templates: game event -> fragments and priority ([] when EMMA stays quiet).
func template(kind: String, data: Dictionary) -> Array:
	var eq := _equip(String(data.get("id", "")))
	match kind:
		"shift_start", "shift_resume":
			var g := "EMMA_Greeting_" + op.clock.greeting().capitalize()
			var f := [g, "EMMA_Greeting_ShiftStart" if kind == "shift_start" else "EMMA_Greeting_ShiftResume"]
			f.append(["EMMA_Site_Shelf", "EMMA_Site_Deep", "EMMA_Site_Abyssal"][op.site])
			var attention := false
			for id in op.equipment.ids:
				attention = attention or op.equipment.risk_level(id) >= 2
			f.append("EMMA_Greeting_CheckOverview" if attention else "EMMA_Greeting_AllNominal")
			return [f, 1]
		"equipment_risk":
			var f := [eq, "EMMA_Condition_WearHigh" if int(data.get("level", 1)) >= 2 else "EMMA_Condition_WearModerate"]
			if op.equipment.needs_replacement(String(data.get("id", ""))):
				f += [eq, "EMMA_Condition_ReplaceSoon"]
			return [f, 2 if int(data.get("level", 1)) >= 2 else 1]
		"equipment_failed":
			var f := ["EMMA_Word_Warning", eq, "EMMA_Condition_Failed", "EMMA_Condition_ServiceRequired"]
			if String(data.get("id", "")) in ["rov", "rov_tether"] and op.rov_out:
				f.append("EMMA_Rov_Fault")
			return [f, 3]
		"serviced":
			return [[eq, "EMMA_Condition_Serviced"], 1]
		"installed":
			if data.get("id", "") == "rov":
				match String(data.get("vehicle", "")):
					"loaner":
						return [["EMMA_Rov_LoanerReady"], 1]
					"new":
						return [["EMMA_Rov_Replaced"] + (["EMMA_Economy_LeaseEnded"] if data.get("lease_ended", false) else []), 1]
			return [["EMMA_Rov_Replaced"] if data.get("id", "") == "rov" else ["EMMA_Condition_Installed"], 1]
		"order_refused":
			return [["EMMA_Delivery_AlreadyOrdered"], 0]
		"order_unaffordable":
			return [["EMMA_Economy_FundsLow"], 1]
		"assignment_accepted":
			return [["EMMA_Assign_Accepted"], 0]
		"assignment_progress":
			return [["EMMA_Assign_Progress"], 0]
		"assignment_complete":
			return [["EMMA_Assign_Complete", "EMMA_Assign_PaidOnShipment" if data.get("physical", false) else "EMMA_Economy_PaymentReceived"], 1]
		"feature_documented":
			return [["EMMA_Research_FeatureRecorded"], 0]
		"station_reading":
			return [["EMMA_Research_StationReading"], 0]
		"gas_sample":
			return [["EMMA_Research_GasSample"], 1]
		"transport_inbound":
			return [["EMMA_Transport_Inbound"], 1]
		"transport_docked":
			return [["EMMA_Transport_Docked"] + (["EMMA_Transport_CratesUnloaded"] if int(data.get("crates", 0)) > 0 else []) + ["EMMA_Transport_LoadCargo"], 1]
		"transport_departed":
			return [["EMMA_Transport_Departed"] + (["EMMA_Economy_PaymentReceived"] if int(data.get("paid", 0)) > 0 else []), 1]
		"overlay_shutters":
			return [["EMMA_Overlay_ShuttersClosed"], 1]
		"rov_unavailable":
			return [["EMMA_Rov_NoVehicle"], 1]
		"hatch_sealed":
			return [["EMMA_Dive_Sealed"], 0]
		"ordered":
			var days := int(round(float(data.get("days", 3))))
			var dw: String = {0: "EMMA_Delivery_Today", 1: "EMMA_Delivery_OneDay", 2: "EMMA_Delivery_TwoDays", 3: "EMMA_Delivery_ThreeDays", 4: "EMMA_Delivery_FourDays"}.get(days, "EMMA_Delivery_SeveralDays")
			if float(data.get("days", 3)) < 1.0:
				dw = "EMMA_Delivery_Today"
			var first := "EMMA_Delivery_Ordered"
			match String(data.get("vehicle", "")):
				"new":
					first = "EMMA_Economy_NewRovOrdered"
				"loaner":
					first = "EMMA_Economy_LoanerOrdered"
			return [[first] + (["EMMA_Economy_Advance"] if data.get("advance", false) else []) + ["EMMA_Delivery_Expected", dw], 1]
		"delivery":
			return [["EMMA_Delivery_Arrived"], 1]
		"co2_high":
			return [["EMMA_Word_Warning", "EMMA_LifeSupport_Co2Rising", "EMMA_LifeSupport_CheckScrubber"], 2]
		"co2_danger":
			return [["EMMA_Word_Warning", "EMMA_LifeSupport_Co2Danger", "EMMA_LifeSupport_CheckScrubber"], 3]
		"co2_normal":
			return [["EMMA_LifeSupport_Co2Normal"], 1]
		"primary_lost":
			return [["EMMA_System_ReservesOnly"], 3]
		"primary_restored":
			return [["EMMA_System_PrimaryRestored"], 1]
		"rov_launching":
			return [["EMMA_Rov_Launching"], 0]
		"rov_launched":
			return [["EMMA_Rov_InWater"], 0]
		"rov_returning":
			return [["EMMA_Rov_Returning"] + (["EMMA_Rov_WinchHauling"] if data.get("failed", false) else []), 1]
		"rov_recovered":
			var n: int = (data.get("samples", []) as Array).size()
			return [["EMMA_Rov_AtMoonPool"] + (["EMMA_Rov_SamplesLogged"] if n > 0 else []), 1]
		"rov_stowed":
			return [["EMMA_Rov_Secured"], 0]
		"rov_contact":
			return [["EMMA_Rov_ContactRig" if data.get("what", "") == "rig" else "EMMA_Rov_ContactSeabed"], 2]
		"rov_depth_limit":
			return [["EMMA_Word_Caution", "EMMA_Rov_DepthLimit"], 2]
		"tether_limit":
			return [["EMMA_Rov_TetherLimit"], 2]
		"rov_lost":
			return [["EMMA_Rov_SignalLost", "EMMA_Rov_Lost"], 3]
		"sample":
			var rare: Array = ["EMMA_Research_RareFind"] if String(data.get("kind", "")) in Journal.RARE_SAMPLES else []
			if data.get("diver", false):
				return [["EMMA_Dive_SampleBagged"] + rare + (["EMMA_Dive_BagFull"] if op.diver.bag.size() >= int(GameConfig.num("dive", "samples", 2.0)) else []), 1]
			return [["EMMA_Rov_SampleSecured"] + rare + (["EMMA_Rov_BasketFull"] if op.rov.basket_full() else []), 1]
		"tether_snag":
			return [["EMMA_Tether_Snag"], 1]
		"tether_warning":
			return [["EMMA_Word_Caution", "EMMA_Tether_Obstructed", "EMMA_Tether_Advice"], 2]
		"tether_damage":
			return [["EMMA_Word_Warning", "EMMA_Tether_Damaged", "EMMA_Tether_FreeItNow"], 3]
		"tether_cleared":
			return [["EMMA_Tether_Cleared"], 0]
		"tether_eased":
			return [["EMMA_Tether_Clear"], 1]
		"documented":
			var sp: String = "EMMA_Species_" + String(SPECIES.get(String(data.get("id", "")), ""))
			return [["EMMA_Research_NewEntry", sp] if data.get("new", false) else ["EMMA_Research_Again", sp], 1]
		"overlay_on":
			return [["EMMA_Overlay_Online"], 0]
		"overlay_off":
			return [["EMMA_Overlay_Offline"], 0]
		"overlay_low":
			return [["EMMA_Overlay_Low"], 1]
		"overlay_depleted":
			return [["EMMA_Overlay_Depleted"] + ([] if op.power.supply_ok(op.equipment) else ["EMMA_Overlay_NoCharge"]), 1]
		"overlay_charged":
			return [["EMMA_Overlay_Charged"], 0]
		"silent_on":
			return [["EMMA_Silent_On"], 1]
		"silent_off":
			return [["EMMA_Silent_Off"], 1]
		"dive_start":
			return [["EMMA_Dive_Start"], 1]
		"dive_range":
			return [["EMMA_Word_Caution", "EMMA_Dive_Range"], 2]
		"dive_end":
			return [["EMMA_Dive_End"], 1]
		"visitor":
			return [["EMMA_Wildlife_LargeContact", "EMMA_Wildlife_Whale" if data.get("kind", "") == "whale" else "EMMA_Wildlife_Shark"], 1]
	return []


func _equip(id: String) -> String:
	if id == "power_tether":
		return "EMMA_Equipment_SolarUmbilical" if op.site == Scenario.SHELF else "EMMA_Equipment_ThermalTether"
	return "EMMA_Equipment_" + String(EQUIP.get(id, "Rov"))


func _on_event(kind: String, data: Dictionary) -> void:
	if kind in ["shift_start", "shift_resume"]:
		queue.clear()
		_player.stop()
		current = {}
		_last.clear()
		online = op.power.supply_ok(op.equipment)
		if not online:
			_offline_t = 0.0
			_offline_reminder()
			return
	if kind == "supply_lost":
		_go_offline()
		return
	if kind == "supply_restored":
		_go_online()
		return
	if not online:
		return
	var t := template(kind, data)
	if t.is_empty():
		return
	say(t[0], int(t[1]), kind)


## Queue an announcement; true when it was accepted (not on cooldown).
func say(frags: Array, priority: int, kind: String) -> bool:
	var cd := GameConfig.num("emma", "warning_cooldown" if priority >= 2 else "routine_cooldown", 12.0 if priority >= 2 else 45.0)
	if priority < 3 and _now - float(_last.get(kind, -1e9)) < cd:
		return false
	_last[kind] = _now
	var item := {"frags": frags, "priority": priority, "kind": kind, "t": _now}
	if not current.is_empty() and priority >= 2 and priority > int(current.priority):
		_player.stop()
		current = {}
		queue.push_front(item)
		_start_next()
		return true
	# keep the queue ordered by priority, first in first out within a priority
	var at := queue.size()
	for i in queue.size():
		if int(queue[i].priority) < priority:
			at = i
			break
	queue.insert(at, item)
	if current.is_empty():
		_start_next()
	return true


func _start_next() -> void:
	while not queue.is_empty():
		var it: Dictionary = queue.pop_front()
		if int(it.priority) == 0 and _now - float(it.t) > 20.0:
			continue   # stale routine information is dropped
		current = it.duplicate()
		current.i = -1
		var text := text_of(current.frags)
		hud.say("EMMA", text, clampf(text.length() / 13.0, 2.5, 9.0))
		spoke.emit(text, int(current.priority))
		_line_t = clampf(text.length() / 14.0, 1.5, 9.0)
		_next_fragment()
		return
	current = {}


func _next_fragment() -> void:
	if current.is_empty():
		return
	current.i = int(current.i) + 1
	if int(current.i) >= (current.frags as Array).size():
		current = {}
		_gap_t = 0.6
		return
	var s := AssetResolver.shared().get_audio(sound_name(current.frags[current.i]))
	if s == null:
		current.placeholder = true    # no recording yet: the subtitle stands in
		return
	_player.stream = s
	_player.play()


func _go_offline() -> void:
	if not online:
		return
	online = false
	queue.clear()
	_player.stop()
	current = {}
	_offline_t = 0.0
	_offline_reminder()


func _go_online() -> void:
	if online:
		return
	online = true
	say(["EMMA_System_Restored"], 2, "online")


## The low-power circuit: EMMA's recorded "AI assistant offline".
func _offline_reminder() -> void:
	queue.clear()
	current = {}
	var item := {"frags": ["EMMA_System_Offline"], "priority": 3, "kind": "offline", "t": _now}
	queue.append(item)
	_start_next()


func _process(dt: float) -> void:
	_now += dt
	if _frag_t >= 0.0:
		_frag_t -= dt
		if _frag_t < 0.0:
			_next_fragment()
	if not online:
		_offline_t += dt
		if _offline_t >= GameConfig.num("emma", "offline_reminder_seconds", 300.0):
			_offline_t = 0.0
			_offline_reminder()
	# a line without recordings ends after its reading time
	if not current.is_empty() and current.get("placeholder", false):
		_line_t -= dt
		if _line_t <= 0.0:
			current = {}
			_gap_t = 0.6
	if current.is_empty() and not queue.is_empty():
		_gap_t -= dt
		if _gap_t <= 0.0:
			_start_next()


func is_speaking() -> bool:
	return not current.is_empty()
