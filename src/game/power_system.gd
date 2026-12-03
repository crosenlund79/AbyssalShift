class_name PowerSystem
extends RefCounted
## A deliberately simple numerical power model (no electrical simulation):
##   primary      - the rig's own power bus (lost in the blackout test)
##   supplemental - solar platform at the surface (100 m site) or a seabed
##                  heat exchanger on a thermal feed tether (1,500 / 6,000 m).
##                  Available when connected and neither the source nor its
##                  tether has failed. Energy-hungry systems need it: EMMA's
##                  advanced functions and recharging the biosignature overlay.
##   reserves     - emergency batteries, drained only while primary is lost.
## Plus the overlay's own rechargeable reserve (seconds of operation).

const PRIMARY_KW := 32.0
const SUPPLY_KW := {"solar": 6.0, "geothermal": 14.0}

var kind := "geothermal"
var connected := true
var primary := true
var reserves := 100.0          ## %
var overlay_max := 90.0        ## seconds
var overlay := 90.0            ## seconds left
var _overlay_recharge := 300.0
var _reserve_hours := 8.0
var _reserve_recharge := 4.0


func _init() -> void:
	overlay_max = maxf(1.0, GameConfig.num("overlay", "seconds", 90.0))
	overlay = overlay_max
	_overlay_recharge = maxf(1.0, GameConfig.num("overlay", "recharge_seconds", 300.0))
	_reserve_hours = maxf(0.1, GameConfig.num("power", "reserve_hours", 8.0))
	_reserve_recharge = maxf(0.1, GameConfig.num("power", "reserve_recharge_hours", 4.0))


func setup(solar: bool) -> void:
	kind = "solar" if solar else "geothermal"


func supply_ok(eq: EquipmentSet) -> bool:
	return connected and not eq.is_failed(eq.supply_id()) and not eq.is_failed("power_tether")


## Why the supplemental supply is down ("" when it is up).
func supply_fault(eq: EquipmentSet) -> String:
	if not connected:
		return "disconnected"
	if eq.is_failed(eq.supply_id()):
		return "source failed"
	if eq.is_failed("power_tether"):
		return "tether failed"
	return ""


func source_name() -> String:
	return "solar platform" if kind == "solar" else "geothermal"


## Game hours passed with the current primary state.
func tick_hours(hours: float) -> void:
	if primary:
		reserves = minf(100.0, reserves + 100.0 / _reserve_recharge * hours)
	else:
		reserves = maxf(0.0, reserves - 100.0 / _reserve_hours * hours)


## Real seconds: the overlay drains while running and recharges from the
## supplemental supply only.
func tick_overlay(real_dt: float, running: bool, supply: bool) -> void:
	if running:
		overlay = maxf(0.0, overlay - real_dt)
	elif supply:
		overlay = minf(overlay_max, overlay + overlay_max / _overlay_recharge * real_dt)


func overlay_fraction() -> float:
	return overlay / overlay_max


func supply_kw(eq: EquipmentSet) -> float:
	return float(SUPPLY_KW[kind]) if supply_ok(eq) else 0.0


func to_dict() -> Dictionary:
	return {"connected": connected, "reserves": reserves, "overlay": overlay}


func from_dict(d: Dictionary) -> void:
	connected = bool(d.get("connected", true))
	reserves = float(d.get("reserves", 100.0))
	overlay = clampf(float(d.get("overlay", overlay_max)), 0.0, overlay_max)
