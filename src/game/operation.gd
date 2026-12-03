class_name Operation
extends Node
## Operation 001 gameplay controller. Main builds the world; this node owns the
## shift: game time, the power model, equipment wear and tear, deliveries,
## the cabin CO2 level, the menus, the systems overview / inspection panels,
## the single autosave slot, and the research work: piloting the ROV, diving
## (100 m site), documenting organisms and the journal. Everything that happens is published as an
## `event` (EMMA and the HUD listen); nothing here is simulated in detail.

signal event(kind: String, data: Dictionary)

const GROUP_TITLES := {"power": "SUPPLEMENTAL POWER", "rov": "ROV AND WINCH", "scrubber": "LIFE SUPPORT  ·  CO2 SCRUBBER"}
const CO2_BASE := 820.0
const CO2_WARN := 2500.0
const CO2_ALARM := 5000.0

var main: Node            ## src/main/main.gd (no class_name)
var clock := GameClock.new()
var equipment := EquipmentSet.new()
var power := PowerSystem.new()
var site := Scenario.DEEP
var running := false
var co2 := CO2_BASE
var rov_out := false      ## the ROV is off its cradle (wear and tether in use)
var journal := Journal.new()
var rov: RovPilot
var diver: Diver
var mode := ""            ## "" on board, "rov" pilot view, "dive" diving
var emma: Emma
var silent := false       ## silent running
var overlay_on := false   ## biosignature overlay running (seated at the dome)
var journal_dir := "user://journal"
var menu: MainMenu
var panel: InfoPanel
var save_path := SaveGame.PATH
var _group := ""
var _sel := 0
var _autosave_t := 0.0
var _risk_seen := {}
var _supply_was := true
var _co2_warned := false
var _page := 0
var _photos := {}         ## path -> Texture2D
var _capturing := false
var _overlay_t := 0.0     ## seconds since the overlay was switched on
var _overlay_lv := 0.0
var _overlay_low := false
var _holo: Label3D
var _primary_was := true
var _co2_danger := false


func setup(p_main: Node) -> void:
	main = p_main
	menu = MainMenu.new()
	menu.name = "Menu"
	add_child(menu)
	panel = InfoPanel.new()
	panel.name = "InfoPanel"
	add_child(panel)
	menu.new_shift.connect(func(s: int) -> void: start_new(s))
	menu.continue_shift.connect(func() -> void: continue_saved())
	menu.resume.connect(resume)
	menu.save_and_menu.connect(func() -> void:
		save()
		open_main_menu())
	menu.quit_game.connect(func() -> void:
		if running or menu.mode == "pause":
			save()
		get_tree().quit())
	equipment.failed.connect(func(id: String) -> void: event.emit("equipment_failed", {"id": id}))
	equipment.delivered.connect(func(id: String) -> void: event.emit("delivery", {"id": id}))
	event.connect(_on_event)
	rov = main.rov
	diver = main.diver
	rov.event.connect(_on_rov_event)
	diver.event.connect(_on_dive_event)
	emma = Emma.new()
	emma.name = "EMMA"
	add_child(emma)
	emma.setup(self, main.hud)
	_build_holo()


# --- shift lifecycle ------------------------------------------------------------

func open_main_menu() -> void:
	running = false
	panel.hide_panel()
	var d := SaveGame.read(save_path)
	var info := ""
	if not d.is_empty():
		var c := GameClock.new()
		c.from_dict(d.get("clock", {}))
		info = "%s  ·  site %s" % [c.text().capitalize(), Scenario.get_data(int(d.get("site", 1))).key]
	menu.open_main(not d.is_empty(), info)


func start_new(p_site: int) -> void:
	menu.close()
	SaveGame.erase(save_path)
	_wipe_journal_photos()
	site = p_site
	clock = GameClock.new()
	_reset_state()
	await _enter_site()
	event.emit("shift_start", {})
	save()


func continue_saved() -> void:
	var d := SaveGame.read(save_path)
	if d.is_empty():
		return
	menu.close()
	site = int(d.get("site", Scenario.DEEP))
	_reset_state()
	clock.from_dict(d.get("clock", {}))
	equipment.from_dict(d.get("equipment", {}), site == Scenario.SHELF)
	power.from_dict(d.get("power", {}))
	co2 = float(d.get("co2", CO2_BASE))
	await _enter_site()
	_load_extra(d)
	_risk_seen.clear()
	for id in equipment.ids:
		_risk_seen[id] = equipment.risk_level(id)
	event.emit("shift_resume", {})


## Fresh state for the current site (a new shift, or before applying a save).
func _reset_state() -> void:
	equipment.setup(site == Scenario.SHELF)
	power = PowerSystem.new()
	power.setup(site == Scenario.SHELF)
	co2 = CO2_BASE
	rov_out = false
	journal = Journal.new()
	_photos.clear()
	_exit_modes()
	rov.replace_vehicle()
	set_overlay(false, true)
	if silent:
		toggle_silent(true)
	_co2_danger = false
	_co2_warned = false
	_risk_seen.clear()
	for id in equipment.ids:
		_risk_seen[id] = equipment.risk_level(id)


func _enter_site() -> void:
	if main.scenario != site or main.power_site == null:
		await main.set_scenario(site)
	_supply_was = power.supply_ok(equipment)
	running = true
	_autosave_t = 0.0
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_update_readouts()


func pause() -> void:
	if not running:
		return
	running = false
	panel.hide_panel()
	main.player.frozen = mode != ""
	menu.open_pause()


