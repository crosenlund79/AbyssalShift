class_name EquipmentSet
extends RefCounted
## Condition of the rig's tracked equipment: two independent indicators.
##   wear - routine deterioration while operating; servicing restores it fully.
##          At 100 % the equipment fails and stays down until serviced.
##   tear - long-term degradation; only a replacement part resets it. Tear
##          never causes a breakdown by itself, it only speeds up wear.
## Replacement parts are ordered, arrive after an in-game delivery window
## (O002: paid, carried by the supply transport) and are installed by the player. No random failures:
## everything follows from the rates and thresholds in config/operation.cfg.

const IDS_GEO := ["heat_exchanger", "power_tether", "rov", "rov_tether", "scrubber"]
const IDS_SOLAR := ["solar_platform", "power_tether", "rov", "rov_tether", "scrubber"]
const KEYS := ["wear_rate", "tear_rate", "tear_factor", "wear_moderate", "wear_high", "tear_replace", "service_hours", "delivery_days", "start_wear", "start_tear"]
const DEFAULTS := {"wear_rate": 1.0, "tear_rate": 0.05, "tear_factor": 1.0, "wear_moderate": 60.0, "wear_high": 80.0, "tear_replace": 75.0, "service_hours": 2.0, "delivery_days": 2.0, "start_wear": 20.0, "start_tear": 20.0}

signal failed(id: String)
signal delivered(id: String)

var ids: Array = []
var items := {}   ## id -> {name, wear, tear, due (game min, -1), part (bool), cfg {}}


## A fresh set for a site; solar at the shelf, geothermal elsewhere.
func setup(solar: bool) -> void:
	ids = (IDS_SOLAR if solar else IDS_GEO).duplicate()
	items.clear()
	for id in ids:
		var cfg := {}
		for k in KEYS:
			cfg[k] = GameConfig.num("equipment." + id, k, DEFAULTS[k])
		var nm := GameConfig.text("equipment." + id, "name", String(id).capitalize())
		if id == "power_tether":
			nm = "Solar power umbilical" if solar else "Thermal feed tether"
		items[id] = {"name": nm, "wear": cfg.start_wear, "tear": cfg.start_tear, "due": -1.0, "part": false, "cfg": cfg}


func has(id: String) -> bool:
	return items.has(id)


func supply_id() -> String:
	return ids[0] if not ids.is_empty() else ""


func item(id: String) -> Dictionary:
	return items.get(id, {})


func is_failed(id: String) -> bool:
	return items.has(id) and float(items[id].wear) >= 100.0


func wear_rate(id: String) -> float:
	var it: Dictionary = items[id]
	return float(it.cfg.wear_rate) * (1.0 + float(it.tear) / 100.0 * float(it.cfg.tear_factor))


## Hours of operation: `operating` maps id -> bool (absent = operating).
func tick(hours: float, operating: Dictionary = {}) -> void:
	for id in ids:
		if not operating.get(id, true) or is_failed(id):
			continue
		var it: Dictionary = items[id]
		add_wear(id, wear_rate(id) * hours)
		it.tear = minf(100.0, float(it.tear) + float(it.cfg.tear_rate) * hours)


func add_wear(id: String, amount: float) -> void:
	if not items.has(id):
		return
	var it: Dictionary = items[id]
	var was := is_failed(id)
	it.wear = clampf(float(it.wear) + amount, 0.0, 100.0)
	if not was and is_failed(id):
		failed.emit(id)


func add_tear(id: String, amount: float) -> void:
	if items.has(id):
		items[id].tear = clampf(float(items[id].tear) + amount, 0.0, 100.0)


## Full service: wear back to zero whatever the tear. Returns game hours taken.
func service(id: String) -> float:
	var it: Dictionary = items[id]
	it.wear = 0.0
	return float(it.cfg.service_hours)


