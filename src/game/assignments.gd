class_name Assignments
extends RefCounted
## O002 stage B: research assignments at the current site (one save = one
## site and one career). Offers come from AssignmentCatalog in order; two or
## three are visible at a time and at most two are active. No deadlines, and
## abandoning one costs nothing (its progress is simply dropped). Routine
## surveys can be repeated at the reduced routine rate.
##
## Progress arrives as notes from the Operation: a species photographed, a
## geological feature photographed, a station reading, a sample brought
## aboard. A completed assignment with physical results waits in `shipping`
## until the next transport takes its items topside (stage D pays it).

const MAX_ACTIVE := 2
const VISIBLE := 3

var site := Scenario.DEEP
var active: Array = []      ## {id, progress: [[keys] per objective], bonus: bool, items: int}
var done := {}              ## id -> times completed
var shipping: Array = []    ## physical results awaiting shipment {id, title, reward}


func setup(p_site: int) -> void:
	site = p_site
	active = []
	done = {}
	shipping = []


func offer(id: String) -> Dictionary:
	for o in AssignmentCatalog.offers(site):
		if o.id == id:
			return o
	return {}


## The reward now: full the first time, the routine rate for repeats.
func reward_of(id: String) -> int:
	var o := offer(id)
	if o.is_empty():
		return 0
	var r := int(o.reward)
	if o.get("repeatable", false) and int(done.get(id, 0)) > 0:
		r = int(round(r * Economy.num("routine_factor") / 100.0)) * 100
	return r


func is_active(id: String) -> bool:
	for a in active:
		if a.id == id:
			return true
	return false


func _awaiting(id: String) -> bool:
	for s in shipping:
		if s.id == id:
			return true
	return false


## Offers that can be accepted now, at most VISIBLE: new work first in
## catalogue order, with one slot kept for a routine repeat once a repeatable
## survey has been completed (so repeats never crowd out new offers).
func available() -> Array:
	var fresh := []
	var repeats := []
	for o in AssignmentCatalog.offers(site):
		if is_active(o.id) or _awaiting(o.id):
			continue
		if done.has(o.id):
			if o.get("repeatable", false):
				repeats.append(o)
			continue
		fresh.append(o)
	var out := fresh.slice(0, VISIBLE - (1 if not repeats.is_empty() else 0))
	for o in repeats + fresh.slice(out.size()):
		if out.size() >= VISIBLE:
			break
		if not o in out:
			out.append(o)
	return out


## "" when accepted, else the reason it was not.
func accept(id: String) -> String:
	if is_active(id):
		return "Already accepted."
	if active.size() >= MAX_ACTIVE:
		return "Two assignments are already active - complete or abandon one first."
	var ok := false
	for o in available():
		if o.id == id:
			ok = true
	if not ok:
		return "That assignment is not on offer."
	var prog := []
	for ob in offer(id).objectives:
		prog.append([])
	active.append({"id": id, "progress": prog, "bonus": false})
	return ""


## No penalty: the assignment returns to the offers with its progress dropped.
func abandon(id: String) -> bool:
	for i in active.size():
		if active[i].id == id:
			active.remove_at(i)
			return true
	return false


func objective_done(ob: Dictionary, keys: Array) -> bool:
	match String(ob.type):
		"species":
			return keys.size() >= int(ob.get("count", 1))
		"feature", "station":
			for k in ob.ids:
				if not k in keys:
					return false
			return true
		"recover":
			return keys.size() >= int(ob.get("count", 1))
	return false


## Record progress. `type`: species / feature / station / recover; `key`:
## species id, feature id, station id, sample kind. For "recover" the item
## counts towards one objective only, and the id of the assignment that took
## it is returned in "took" (else ""). "completed" lists the finished
## assignments: {id, title, reward, bonus, physical}.
func note(type: String, key: String) -> Dictionary:
	var took := ""
	var completed := []
	for a in active.duplicate():
		var o := offer(a.id)
		var changed := false
		for i in o.objectives.size():
			var ob: Dictionary = o.objectives[i]
			if ob.type != type:
				continue
			var keys: Array = a.progress[i]
			if objective_done(ob, keys):
				continue
			match type:
				"species":
					var ids: Array = ob.get("ids", [])
					if (ids.is_empty() and key in Journal.species_at(site)) or key in ids:
						if not key in keys:
							keys.append(key)
							changed = true
				"feature", "station":
					if key in ob.ids and not key in keys:
						keys.append(key)
						changed = true
				"recover":
					if took == "" and key in ob.kinds:
						keys.append(key)
						took = a.id
						changed = true
		if type == "species" and o.has("bonus") and key in o.bonus.ids:
			a.bonus = true
		if changed and is_complete(a):
			completed.append(_complete(a))
	return {"took": took, "completed": completed}


func is_complete(a: Dictionary) -> bool:
	var o := offer(a.id)
	for i in o.objectives.size():
		if not objective_done(o.objectives[i], a.progress[i]):
			return false
	return true


func _complete(a: Dictionary) -> Dictionary:
	var o := offer(a.id)
	var c := {"id": a.id, "title": o.title, "reward": reward_of(a.id), "bonus": int(o.bonus.reward) if a.bonus and o.has("bonus") else 0, "physical": o.get("physical", false)}
	active.erase(a)
	done[a.id] = int(done.get(a.id, 0)) + 1
	if c.physical:
		shipping.append({"id": c.id, "title": c.title, "reward": c.reward + c.bonus})
	return c


## Objective lines with ticks for an active assignment.
func progress_lines(a: Dictionary) -> Array:
	var o := offer(a.id)
	var out := []
	for i in o.objectives.size():
		var ob: Dictionary = o.objectives[i]
		var keys: Array = a.progress[i]
		var n := ""
		match String(ob.type):
			"species", "recover":
				n = "  %d / %d" % [mini(keys.size(), int(ob.get("count", 1))), int(ob.get("count", 1))]
			_:
				n = "  %d / %d" % [keys.size(), (ob.ids as Array).size()]
		out.append(["[x] " if objective_done(ob, keys) else "[ ] ", String(ob.text) + n])
	return out


func to_dict() -> Dictionary:
	return {"site": site, "active": active, "done": done, "shipping": shipping}


func from_dict(d: Dictionary, p_site: int) -> void:
	setup(p_site)
	if d.is_empty():
		return
	for a in d.get("active", []):
		if not offer(String(a.get("id", ""))).is_empty() and active.size() < MAX_ACTIVE:
			var prog: Array = a.get("progress", [])
			while prog.size() < offer(a.id).objectives.size():
				prog.append([])
			active.append({"id": String(a.id), "progress": prog, "bonus": bool(a.get("bonus", false))})
	var dn: Dictionary = d.get("done", {})
	for k in dn:
		done[k] = int(dn[k])
	shipping = (d.get("shipping", []) as Array).duplicate(true)