func resume() -> void:
	menu.close()
	running = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func save() -> bool:
	var d := {
		"site": site,
		"clock": clock.to_dict(),
		"equipment": equipment.to_dict(),
		"power": power.to_dict(),
		"co2": co2,
	}
	_save_extra(d)
	return SaveGame.write(d, save_path)


func _save_extra(d: Dictionary) -> void:
	d["journal"] = journal.to_dict()
	d["rov"] = rov.to_dict()
	d["silent"] = silent


func _load_extra(d: Dictionary) -> void:
	journal.from_dict(d.get("journal", {}))
	rov.from_dict(d.get("rov", {}))
	rov_out = rov.is_out()
	if bool(d.get("silent", false)) != silent:
		toggle_silent(true)


# --- per frame ------------------------------------------------------------------

func tick(dt: float) -> void:
	if not running:
		return
	rov.failed = equipment.is_failed("rov") or equipment.is_failed("rov_tether")
	rov.input_enabled = not panel.is_open()
	diver.input_enabled = not panel.is_open()
	rov.tick(dt)
	diver.tick(dt)
	rov_out = rov.is_out()
	_tick_overlay(dt)
	_tick_wildlife(dt)
	if mode == "rov":
		main.hud.feed_text(rov.hud_text(clock.text()))
	elif mode == "dive":
		main.hud.feed_text(diver.hud_text(clock.text()))
	_advance(clock.tick(dt))
	_autosave_t += dt
	if _autosave_t >= GameConfig.num("save", "autosave_seconds", 60.0):
		_autosave_t = 0.0
		save()
	_update_readouts()


## Equipment, power and life support over `hours` of game time; `idle` is an
## item taken out of service for the period (being serviced).
func _advance(hours: float, idle := "") -> void:
	var ops := operating()
	if idle != "":
		ops[idle] = false
	equipment.tick(hours, ops)
	power.primary = main.director.power > 0.5
	if power.primary != _primary_was:
		_primary_was = power.primary
		event.emit("primary_restored" if power.primary else "primary_lost", {})
	power.tick_hours(hours)
	equipment.update_deliveries(clock.minutes)
	# cabin CO2: rises with the scrubber down, settles back when it runs
	if equipment.is_failed("scrubber") or idle == "scrubber":
		co2 += 450.0 * hours
	else:
		co2 = move_toward(co2, CO2_BASE, 900.0 * hours)
	if co2 > CO2_WARN and not _co2_warned:
		_co2_warned = true
		event.emit("co2_high", {"ppm": co2})
	elif co2 < CO2_WARN * 0.8 and _co2_warned:
		_co2_warned = false
		_co2_danger = false
		event.emit("co2_normal", {"ppm": co2})
	if co2 > CO2_ALARM and not _co2_danger:
		_co2_danger = true
		event.emit("co2_danger", {"ppm": co2})
	main.sound.extra_alarm = co2 > CO2_ALARM
	for id in equipment.ids:
		var lvl := equipment.risk_level(id)
		if lvl > int(_risk_seen.get(id, 0)) and lvl < 3:
			event.emit("equipment_risk", {"id": id, "level": lvl})
		_risk_seen[id] = lvl
	var ok := power.supply_ok(equipment)
	if ok != _supply_was:
		_supply_was = ok
		event.emit("supply_restored" if ok else "supply_lost", {"reason": power.supply_fault(equipment)})


## Which tracked items are working right now.
func operating() -> Dictionary:
	return {equipment.supply_id(): power.connected, "power_tether": power.connected, "rov": rov_out, "rov_tether": rov_out, "scrubber": true}


func _update_readouts() -> void:
	RigData.clock_text = clock.text().substr(clock.text().find("  ") + 2) + ":00"
	RigData.day = clock.day()
	RigData.supply_text = ("%s %d KW" % [power.source_name().to_upper(), int(power.supply_kw(equipment))]) if power.supply_ok(equipment) else "OFFLINE (%s)" % power.supply_fault(equipment).to_upper()
	RigData.reserves = power.reserves
	RigData.co2 = co2
	var rows: Array = []
	for id in equipment.ids:
		var it := equipment.item(id)
		rows.append([String(it.name).to_upper(), float(it.wear), float(it.tear), equipment.risk_level(id)])
	RigData.systems_rows = rows
	main.motion.game_minutes = clock.minutes
	if main.power_site:
		var st := 0
		if not power.connected:
			st = -1
		elif not power.supply_ok(equipment):
			st = 2
		elif equipment.risk_level(equipment.supply_id()) >= 2:
			st = 1
		main.power_site.set_state(st)
	if panel.is_open():
		_refresh_panel()


# --- maintenance actions ------------------------------------------------------------

func _time_skip(hours: float, caption: String, idle := "") -> void:
	main.hud.transition("%s  ·  %s" % [caption, _hours_text(hours)])
	clock.advance_hours(hours)
	_advance(hours, idle)


func service(id: String) -> bool:
	if _blocked_by_rov(id) or _rov_lost_block(id):
		return false
	var nm: String = equipment.item(id).name
	var hrs := equipment.service(id)
	_time_skip(hrs, "Servicing the %s" % nm.to_lower(), id)
	event.emit("serviced", {"id": id})
	save()
	return true


func order(id: String) -> bool:
	if not equipment.order(id, clock.minutes):
		main.hud.show_status("A replacement is already ordered or on board.")
		event.emit("order_refused", {"id": id})
		return false
	event.emit("ordered", {"id": id, "days": equipment.delivery_days(id)})
	save()
	return true