## Order a replacement part; false if one is already ordered or on board.
## `due` (game minutes): when it arrives - O002 passes the sailing it joins;
## otherwise the configured delivery window applies.
func order(id: String, now_min: float, due := -1.0) -> bool:
	var it: Dictionary = items[id]
	if float(it.due) >= 0.0 or it.part:
		return false
	it.due = due if due >= 0.0 else now_min + float(it.cfg.delivery_days) * 1440.0
	return true


## Parts whose delivery window has passed are now on board.
func update_deliveries(now_min: float) -> Array:
	var arrived: Array = []
	for id in ids:
		var it: Dictionary = items[id]
		if float(it.due) >= 0.0 and now_min >= float(it.due):
			it.due = -1.0
			it.part = true
			arrived.append(id)
			delivered.emit(id)
	return arrived


## Install the delivered part: both indicators reset. Returns hours taken.
func install(id: String) -> float:
	var it: Dictionary = items[id]
	if not it.part:
		return 0.0
	it.part = false
	it.wear = 0.0
	it.tear = 0.0
	return float(it.cfg.service_hours) * 1.5


## 0 low, 1 moderate, 2 high, 3 failed.
func risk_level(id: String) -> int:
	var it: Dictionary = items[id]
	var w := float(it.wear)
	if w >= 100.0:
		return 3
	if w >= float(it.cfg.wear_high):
		return 2
	if w >= float(it.cfg.wear_moderate):
		return 1
	return 0


func wear_text(id: String) -> String:
	return ["Low breakdown risk", "MODERATE breakdown risk", "HIGH breakdown risk", "FAILED - out of service"][risk_level(id)]


func tear_text(id: String) -> String:
	var it: Dictionary = items[id]
	if float(it.tear) >= float(it.cfg.tear_replace):
		return "No immediate breakdown risk (worn: wear accumulates faster)"
	return "No immediate breakdown risk"


func needs_replacement(id: String) -> bool:
	return float(items[id].tear) >= float(items[id].cfg.tear_replace)


## Recommendation key: "service_now", "install", "replace", "service", "none".
func recommendation(id: String) -> String:
	var it: Dictionary = items[id]
	if is_failed(id):
		return "service_now"
	if it.part:
		return "install"
	if needs_replacement(id):
		return "replace"
	if float(it.wear) >= float(it.cfg.wear_moderate):
		return "service"
	return "none"


func recommendation_text(id: String, now_min: float) -> String:
	var it: Dictionary = items[id]
	match recommendation(id):
		"service_now":
			return "Service immediately (failed)"
		"install":
			return "Install the replacement part (on board)"
		"replace":
			if float(it.due) >= 0.0:
				return "Replace - part ordered, arrives in %s" % eta_text(float(it.due) - now_min)
			return "Replace"
		"service":
			return "Maintenance recommended"
	return "No action required"


func delivery_days(id: String) -> float:
	return float(items[id].cfg.delivery_days)


## Game hours until wear reaches 100 % at the current rate (operating).
func hours_to_failure(id: String) -> float:
	var r := wear_rate(id)
	return INF if r <= 0.0 else (100.0 - float(items[id].wear)) / r


static func eta_text(minutes_left: float) -> String:
	var h := maxf(0.0, minutes_left) / 60.0
	if h >= 24.0:
		return "%.1f days" % (h / 24.0)
	return "%d h %02d min" % [int(h), int(fmod(h * 60.0, 60.0))]


func to_dict() -> Dictionary:
	var d := {}
	for id in ids:
		var it: Dictionary = items[id]
		d[id] = {"wear": it.wear, "tear": it.tear, "due": it.due, "part": it.part}
	return {"ids": ids, "items": d}


func from_dict(d: Dictionary, solar: bool) -> void:
	setup(solar)
	var src: Dictionary = d.get("items", {})
	for id in ids:
		if src.has(id):
			var s: Dictionary = src[id]
			var it: Dictionary = items[id]
			it.wear = float(s.get("wear", it.wear))
			it.tear = float(s.get("tear", it.tear))
			it.due = float(s.get("due", -1.0))
			it.part = bool(s.get("part", false))
