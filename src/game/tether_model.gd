class_name TetherModel
extends RefCounted
## Operation 001: the ROV tether as an approximation, not a cable simulation.
## Every few seconds the rig checks whether the ROV is working low over rock;
## such places become snag points the tether is assumed to lie across. Going
## deeper than the vehicle has been since the tether snagged builds up
## obstruction risk (more snags, faster); climbing eases it and backing up
## over the last snag point clears that snag. Risk thresholds give a warning,
## then tether damage, then the tether parts. The path anchor -> snags -> ROV
## is also what limits the range (tether length).

var anchor := Vector3.ZERO
var length := 150.0
var snags: Array[Vector3] = []
var risk := 0.0
var stage := 0                  ## 0 clear, 1 warning, 2 damaged, 3 parted
var _check_t := 0.0
var _ref_y := 0.0               ## deepest point since the last snag (y)
var _last_y := 0.0
var _armed := false             ## the ROV has moved off the last snag point
var _cfg := {}


func _init() -> void:
	length = GameConfig.num("rov", "tether_length", 150.0)
	for k in ["check_seconds", "snag_risk", "risk_warning", "risk_damage", "risk_loss", "clear_radius", "ascent_relief", "max_snags"]:
		_cfg[k] = GameConfig.num("rov", k, {"check_seconds": 5.0, "snag_risk": 0.08, "risk_warning": 0.35, "risk_damage": 0.65, "risk_loss": 1.0, "clear_radius": 3.0, "ascent_relief": 0.5, "max_snags": 8.0}[k])


## A fresh tether paid out from `p_anchor` with the ROV at `rov_pos`.
func reset(p_anchor: Vector3, rov_pos: Vector3) -> void:
	anchor = p_anchor
	snags.clear()
	risk = 0.0
	stage = 0
	_check_t = 0.0
	_ref_y = rov_pos.y
	_last_y = rov_pos.y
	_armed = false


func path_length(rov_pos: Vector3) -> float:
	var d := 0.0
	var p := anchor
	for s in snags:
		d += p.distance_to(s)
		p = s
	return d + p.distance_to(rov_pos)


func free_length(rov_pos: Vector3) -> float:
	return length - path_length(rov_pos)


## Advance by dt with the ROV at `pos`; `rocky_here` is true when the ROV is
## low over rock. Returns the events: "snag", "cleared", "warning", "eased",
## "damage", "parted".
func update(dt: float, pos: Vector3, rocky_here: bool) -> Array[String]:
	var ev: Array[String] = []
	if stage == 3:
		return ev
	# periodic terrain check
	_check_t += dt
	if _check_t >= float(_cfg.check_seconds):
		_check_t = 0.0
		if rocky_here and snags.size() < int(_cfg.max_snags) and (snags.is_empty() or snags[-1].distance_to(pos) > float(_cfg.clear_radius) * 1.5):
			snags.append(pos)
			_armed = false
			_ref_y = pos.y
			ev.append("snag")
	# corrective manoeuvre: back up over the last snag point to free it
	if not snags.is_empty():
		var d := pos.distance_to(snags[-1])
		if d > float(_cfg.clear_radius):
			_armed = true
		elif _armed and d < float(_cfg.clear_radius) * 0.6:
			snags.pop_back()
			_armed = true   # the previous snag is behind us already
			risk = maxf(0.0, risk - 0.2)
			_ref_y = pos.y
			ev.append("cleared")
	if not snags.is_empty():
		if pos.y < _ref_y:
			risk += (_ref_y - pos.y) * float(_cfg.snag_risk) * sqrt(float(snags.size()))
			_ref_y = pos.y
		elif pos.y > _last_y:
			risk = maxf(0.0, risk - (pos.y - _last_y) * float(_cfg.snag_risk) * float(_cfg.ascent_relief))
	else:
		risk = maxf(0.0, risk - dt * 0.02)
		_ref_y = pos.y
	_last_y = pos.y
	# thresholds
	if risk >= float(_cfg.risk_loss):
		stage = 3
		ev.append("parted")
	elif risk >= float(_cfg.risk_damage) and stage < 2:
		stage = 2
		ev.append("damage")
	elif risk >= float(_cfg.risk_warning) and stage < 1:
		stage = 1
		ev.append("warning")
	elif risk < float(_cfg.risk_warning) * 0.8 and stage in [1, 2]:
		stage = 0
		ev.append("eased")
	return ev


## Remove the most recent snag (the autopilot backing out along the tether).
func clear_last() -> void:
	if not snags.is_empty():
		snags.pop_back()
		risk = maxf(0.0, risk - 0.2)


## O002: 0..1 share of the way to parting (feedback only; the model is unchanged).
func strain() -> float:
	return clampf(risk / float(_cfg.risk_loss), 0.0, 1.0)


## A text gauge for the pilot overlay, e.g. "[######----]".
func strain_bar(cells := 10) -> String:
	var n := int(round(strain() * cells))
	return "[" + "#".repeat(n) + "-".repeat(cells - n) + "]"


## O002: what the pilot should do now (empty when the tether runs clear).
## Distance and bearing are to the most recent snag point.
func advice(rov_pos: Vector3) -> String:
	if stage == 3 or snags.is_empty():
		return ""
	var s := snags[-1]
	var d := Vector3(s.x - rov_pos.x, 0.0, s.z - rov_pos.z)
	var brg := fposmod(rad_to_deg(atan2(d.x, -d.z)), 360.0)
	var what := "climb, or back up over snag %d" % snags.size()
	if stage >= 2:
		what = "FREE IT NOW: back up over snag %d" % snags.size()
	elif stage == 0:
		what = "avoid descending; back up over snag %d to free it" % snags.size()
	return "%s  ·  %d M AWAY, BEARING %03d°" % [what, int(rov_pos.distance_to(s)), int(brg)]


func risk_text() -> String:
	if stage == 3:
		return "PARTED"
	if risk >= float(_cfg.risk_damage):
		return "SEVERE"
	if risk >= float(_cfg.risk_warning):
		return "OBSTRUCTED"
	if not snags.is_empty():
		return "SNAGGED"
	return "CLEAR"


func to_dict() -> Dictionary:
	var s := []
	for p in snags:
		s.append([p.x, p.y, p.z])
	return {"anchor": [anchor.x, anchor.y, anchor.z], "snags": s, "risk": risk, "stage": stage, "ref_y": _ref_y}


func from_dict(d: Dictionary) -> void:
	var a: Array = d.get("anchor", [0, 0, 0])
	anchor = Vector3(a[0], a[1], a[2])
	snags.clear()
	for s in d.get("snags", []):
		snags.append(Vector3(s[0], s[1], s[2]))
	risk = float(d.get("risk", 0.0))
	stage = int(d.get("stage", 0))
	_ref_y = float(d.get("ref_y", 0.0))
	_last_y = _ref_y
	_armed = true