func install(id: String) -> bool:
	if not equipment.item(id).part:
		main.hud.show_status("No replacement part on board. Order one first.")
		return false
	if _blocked_by_rov(id):
		return false
	var nm: String = equipment.item(id).name
	var hrs := equipment.install(id)
	if id == "rov" and rov.state == RovPilot.State.LOST:
		rov.replace_vehicle()
		nm = "ROV (replacement vehicle)"
	_time_skip(hrs, "Installing the new %s" % nm.to_lower(), id)
	event.emit("installed", {"id": id})
	save()
	return true


func _blocked_by_rov(id: String) -> bool:
	if rov_out and (id == "rov" or id == "rov_tether"):
		main.hud.show_status("Recover the ROV to its cradle first.")
		return true
	return false


func _rov_lost_block(id: String) -> bool:
	if id == "rov" and rov.state == RovPilot.State.LOST:
		main.hud.show_status("TETHYS is lost. Order a replacement vehicle and install it.")
		return true
	return false


func toggle_supply() -> void:
	power.connected = not power.connected
	main.hud.show_status("SUPPLEMENTAL POWER " + ("CONNECTED" if power.connected else "DISCONNECTED (playtest switch)"))
	main.sound.play("foley/breaker", main.player.global_position + Vector3(0, 1.2, 0), -6.0)
	_advance(0.0)
	_update_readouts()


## Playtest: let a few hours pass (deliveries, wear) without waiting.
func wait_hours(h: float) -> void:
	_time_skip(h, "Time passes")
	save()


static func _hours_text(h: float) -> String:
	if h < 1.0:
		return "%d min" % int(h * 60.0)
	return ("%.1f h" % h).replace(".0 h", " h")


# --- panels ------------------------------------------------------------------

func group_ids(g: String) -> Array:
	match g:
		"power":
			return [equipment.supply_id(), "power_tether"]
		"rov":
			return ["rov", "rov_tether"]
		"scrubber":
			return ["scrubber"]
	return []


func open_overview() -> void:
	_group = ""
	main.player.frozen = mode != ""
	panel.show_page("overview", "SYSTEMS OVERVIEW  ·  " + clock.text(), "", "")
	_refresh_panel()


func open_group(g: String) -> void:
	_group = g
	_sel = 0
	main.player.frozen = true
	panel.show_page("inspect:" + g, GROUP_TITLES.get(g, g.to_upper()), "", "")
	_refresh_panel()


func close_panel() -> void:
	panel.hide_panel()
	_group = ""
	main.player.frozen = mode != ""


func _refresh_panel() -> void:
	if panel.kind == "overview":
		panel.show_page("overview", "SYSTEMS OVERVIEW  ·  " + clock.text(), overview_text(), "[Tab] close    [T] let 6 hours pass (playtest)")
	elif panel.kind.begins_with("inspect:"):
		var ids := group_ids(_group)
		var hints := ("[1] / [2] select    " if ids.size() > 1 else "") + "[S] service    [O] order replacement    [I] install part"
		if _group == "power":
			hints += "\n[D] disconnect / restore supplemental power (playtest)"
		hints += "\n[E] / [Esc] close"
		panel.show_page(panel.kind, GROUP_TITLES.get(_group, ""), inspect_text(_group, _sel), hints)


static func _col(level: int) -> String:
	return ["#9fe8b8", "#ffd27a", "#ff8a5c", "#ff4a3a"][clampi(level, 0, 3)]


func overview_text() -> String:
	var t := "[b]POWER[/b]\n"
	t += "Primary bus          %s\n" % ("ONLINE   %d kW" % int(PowerSystem.PRIMARY_KW) if power.primary else "[color=#ff6a50]LOST - on reserves[/color]")
	var sup := power.supply_ok(equipment)
	t += "Supplemental         %s\n" % (("%s   %d kW" % [power.source_name().to_upper(), int(power.supply_kw(equipment))]) if sup else "[color=#ff6a50]OFFLINE (%s)[/color]" % power.supply_fault(equipment))
	t += "Emergency reserves   %d %%\n" % int(power.reserves)
	t += "Overlay reserve      %d s\n" % int(power.overlay)
	t += "\n[b]LIFE SUPPORT[/b]\n"
	t += "Cabin CO2            [color=%s]%d ppm[/color]\n" % [_col(0 if co2 < CO2_WARN else (2 if co2 < CO2_ALARM else 3)), int(co2)]
	t += "\n[b]EQUIPMENT[/b]                WEAR   TEAR\n"
	for id in equipment.ids:
		var it := equipment.item(id)
		var lvl := equipment.risk_level(id)
		t += "[color=%s]%-24s %3d %%  %3d %%[/color]  %s\n" % [_col(lvl), String(it.name).left(24), int(it.wear), int(it.tear), _short_rec(id)]
	var dl := ""
	for id in equipment.ids:
		var it := equipment.item(id)
		if float(it.due) >= 0.0:
			dl += "%s - arrives in %s\n" % [it.name, EquipmentSet.eta_text(float(it.due) - clock.minutes)]
		elif it.part:
			dl += "%s - part on board, ready to install\n" % it.name
	t += "\n[b]DELIVERIES[/b]\n" + (dl if dl != "" else "None pending\n")
	return t


