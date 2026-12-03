class_name Logistics
extends RefCounted
## O002 stage D: the supply transport. An autonomous cargo shuttle comes down
## from the support ship about every two game days on a fixed timetable and
## docks at module bay 4 (starboard aft) for about two hours:
##   announce (topside, then EMMA) -> approach -> docked: inbound parts are
##   unloaded to the wet porch, outbound cargo is loaded at the logistics
##   panel -> departure (at the end of the window, or dispatched early) ->
##   payouts for the shipped items and physical assignment results.
## Orders join the next sailing that leaves the ship after the order (orders
## placed less than `cutoff_hours` before an arrival, or while docked, go on
## the one after). Pure game-time rules: time skips move it along, and a skip
## that ends while the shuttle is docked leaves a grace period before it
## leaves. Each sailing docks and pays exactly once (trip numbers).

const PHASES := ["away", "inbound", "docked", "departing"]

var next_arrival := 0.0    ## game minutes
var depart_at := -1.0      ## while docked: when it leaves
var left_at := -1.0        ## the last departure (for the departure animation)
var trip := 0              ## sailings that have docked so far
var paid_trip := 0         ## sailings already settled (no duplicate payouts)
var announced_trip := 0    ## sailings already announced
var loaded: Array = []     ## cargo items loaded for the outbound leg


static func num(key: String, def: float) -> float:
	return GameConfig.num("logistics", key, def)


func interval() -> float:
	return num("interval_days", 2.0) * 1440.0


func window() -> float:
	return num("window_hours", 2.0) * 60.0


func approach() -> float:
	return num("approach_minutes", 4.0)


func setup(now: float) -> void:
	next_arrival = now + num("first_after_hours", 10.0) * 60.0
	depart_at = -1.0
	left_at = -1.0
	trip = 0
	paid_trip = 0
	announced_trip = 0
	loaded = []


func docked() -> bool:
	return depart_at >= 0.0


func phase(now: float) -> String:
	if docked():
		return "docked"
	if left_at >= 0.0 and now < left_at + approach():
		return "departing"
	if now >= next_arrival - num("announce_minutes", 30.0):
		return "inbound"
	return "away"


## 0..1 along the approach path (inbound) or the departure path (departing).
func path_u(now: float) -> float:
	match phase(now):
		"inbound":
			return clampf(1.0 - (next_arrival - now) / approach(), 0.0, 1.0)
		"departing":
			return clampf((now - left_at) / approach(), 0.0, 1.0)
		"docked":
			return 1.0
	return 0.0


## When an order placed now arrives (the sailing it joins).
func order_eta(now: float) -> float:
	var t := next_arrival
	if docked() or now > t - num("cutoff_hours", 1.0) * 60.0:
		t += interval()
	return t


## Advance to `now`; returns the events in order: "announce", "dock",
## "depart" (each at most once per sailing). `skipped`: the time came from a
## time skip (servicing, waiting), so a docked shuttle stays a little longer.
func update(now: float, skipped := false) -> Array:
	var ev: Array = []
	for _guard in 8:
		if docked():
			if now >= depart_at:
				left_at = depart_at
				depart_at = -1.0
				next_arrival += interval()
				while next_arrival <= now:
					next_arrival += interval()   # sailings skipped entirely in a long skip
				ev.append("depart")
				continue
			if skipped:
				depart_at = maxf(depart_at, now + num("grace_minutes", 30.0))
			break
		if now >= next_arrival - num("announce_minutes", 30.0) and announced_trip <= trip:
			announced_trip = trip + 1
			ev.append("announce")
		if now >= next_arrival:
			trip += 1
			depart_at = maxf(next_arrival + window(), now + (num("grace_minutes", 30.0) if skipped else 0.0))
			ev.append("dock")
			continue
		break
	return ev


## Early dispatch from the logistics panel.
func dispatch(now: float) -> bool:
	if not docked():
		return false
	depart_at = now
	return true


func to_dict() -> Dictionary:
	return {"next_arrival": next_arrival, "depart_at": depart_at, "left_at": left_at, "trip": trip, "paid_trip": paid_trip, "announced_trip": announced_trip, "loaded": loaded}


func from_dict(d: Dictionary, now: float) -> void:
	if d.is_empty():
		setup(now)
		return
	next_arrival = float(d.get("next_arrival", now + 600.0))
	depart_at = float(d.get("depart_at", -1.0))
	left_at = float(d.get("left_at", -1.0))
	trip = int(d.get("trip", 0))
	paid_trip = int(d.get("paid_trip", trip))
	announced_trip = int(d.get("announced_trip", trip))
	loaded = (d.get("loaded", []) as Array).duplicate(true)
