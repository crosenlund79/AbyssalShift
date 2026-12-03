class_name GameClock
extends RefCounted
## Shift time. Runs at a configurable ratio to real time (default 1:10) and
## can be advanced in steps (servicing, installing parts). Time is counted in
## game minutes from midnight of day 1.

var minutes := 0.0
var ratio := 10.0


func _init() -> void:
	ratio = maxf(0.0, GameConfig.num("time", "ratio", 10.0))
	minutes = (GameConfig.num("time", "start_day", 1.0) - 1.0) * 1440.0 + GameConfig.num("time", "start_hour", 6.5) * 60.0


## Advance by real seconds; returns the game hours that passed.
func tick(real_dt: float) -> float:
	var m := real_dt * ratio / 60.0
	minutes += m
	return m / 60.0


## Skip ahead (servicing); returns the hours skipped.
func advance_hours(h: float) -> float:
	minutes += h * 60.0
	return h


func day() -> int:
	return int(minutes / 1440.0) + 1


func hour_of_day() -> float:
	return fmod(minutes, 1440.0) / 60.0


## Rig and topside keep Japan Standard Time (O002: Izu-Ogasawara).
func text() -> String:
	return "DAY %d  %s JST" % [day(), hm()]


func hm() -> String:
	var m := int(minutes) % 1440
	return "%02d:%02d" % [m / 60, m % 60]


func greeting() -> String:
	var h := hour_of_day()
	if h >= 4.0 and h < 12.0:
		return "morning"
	if h >= 12.0 and h < 18.0:
		return "afternoon"
	return "evening"


func to_dict() -> Dictionary:
	return {"minutes": minutes}


func from_dict(d: Dictionary) -> void:
	minutes = float(d.get("minutes", minutes))