func _short_rec(id: String) -> String:
	return {"service_now": "SERVICE NOW", "install": "INSTALL", "replace": "REPLACE", "service": "SERVICE", "none": ""}[equipment.recommendation(id)]


func inspect_text(g: String, sel: int) -> String:
	var t := ""
	var ids := group_ids(g)
	for i in ids.size():
		var id: String = ids[i]
		var it := equipment.item(id)
		var lvl := equipment.risk_level(id)
		t += ("[b]> %s[/b]\n" if i == sel else "  %s\n") % String(it.name).to_upper()
		t += "  Wear: [color=%s]%d %% - %s[/color]\n" % [_col(lvl), int(it.wear), equipment.wear_text(id)]
		t += "  Tear: %d %% - %s\n" % [int(it.tear), equipment.tear_text(id)]
		t += "  Recommendation: %s\n" % equipment.recommendation_text(id, clock.minutes)
		if float(it.due) < 0.0 and not it.part:
			t += "  Next delivery window: %s\n" % EquipmentSet.eta_text(equipment.delivery_days(id) * 1440.0)
		if lvl < 3 and operating().get(id, true):
			t += "  At current use: breakdown in about %s\n" % EquipmentSet.eta_text(equipment.hours_to_failure(id) * 60.0)
		t += "  Service time: %s\n\n" % _hours_text(float(it.cfg.service_hours))
	if g == "power":
		t += "Supplemental power: %s\n" % ("CONNECTED" if power.connected else "DISCONNECTED")
	if g == "scrubber":
		t += "Cabin CO2: %d ppm\n" % int(co2)
	if g == "rov":
		t += "Vehicle: %s\n" % {"stowed": "on the cradle", "launching": "launching", "out": "deployed", "returning": "returning", "recovering": "recovering", "lost": "[color=#ff6a50]LOST - order a replacement vehicle[/color]"}[rov.state_name()]
		t += "Samples returned this shift: %d\n" % journal.samples.size()
	return t


# --- input ------------------------------------------------------------------

## Keys for the menus and panels; true when the key was used here.
func handle_key(code: int) -> bool:
	if menu.is_open():
		if code == KEY_ESCAPE:
			if menu.manual_open():
				menu.close_manual()
			elif menu.mode == "pause":
				resume()
		return true
	if code == KEY_ESCAPE:
		if panel.is_open():
			close_panel()
		else:
			pause()
		return true
	if not running:
		return false
	if code == KEY_TAB:
		if panel.kind == "overview":
			close_panel()
		else:
			open_overview()
		return true
	if panel.kind == "overview" and code == KEY_T:
		wait_hours(6.0)
		return true
	if code == KEY_J:
		if panel.kind == "journal":
			close_panel()
		else:
			open_journal()
		return true
	if panel.kind == "journal":
		match code:
			KEY_W, KEY_UP:
				_page = maxi(0, _page - 1)
			KEY_S, KEY_DOWN:
				_page = mini(journal.page_count() - 1, _page + 1)
			KEY_E:
				close_panel()
				return true
			_:
				return mode != ""
		_show_journal_page()
		return true
	if code == KEY_Z:
		toggle_silent()
		return true
	if code == KEY_H and mode == "":
		toggle_overlay()
		return true
	if mode == "rov" and not panel.kind.begins_with("inspect:"):
		return _rov_key(code)
	if mode == "dive" and not panel.kind.begins_with("inspect:"):
		return _dive_key(code)
	if code == KEY_Q and mode == "":
		if main.player.seated:
			document(main.player.camera, "observation dome")
		else:
			main.hud.show_status("Document organisms from the dome seat, through the ROV camera or while diving.")
		return true
	if panel.kind.begins_with("inspect:"):
		var ids := group_ids(_group)
		match code:
			KEY_1, KEY_KP_1:
				_sel = 0
			KEY_2, KEY_KP_2:
				_sel = mini(1, ids.size() - 1)
			KEY_S:
				service(ids[_sel])
			KEY_O:
				order(ids[_sel])
			KEY_I:
				install(ids[_sel])
			KEY_D:
				if _group == "power":
					toggle_supply()
			KEY_E:
				close_panel()
			_:
				return false
		_refresh_panel()
		return true
	return false


## Interactable actions handled here ("panel:<group>", "manual").
func do_action(action: String) -> bool:
	if action.begins_with("panel:"):
		open_group(action.substr(6))
		main.sound.play("foley/button", main.player.global_position + Vector3(0, 1.2, 0), -8.0)
		return true
	if action == "manual":
		menu.open_manual_only()
		main.sound.play("foley/switch", main.player.global_position + Vector3(0, 1.2, 0), -12.0)
		return true
	match action:
		"rov_pilot":
			pilot()
			return true
		"winch":
			_porch_winch()
			return true
		"rov_lights":
			var lv := 0 if rov.light_level > 0 else 2
			rov._set_lights(lv)
			main.sound.play("foley/switch", main.player.global_position + Vector3(0, 1.2, 0), -8.0)
			main.hud.show_status("ROV LIGHTS " + ("ON" if lv > 0 else "OFF"))
			return true
		"airlock_cycle":
			if site == Scenario.SHELF:
				start_dive()
				return true
		"overlay":
			toggle_overlay()
			return true
		"silent":
			toggle_silent()
			return true
	return false


# --- events -> on-screen notices (EMMA speaks them in stage 3) -----------------

func _on_event(kind: String, data: Dictionary) -> void:
	var text := event_text(kind, data)
	if text != "":
		main.hud.show_status(text)


func event_text(kind: String, data: Dictionary) -> String:
	var nm: String = equipment.item(String(data.get("id", ""))).get("name", "")
	match kind:
		"equipment_risk":
			return "%s: wear %d %% - %s" % [nm.to_upper(), int(equipment.item(data.id).wear), equipment.wear_text(data.id).to_upper()]
		"equipment_failed":
			return "%s FAILED - service required" % nm.to_upper()
		"delivery":
			return "Replacement %s delivered - ready to install" % nm.to_lower()
		"ordered":
			return "Replacement %s ordered - delivery window %s" % [nm.to_lower(), EquipmentSet.eta_text(float(data.days) * 1440.0)]
		"serviced":
			return "%s serviced" % nm
		"installed":
			return "New %s installed" % nm.to_lower()
		"supply_lost":
			return "SUPPLEMENTAL POWER LOST (%s)" % String(data.get("reason", "")).to_upper()
		"supply_restored":
			return "Supplemental power restored"
		"co2_high":
			return "CABIN CO2 RISING - %d ppm - service the scrubber" % int(data.ppm)
		"rov_launching":
			return "ROV: winching TETHYS down through the moon pool"
		"rov_launched":
			return "TETHYS in the water  ·  tether %d m" % int(rov.tether.length)
		"rov_contact":
			return "ROV CONTACT (%s) - wear %d %%" % [String(data.get("what", "")), int(equipment.item("rov").wear)]
		"tether_snag":
			return "Tether lying over rock - snag point %d recorded" % int(data.get("snags", 1))
		"tether_warning":
			return "TETHER OBSTRUCTED - climb, or back up over the snag points"
		"tether_damage":
			return "TETHER DAMAGED - obstruction severe; free it now"
		"tether_cleared":
			return "Snag cleared  ·  %d left" % int(data.get("snags", 0))
		"tether_eased":
			return "Tether running clear again"
		"tether_limit":
			return "TETHER FULLY PAID OUT (%d m)" % int(rov.tether.length)
		"rov_depth_limit":
			return "ROV AT ITS DEPTH RATING (%d m)" % int(rov.rating)
		"rov_returning":
			return "ROV: returning along the tether" + (" - winch hauling" if data.get("failed", false) else "")
		"rov_recovered":
			var n: int = (data.get("samples", []) as Array).size()
			return "ROV at the moon pool, winching up" + ("  ·  %d sample%s logged" % [n, "" if n == 1 else "s"] if n > 0 else "")
		"rov_stowed":
			return "TETHYS secured on the cradle"
		"rov_lost":
			return "TETHER PARTED - TETHYS LOST" + ("  ·  %d samples lost with it" % int(data.samples) if int(data.get("samples", 0)) > 0 else "")
		"sample":
			return "Sample taken: %s  ·  basket %d / %d" % [Journal.SAMPLES[data.kind].name, rov.samples.size(), int(GameConfig.num("rov", "basket", 4.0))]
		"documented":
			var sp: Dictionary = Journal.SPECIES[data.id]
			return ("NEW JOURNAL ENTRY: %s (%s)" if data.get("new", false) else "Photographed again: %s (%s)") % [sp.name, sp.latin]
		"dive_start":
			return "Diving  ·  stay within %d m of the hatch  ·  [E] at the hatch to lock in" % int(diver.range_m)
		"dive_range":
			return "DIVE RANGE LIMIT - turn back towards the hatch"
		"dive_end":
			return "Back aboard"
		"silent_on":
			return "SILENT RUNNING  ·  floodlights off, red night lighting, machinery throttled"
		"silent_off":
			return "Silent running ended"
		"overlay_on":
			return "BIOSIGNATURE OVERLAY ONLINE  ·  reserve %d s" % int(power.overlay)
		"overlay_off":
			return "Biosignature overlay off  ·  reserve %d s" % int(power.overlay)
		"overlay_low":
			return "Overlay reserve low"
		"overlay_depleted":
			return "OVERLAY RESERVE DEPLETED" + ("  ·  recharging" if power.supply_ok(equipment) else "  ·  no recharge without supplemental power")
		"overlay_charged":
			return "Overlay reserve fully charged"
		"co2_danger":
			return "CABIN CO2 %d ppm - DANGER - service the scrubber" % int(data.ppm)
		"co2_normal":
			return "Cabin CO2 back to normal"
		"primary_lost":
			return "PRIMARY POWER LOST - essentials on the emergency reserves"
		"primary_restored":
			return "Primary power restored"
	return ""


# --- ROV ---------------------------------------------------------------------------

## The pilot station: launch if needed, then the full-screen camera.
func pilot() -> void:
	var err := rov.launch()
	if err != "":
		main.hud.show_status(err)
		if rov.state == RovPilot.State.LOST:
			event.emit("rov_unavailable", {})
		return
	mode = "rov"
	rov.piloting = true
	main.player.frozen = true
	rov.camera.make_current()
	main.hud.set_feed("rov")
	main.sound.play("foley/button", main.player.global_position + Vector3(0, 1.2, 0), -6.0)


func leave_pilot() -> void:
	if mode != "rov":
		return
	mode = ""
	rov.piloting = false
	main.player.frozen = false
	main.player.camera.make_current()
	main.hud.set_feed("")
	if rov.state == RovPilot.State.OUT:
		main.hud.show_status("Pilot view closed - TETHYS holds station")


## The winch control in the wet porch: launch without piloting, or recall.
func _porch_winch() -> void:
	var at: Vector3 = main.station.to_global(Station.BAY_C + Vector3(0, 1.8, 0))
	match rov.state:
		RovPilot.State.STOWED, RovPilot.State.LOST:
			var err := rov.launch()
			if err != "":
				main.hud.show_status(err)
				return
		RovPilot.State.OUT:
			rov.recall()
		_:
			return
	main.sound.play("foley/winch", at, -2.0)


func _rov_key(code: int) -> bool:
	match code:
		KEY_E:
			leave_pilot()
		KEY_F:
			var lv := rov.cycle_lights()
			main.sound.play("foley/switch", main.player.global_position, -10.0, "SFX", true)
			main.hud.show_status("ROV LIGHTS " + ["OFF", "LOW", "HIGH"][lv])
		KEY_R:
			if rov.state == RovPilot.State.OUT:
				rov.recall()
		KEY_G:
			_grab()
		KEY_Q:
			if rov.state == RovPilot.State.OUT or rov.state == RovPilot.State.RETURNING:
				document(rov.camera, "ROV camera")
		KEY_EQUAL, KEY_KP_ADD:
			rov.set_zoom(rov.zoom * 1.25)
		KEY_MINUS, KEY_KP_SUBTRACT:
			rov.set_zoom(rov.zoom / 1.25)
		KEY_F1, KEY_F12:
			return false
	return true


## Mouse wheel zoom on the ROV camera.
func rov_wheel(up: bool) -> void:
	rov.set_zoom(rov.zoom * (1.15 if up else 1.0 / 1.15))


func _grab() -> void:
	if rov.basket_full():
		main.hud.show_status("Sample basket full - recover the ROV [R]")
		return
	if not rov.grab(_take_sample):
		return
	main.sound.play("rov/servo", rov.body.global_position, -4.0, "SFX", true)


## What the claw closes on: a fragment of the catalogued colony in reach, a
## nodule on the abyssal plain, rock on an outcrop, or a sediment core.
func sample_kind_at(p: Vector3) -> String:
	var g: float = main.seabed.height(p.x, p.z)
	if p.y - g > 0.9:
		return ""
	for o in main.seabed.organisms:
		var q: Vector3 = o.pos
		if Vector2(q.x - p.x, q.z - p.z).length() < float(o.size) * 0.6 + 0.9:
			match String(o.id):
				"lophelia":
					return "lophelia"
				"glass_sponge":
					return "glass_sponge"
				"bamboo_coral":
					return "bamboo_coral"
	if main.seabed.rocky(p.x, p.z):
		return "rock"
	if site == Scenario.ABYSSAL and p.x < Seabed.TRENCH_X:
		return "nodule"
	return "sediment"


func _take_sample() -> void:
	var p := rov.claw_point()
	var kind := sample_kind_at(p)
	if kind == "":
		main.hud.show_status("Nothing in reach of the arm - settle closer to the bottom")
		return
	rov.samples.append({"kind": kind, "depth": site_depth_at(p), "time": clock.text()})
	main.sound.play("exterior/sediment", p, -6.0, "SFX", true)
	event.emit("sample", {"kind": kind})


func site_depth_at(p: Vector3) -> float:
	return RigData.depth - p.y


func _on_rov_event(kind: String, data: Dictionary) -> void:
	match kind:
		"rov_launching":
			main.sound.play("foley/winch", main.station.to_global(Station.BAY_C + Vector3(0, 1.8, 0)), -2.0)
		"rov_contact":
			equipment.add_wear("rov", GameConfig.num("rov", "collision_wear", 4.0))
			main.sound.play("exterior/sediment", rov.body.global_position, -2.0, "SFX", mode == "rov")
		"tether_damage":
			equipment.add_wear("rov_tether", GameConfig.num("rov", "tether_damage_wear", 20.0))
			equipment.add_tear("rov_tether", 5.0)
		"tether_warning", "tether_limit":
			main.sound.play("foley/button", main.player.global_position, -4.0, "SFX", true, 0.7)
		"rov_recovered":
			for smp in data.get("samples", []):
				journal.add_sample(String(smp.kind), float(smp.depth), String(smp.time), site)
			main.sound.play("foley/winch", main.station.to_global(Station.BAY_C + Vector3(0, 1.8, 0)), -2.0)
			save()
		"rov_stowed":
			save()
		"rov_lost":
			equipment.add_wear("rov_tether", 100.0)
			main.sound.play("radio/static", main.player.global_position, -6.0, "SFX", true)
			save()
	event.emit(kind, data)


# --- diving ------------------------------------------------------------------------

func hatch_outside() -> Vector3:
	return main.station.to_global(Station.BAY_C + Vector3(Station.BAY_R + 0.9, 0.7, 0.0))


func start_dive() -> void:
	if mode != "":
		return
	main.sound.play("foley/airlock_cycle", main.player.global_position, -2.0)
	_time_skip(0.25, "Suiting up  ·  flooding the diver lock")
	mode = "dive"
	main.player.frozen = true
	if main.player.torch.visible:
		main.player.toggle_torch()
	diver.enter(hatch_outside(), -PI * 0.5)
	main.hud.set_feed("dive")
	event.emit("dive_start", {})


func end_dive() -> void:
	if mode != "dive":
		return
	_time_skip(0.25, "Locking in  ·  out of the suit")
	diver.leave()
	mode = ""
	main.player.frozen = false
	main.player.place(Transform3D(Basis(Vector3.UP, PI * 0.5), main.station.to_global(Station.BAY_C + Vector3(0.9, 0.05, 0.55))))
	main.player.camera.make_current()
	main.hud.set_feed("")
	main.sound.play("foley/hatch_close", main.player.global_position + Vector3(0, 1, 0), -4.0)
	event.emit("dive_end", {})
	save()


func _dive_key(code: int) -> bool:
	match code:
		KEY_E:
			if diver.near_hatch():
				end_dive()
			else:
				main.hud.show_status("Swim back to the diver hatch (%d m) to lock in" % int(diver.distance_to_hatch()))
		KEY_F:
			var on := diver.toggle_lamp()
			main.hud.show_status("SUIT LAMP " + ("ON" if on else "OFF"))
		KEY_Q:
			document(diver.camera, "diving")
		KEY_F1, KEY_F12:
			return false
	return true


func _on_dive_event(kind: String, data: Dictionary) -> void:
	if kind == "dive_breath":
		main.sound.play("exterior/bubbles", data.pos, -16.0, "SFX", true, randf_range(0.9, 1.1))
		return
	event.emit(kind, data)


## Back to first person on board (new shift, menu).
func _exit_modes() -> void:
	if mode == "rov":
		leave_pilot()
	elif mode == "dive":
		diver.leave()
		mode = ""
		main.player.camera.make_current()
		main.hud.set_feed("")
	main.player.frozen = false


## The camera the world is seen through right now.
func view_camera() -> Camera3D:
	match mode:
		"rov":
			return rov.camera
		"dive":
			return diver.camera
	return null


# --- documenting and the journal --------------------------------------------------------

## The catalogued organism best centred in `cam`'s view and close enough to
## be recognisable; {} if none. In the dark it must be in the light (the
## floods from the dome, the ROV lights, the suit lamp), unless it glows.
func find_organism(cam: Camera3D, method: String) -> Dictionary:
	var o := cam.global_position
	var f := -cam.global_basis.z
	var daylight := site == Scenario.SHELF
	var reach := 26.0 if daylight else 18.0
	match method:
		"ROV camera":
			reach = minf(reach, 22.0) * rov.zoom * 0.6 + 4.0 if rov.light_level > 0 or daylight else 3.0
		"diving":
			reach = reach if (daylight or diver.lamp.visible) else 3.0
		_:
			reach = reach if (daylight or main.director.floods_on) else 4.0
	var half := deg_to_rad(cam.fov * 0.5) * 0.55
	var best := {}
	var best_s := INF
	var all: Array = main.life.organisms() + main.seabed.organisms
	for org in all:
		var v: Vector3 = org.pos - o
		var d := v.length()
		var r := reach * (2.0 if String(org.id) == "atolla" else 1.0)
		if d < 0.4 or d > r + float(org.size):
			continue
		var ang := f.angle_to(v) - atan2(float(org.size) * 0.5, d)
		if ang > half:
			continue
		var score := maxf(ang, 0.0) + d * 0.004
		if score < best_s:
			best_s = score
			best = org
	return best


## Q: photograph the view and enter the organism in the journal.
func document(cam: Camera3D, method: String) -> void:
	if _capturing:
		return
	var org := find_organism(cam, method)
	main.sound.play("foley/button", cam.global_position, -10.0, "SFX", true, 1.6)
	if org.is_empty():
		main.hud.show_status("Nothing catalogued in frame - centre the organism, get closer, light it")
		return
	var id := String(org.id)
	var n := int(journal.entries.get(id, {}).get("count", 0)) + 1
	var path := "%s/%s_%02d.png" % [journal_dir, id, n]
	_capturing = true
	var ok := await capture(path)
	_capturing = false
	var depth := RigData.depth - (org.pos as Vector3).y
	var first := journal.document(id, method, depth, clock.text(), path if ok else "")
	main.hud.flash()
	event.emit("documented", {"id": id, "new": first, "method": method})
	save()


## A real screenshot of the current view (without the overlays), saved as PNG.
func capture(path: String) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var hud_was: bool = main.hud.visible
	var panel_was := panel.visible
	main.hud.visible = false
	panel.visible = false
	await RenderingServer.frame_post_draw
	var img := main.get_viewport().get_texture().get_image()
	main.hud.visible = hud_was
	panel.visible = panel_was
	if img == null or img.is_empty():
		return false
	var w := 960
	img.resize(w, int(w * float(img.get_height()) / img.get_width()), Image.INTERPOLATE_BILINEAR)
	_photos.erase(path)
	return img.save_png(path) == OK


func _wipe_journal_photos() -> void:
	var dir := DirAccess.open(journal_dir)
	if dir == null:
		return
	for f in dir.get_files():
		if f.ends_with(".png"):
			dir.remove(f)
	_photos.clear()


func open_journal() -> void:
	_page = 0
	_group = ""
	main.player.frozen = true
	_show_journal_page()


func _show_journal_page() -> void:
	_page = clampi(_page, 0, journal.page_count() - 1)
	var title := "RESEARCH JOURNAL  ·  %d / %d species  ·  page %d / %d" % [journal.count(), Journal.SPECIES.size(), _page + 1, journal.page_count()]
	var body := ""
	if journal.count() == 0 and _page == 0:
		body = "No organisms documented yet.\n\nFrame an organism from the dome seat, through the ROV camera or while diving and press [Q].\n\n"
	body += "[b]%s[/b]\n%s" % [journal.page_title(_page), journal.page_text(_page)]
	panel.show_page("journal", title, body, "[W] / [S] browse    [J] / [Esc] close", _photo(journal.page_photo(_page)))


func _photo(path: String) -> Texture2D:
	if path == "":
		return null
	if not _photos.has(path):
		var img := Image.load_from_file(path)
		_photos[path] = ImageTexture.create_from_image(img) if img and not img.is_empty() else null
	return _photos[path]


# --- biosignature overlay ---------------------------------------------------------------

## The holographic readout in the dome glass, above the line of sight.
func _build_holo() -> void:
	_holo = Label3D.new()
	_holo.name = "OverlayReadout"
	_holo.font = RigProps.label_font()
	_holo.font_size = 40
	_holo.pixel_size = 0.0011
	_holo.outline_size = 0
	_holo.modulate = Color(0.45, 0.95, 1.0, 0.0)
	_holo.shaded = false
	_holo.double_sided = false
	_holo.layers = Station.LAYER_INT
	_holo.position = Station.DOME_C + Vector3(0.0, 0.66, 1.02)
	_holo.rotation = Vector3(-0.5, PI, 0.0)
	_holo.visible = false
	main.station.add_child(_holo)


## H, or the switch beside the dome seat. Works only seated at the dome.
func toggle_overlay() -> void:
	if overlay_on:
		set_overlay(false)
		return
	if not main.player.seated:
		main.hud.show_status("The biosignature overlay works through the dome glass: sit at the dome first.")
		return
	if power.overlay < 1.0:
		main.hud.show_status("Overlay reserve empty" + (" - recharging" if power.supply_ok(equipment) else " - it needs supplemental power to recharge"))
		return
	set_overlay(true)


func set_overlay(on: bool, quiet := false) -> void:
	if on == overlay_on:
		return
	overlay_on = on
	_overlay_t = 0.0
	if not quiet:
		main.sound.play("rov/servo", main.player.global_position, -16.0, "SFX", true, 1.5 if on else 1.1)
		event.emit("overlay_on" if on else "overlay_off", {})
	if on:
		_overlay_low = false


func _tick_overlay(dt: float) -> void:
	var supply := power.supply_ok(equipment)
	var was_full := power.overlay >= power.overlay_max - 0.01
	if overlay_on and (not main.player.seated or mode != ""):
		set_overlay(false)
	power.tick_overlay(dt, overlay_on, supply)
	if overlay_on:
		_overlay_t += dt
		if power.overlay <= 0.0:
			set_overlay(false, true)
			event.emit("overlay_depleted", {})
		elif power.overlay < 15.0 and not _overlay_low:
			_overlay_low = true
			event.emit("overlay_low", {})
	elif not was_full and power.overlay >= power.overlay_max - 0.01:
		event.emit("overlay_charged", {})
	# activation: a shimmer sweeps the glass, then the visualisation flickers in
	var target := 0.0
	var glass := 0.0
	if overlay_on:
		var t := _overlay_t
		target = clampf((t - 0.6) / 0.9, 0.0, 1.0)
		if t < 1.6:
			target *= 0.65 + 0.35 * absf(sin(t * 37.0))
		glass = clampf(1.0 - t / 2.2, 0.0, 1.0)
	_overlay_lv = move_toward(_overlay_lv, target, dt * (3.0 if overlay_on else 1.6))
	RenderingServer.global_shader_parameter_set("bio_overlay", _overlay_lv)
	RenderingServer.global_shader_parameter_set("bio_glass", glass)
	_holo.visible = _overlay_lv > 0.01
	if _holo.visible:
		var n := 0
		var cam := main.player.camera as Camera3D
		for o in main.life.organisms() + main.seabed.organisms:
			if (o.pos as Vector3).distance_to(cam.global_position) < 40.0 and (o.pos as Vector3).z > Station.BOW_Z:
				n += 1
		_holo.text = "BIOSIGNATURE OVERLAY  ·  SENSOR FUSION\n%d SIGNATURES  ·  RESERVE %d S" % [n, int(power.overlay)]
		_holo.modulate.a = 0.55 * _overlay_lv * (0.85 + 0.15 * sin(_overlay_t * 5.0))


# --- silent running and the wildlife ----------------------------------------------------

## Z, or the switch on the systems console.
func toggle_silent(quiet := false) -> void:
	silent = not silent
	main.director.set_silent(silent)
	main.sound.machinery_db = -14.0 if silent else 0.0
	if not quiet:
		main.sound.play("foley/breaker", main.player.global_position + Vector3(0, 1.2, 0), -10.0, "SFX", true)
		event.emit("silent_on" if silent else "silent_off", {})


func _tick_wildlife(dt: float) -> void:
	var life: MarineLife = main.life
	if life == null:
		return
	life.calm = move_toward(life.calm, 1.0 if silent else 0.0, dt * 0.05)
	life.floods = main.director.floods_on
	life.disturbers.clear()
	life.lure = Vector3.INF
	if rov.body.visible and rov.state != RovPilot.State.LOST:
		var p := rov.body.global_position
		if not silent or rov.light_level > 0:
			life.disturbers.append(p)
		if rov.light_level > 0 and rov.altitude() < 3.0:
			life.lure = p
	if mode == "dive":
		life.disturbers.append(diver.global_position)


## A large animal passing the rig (life's visitor cue).
func on_visitor(kind: String) -> void:
	if running:
		event.emit("visitor", {"kind": kind})
