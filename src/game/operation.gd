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
var economy := Economy.new()
var assignments := Assignments.new()
var logistics := Logistics.new()
var cargo: Array = []     ## O002: recovered items aboard awaiting shipment {kind, value, aid, time}
var _station_t := {}      ## monitoring station id -> seconds held in range (-1 = logged, re-arms when left)
var _comms_page := 0      ## comms console: 0 assignments, 1 store, 2 cargo, 3 ledger
var _comms_sel := 0
var rov_order := ""       ## O002 C: the pending vehicle order: "new", "loaner" or "" (overhaul kit)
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
	menu = main.menu
	panel = InfoPanel.new()
	panel.name = "InfoPanel"
	add_child(panel)
	menu.resume.connect(resume)
	menu.save_and_menu.connect(func() -> void:
		save()
		get_tree().reload_current_scene())    # back to the standalone title screen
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

## Verification only (screenshots): the title menu over the running world.
func open_main_menu() -> void:
	running = false
	panel.hide_panel()
	menu.open_main(not SaveGame.read(save_path).is_empty(), save_info(save_path))


## "Day 3 14:20  ·  site B" for the Continue button ("" without a save).
static func save_info(path: String) -> String:
	var d := SaveGame.read(path)
	if d.is_empty():
		return ""
	var c := GameClock.new()
	c.from_dict(d.get("clock", {}))
	return "Day %d  %s JST  ·  site %s" % [c.day(), c.hm(), Scenario.get_data(int(d.get("site", 1))).key]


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
	economy.setup()
	assignments.setup(site)
	logistics.setup(clock.minutes)
	cargo = []
	_station_t.clear()
	rov_order = ""
	_photos.clear()
	_exit_modes()
	rov.replace_vehicle()
	rov.set_loaner(false)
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
	main.station.set_breaker(power.connected)
	if main.geology:
		main.geology.set_taken({})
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
	d["economy"] = economy.to_dict()
	d["rov_order"] = rov_order
	d["assignments"] = assignments.to_dict()
	d["cargo"] = cargo
	d["logistics"] = logistics.to_dict()
	d["rare_taken"] = main.geology.taken if main.geology else {}
	d["silent"] = silent


func _load_extra(d: Dictionary) -> void:
	journal.from_dict(d.get("journal", {}))
	rov.from_dict(d.get("rov", {}))
	rov_out = rov.is_out()
	economy.from_dict(d.get("economy", {}))
	rov_order = String(d.get("rov_order", ""))
	rov.set_loaner(economy.lease)
	assignments.from_dict(d.get("assignments", {}), site)
	cargo = (d.get("cargo", []) as Array).duplicate(true)
	logistics.from_dict(d.get("logistics", {}), clock.minutes)
	if main.geology:
		main.geology.set_taken(d.get("rare_taken", {}))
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
	_tick_stations(dt)
	_tick_transport()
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
	for ev in logistics.update(clock.minutes, hours > 0.1):
		_logistics_event(ev)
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
	RigData.clock_text = clock.hm() + ":00"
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
	_launch_panel_status()
	if panel.is_open():
		_refresh_panel()


## OBS-009: the status window of the launch / recovery panel in the porch.
func _launch_panel_status() -> void:
	var p := rov.body.global_position
	match rov.state:
		RovPilot.State.STOWED:
			if rov.failed:
				main.station.set_launch_status("ROV FAULT\nservice before launch", Color(1.0, 0.45, 0.3))
			else:
				main.station.set_launch_status("ON CRADLE  ·  READY\nLAUNCH ▶", Color(0.4, 1.0, 0.55))
		RovPilot.State.LAUNCHING:
			main.station.set_launch_status("LAUNCHING\nwinch paying out", Color(1.0, 0.8, 0.4))
		RovPilot.State.OUT:
			main.station.set_launch_status("DEPLOYED  %d M TETHER\nRECOVER ▶" % int(rov.tether.path_length(p)), Color(0.4, 0.9, 1.0))
		RovPilot.State.RETURNING, RovPilot.State.RECOVERING:
			main.station.set_launch_status("RECOVERING\nwinch hauling in", Color(1.0, 0.8, 0.4))
		RovPilot.State.LOST:
			main.station.set_launch_status("NO VEHICLE\ntether parted", Color(1.0, 0.3, 0.25))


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


## O002 C: replacement parts are paid from the operation's funds. The CO2
## scrubber can always be ordered (an advance when the funds fall short);
## with the ROV lost or on lease the order is a whole vehicle (order_rov).
func order(id: String) -> bool:
	if _already_ordered(id):
		return false
	if id == "rov" and (rov.state == RovPilot.State.LOST or economy.lease):
		return order_rov(false)
	var it := equipment.item(id)
	var price := Economy.part_price(id)
	var what := "Replacement %s" % String(it.name).to_lower()
	var advance := false
	if id == "scrubber":
		advance = economy.spend_or_advance(price, what, clock.minutes) == "advance"
	elif not economy.spend(price, what, clock.minutes):
		_unaffordable(id, price)
		return false
	var eta := logistics.order_eta(clock.minutes)
	equipment.order(id, clock.minutes, eta)
	if id == "rov":
		rov_order = ""
	event.emit("ordered", {"id": id, "days": (eta - clock.minutes) / 1440.0, "price": price, "advance": advance})
	save()
	return true


## A replacement vehicle: a new ROV bought from the funds (this also ends a
## lease once installed) or, only when the ROV is lost, a free loaner ROV
## (30 % of payouts deducted while it is leased).
func order_rov(loaner: bool) -> bool:
	if _already_ordered("rov"):
		return false
	var price := 0
	if loaner:
		if rov.state != RovPilot.State.LOST:
			main.hud.show_status("A loaner ROV is provided only when the vehicle is lost.")
			return false
	else:
		price = int(Economy.num("new_rov"))
		if not economy.spend(price, "New ROV (work-class vehicle)", clock.minutes):
			_unaffordable("rov", price)
			return false
	var eta := logistics.order_eta(clock.minutes)
	equipment.order("rov", clock.minutes, eta)
	rov_order = "loaner" if loaner else "new"
	event.emit("ordered", {"id": "rov", "days": (eta - clock.minutes) / 1440.0, "price": price, "vehicle": rov_order})
	save()
	return true


func _already_ordered(id: String) -> bool:
	var it := equipment.item(id)
	if float(it.due) >= 0.0 or it.part:
		main.hud.show_status("A replacement is already ordered or on board.")
		event.emit("order_refused", {"id": id})
		return true
	return false


func _unaffordable(id: String, price: int) -> void:
	var t := "INSUFFICIENT FUNDS: %s needed, %s available" % [Economy.credits(price), Economy.credits(economy.balance)]
	if id == "rov" and rov.state == RovPilot.State.LOST:
		t += "  ·  [L] lease a loaner ROV instead"
	main.hud.show_status(t)
	event.emit("order_unaffordable", {"id": id, "price": price})


func install(id: String) -> bool:
	if not equipment.item(id).part:
		main.hud.show_status("No replacement part on board. Order one first.")
		return false
	if _blocked_by_rov(id):
		return false
	var nm: String = equipment.item(id).name
	var ev_data := {"id": id}
	var hrs := equipment.install(id)
	var label := "Installing the new %s" % nm.to_lower()
	if id == "rov" and (rov.state == RovPilot.State.LOST or rov_order != ""):
		rov.replace_vehicle()
		var loan := rov_order == "loaner"
		ev_data["vehicle"] = "loaner" if loan else "new"
		ev_data["lease_ended"] = economy.lease and not loan
		economy.lease = loan
		rov.set_loaner(loan)
		label = "Commissioning the loaner ROV" if loan else "Commissioning the new ROV"
		rov_order = ""
	_time_skip(hrs, label, id)
	event.emit("installed", ev_data)
	save()
	return true


func _blocked_by_rov(id: String) -> bool:
	if rov_out and (id == "rov" or id == "rov_tether"):
		main.hud.show_status("Recover the ROV to its cradle first.")
		return true
	return false


func _rov_lost_block(id: String) -> bool:
	if id == "rov" and rov.state == RovPilot.State.LOST:
		main.hud.show_status("The ROV is lost. [O] buy a new ROV (%s) or [L] lease a loaner (free; %d %% of payouts deducted)." % [Economy.credits(int(Economy.num("new_rov"))), int(Economy.num("lease_deduction") * 100.0)])
		return true
	return false


func toggle_supply() -> void:
	power.connected = not power.connected
	main.station.set_breaker(power.connected)
	main.hud.show_status("SUPPLEMENTAL POWER BREAKER 補助電源: " + ("ON - supply connected" if power.connected else "OFF - supply disconnected"))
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
	if panel.kind == "comms":
		_refresh_comms()
		return
	if panel.kind == "logistics":
		_refresh_logistics()
		return
	if panel.kind == "overview":
		panel.show_page("overview", "SYSTEMS OVERVIEW  ·  " + clock.text(), overview_text(), "[Tab] close    [T] let 6 hours pass (playtest)")
	elif panel.kind.begins_with("inspect:"):
		var ids := group_ids(_group)
		var hints := ("[1] / [2] select    " if ids.size() > 1 else "") + "[S] service    [O] order    [I] install    [E] / [Esc] close"
		if _group == "rov" and rov.state == RovPilot.State.LOST:
			hints += "\n[L] lease a loaner ROV (free; %d %% of payouts deducted while leased)" % int(Economy.num("lease_deduction") * 100.0)
		if _group == "power":
			hints += "\nDisconnect / restore: the yellow breaker 補助電源 in engineering (or [D] here)"
		panel.show_card(panel.kind, GROUP_TITLES.get(_group, ""), inspect_cards(_group, _sel), inspect_footer(_group), hints)


## OBS-005: the card data for the graphical inspection panel.
func inspect_cards(g: String, sel: int) -> Array:
	var out := []
	var ids := group_ids(g)
	for i in ids.size():
		var id: String = ids[i]
		var it := equipment.item(id)
		var lvl := equipment.risk_level(id)
		var ttf := "Out of service - service to restore" if lvl == 3 else ("Not in use" if not operating().get(id, true) else "In about %s at current use" % EquipmentSet.eta_text(equipment.hours_to_failure(id) * 60.0))
		var part := "Part on board - ready to install" if it.part else ("Ordered - arrives in %s" % EquipmentSet.eta_text(float(it.due) - clock.minutes) if float(it.due) >= 0.0 else ("Recommended (tear %d %%)" % int(it.tear) if equipment.needs_replacement(id) else "Not needed yet"))
		out.append({
			"name": it.name, "wear": it.wear, "tear": it.tear,
			"wear_moderate": it.cfg.wear_moderate, "wear_high": it.cfg.wear_high, "tear_replace": it.cfg.tear_replace,
			"risk": lvl, "rec": equipment.recommendation_text(id, clock.minutes), "rec_key": equipment.recommendation(id),
			"ttf": ttf, "part": part,
			"service": "takes %s" % _hours_text(float(it.cfg.service_hours)),
			"replace": replace_offer_text(id),
			"selected": i == sel,
		})
	return out


## Cost and delivery of a replacement part, as offered on the card.
func replace_offer_text(id: String) -> String:
	var price := Economy.part_price(id)
	var what := ""
	if id == "rov" and (rov.state == RovPilot.State.LOST or economy.lease):
		price = int(Economy.num("new_rov"))
		what = "new ROV "
	var note := ""
	if id == "scrubber" and not economy.can_afford(price):
		note = " (advance)"
	elif not economy.can_afford(price):
		note = " (funds short)"
	return "%s%s%s · next transport %s" % [what, Economy.credits(price), note, EquipmentSet.eta_text(logistics.order_eta(clock.minutes) - clock.minutes)]


func inspect_footer(g: String) -> Array:
	var f := [funds_line()]
	if g == "power":
		f.append("Supplemental power: %s   ·   breaker %s" % ["CONNECTED" if power.supply_ok(equipment) else "OFFLINE (%s)" % power.supply_fault(equipment), "ON" if power.connected else "OFF"])
	if g == "scrubber":
		f.append("Cabin CO2: %d ppm" % int(co2))
	if g == "rov":
		f.append("Vehicle: %s" % {"stowed": "on the cradle", "launching": "launching", "out": "deployed", "returning": "returning", "recovering": "recovering", "lost": "LOST - [O] buy a new ROV or [L] lease a loaner"}[rov.state_name()] + ("   ·   LOANER ROV (lease: %d %% of payouts deducted; buying a new ROV ends it)" % int(Economy.num("lease_deduction") * 100.0) if economy.lease else ""))
		if rov_order != "":
			f.append("On order: %s" % ("loaner ROV" if rov_order == "loaner" else "new ROV"))
		f.append("Samples returned this shift: %d" % journal.samples.size())
	return f


static func _col(level: int) -> String:
	return ["#9fe8b8", "#ffd27a", "#ff8a5c", "#ff4a3a"][clampi(level, 0, 3)]


## "Funds 40,000 cr" plus any advance and the lease.
func funds_line() -> String:
	var t := "Funds %s" % Economy.credits(economy.balance)
	if economy.owed > 0:
		t += "   ·   advance to repay %s" % Economy.credits(economy.owed)
	if economy.lease:
		t += "   ·   loaner ROV leased (-%d %% of payouts)" % int(Economy.num("lease_deduction") * 100.0)
	return t


func overview_text() -> String:
	var t := "[b]FUNDS[/b]\n%s\n" % funds_line()
	for e in economy.ledger.slice(-4):
		var a := int(e.amount)
		t += "  [color=%s]%10s[/color]  %s\n" % ["#9fe8b8" if a > 0 else ("#ffd27a" if a < 0 else "#8aa0a0"), ("+" if a > 0 else "") + Economy.credits(a) if a != 0 else "-", String(e.text).left(60)]
	if assignments.active.size() > 0:
		t += "\n[b]ASSIGNMENTS[/b]\n"
		for a in assignments.active:
			t += "%s\n" % assignments.offer(a.id).title
			for line in assignments.progress_lines(a):
				t += "  %s%s\n" % [String(line[0]).replace("[", "[lb]"), line[1]]
	t += "\n[b]POWER[/b]\n"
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
	t += "\n[b]DELIVERIES[/b]\n" + (dl if dl != "" else "None pending\n") + transport_text() + "\n"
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
	if mode == "cine":
		if code in [KEY_ESCAPE, KEY_SPACE]:
			main.cine.skip()
		return true
	if menu.is_open():
		if code == KEY_ESCAPE or (code == KEY_M and menu.mode == "manual"):
			if menu.manual_open():
				menu.close_manual()
			elif menu.mode == "pause":
				resume()
		elif menu.manual_open() and code in [KEY_Q, KEY_E]:
			menu.manual_page(-1 if code == KEY_Q else 1)
		return true
	if code == KEY_ESCAPE:
		if panel.is_open():
			close_panel()
		else:
			pause()
		return true
	if not running:
		return false
	if panel.kind == "comms":
		return _comms_key(code)
	if panel.kind == "logistics":
		return _logistics_key(code)
	if code == KEY_X and mode == "" and logistics.phase(clock.minutes) == "inbound":
		watch_arrival()
		return true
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
	if code == KEY_M and mode == "":
		open_schematic()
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
			KEY_L:
				if _group == "rov":
					order_rov(true)
			KEY_E:
				close_panel()
			_:
				return false
		_refresh_panel()
		return true
	return false


# --- O002 B: the comms console (assignments, store, cargo, ledger) -------------

const COMMS_PAGES := ["TASKS 任務", "STORE 購買", "CARGO 貨物", "LEDGER 収支"]


func open_comms(page := -1) -> void:
	if page >= 0:
		_comms_page = page
	_comms_sel = 0
	main.player.frozen = true
	panel.show_page("comms", "", "", "")
	_refresh_comms()


## The assignment list: active ones first, then the offers.
func comms_list() -> Array:
	var out := []
	for a in assignments.active:
		out.append({"id": a.id, "active": true, "a": a})
	for o in assignments.available():
		out.append({"id": o.id, "active": false})
	return out


func store_list() -> Array:
	var out := []
	for id in equipment.ids:
		out.append(id)
	return out


func _comms_key(code: int) -> bool:
	match code:
		KEY_1, KEY_2, KEY_3, KEY_4:
			_comms_page = code - KEY_1
			_comms_sel = 0
		KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4:
			_comms_page = code - KEY_KP_1
			_comms_sel = 0
		KEY_W, KEY_UP:
			_comms_sel = maxi(0, _comms_sel - 1)
		KEY_S, KEY_DOWN:
			_comms_sel += 1
		KEY_ENTER, KEY_KP_ENTER, KEY_A:
			if _comms_page == 0:
				var l := comms_list()
				if _comms_sel < l.size() and not l[_comms_sel].active:
					var err := assignments.accept(l[_comms_sel].id)
					if err != "":
						main.hud.show_status(err)
					else:
						event.emit("assignment_accepted", {"id": l[_comms_sel].id, "title": assignments.offer(l[_comms_sel].id).title})
						save()
		KEY_X:
			if _comms_page == 0:
				var l := comms_list()
				if _comms_sel < l.size() and l[_comms_sel].active:
					assignments.abandon(l[_comms_sel].id)
					main.hud.show_status("Assignment returned to the offers (no penalty): %s" % assignments.offer(l[_comms_sel].id).title)
					save()
		KEY_O:
			if _comms_page == 1:
				var l := store_list()
				if _comms_sel < l.size():
					order(l[_comms_sel])
		KEY_L:
			if _comms_page == 1:
				order_rov(true)
		KEY_R:
			main.sound.radio_call()
		KEY_E:
			close_panel()
			return true
		KEY_F1, KEY_F12:
			return false
		_:
			return true
	_refresh_comms()
	return true


func _refresh_comms() -> void:
	if panel.kind != "comms":
		return
	var tabs := ""
	for i in COMMS_PAGES.size():
		tabs += ("[color=#ffd27a][lb]%d %s][/color] " if i == _comms_page else "[color=#6f8a8a]%d %s[/color] ") % [i + 1, COMMS_PAGES[i]]
	var body := ""
	var hints := "[1]-[4] page    [W] / [S] select    [R] call topside    [E] / [Esc] close"
	match _comms_page:
		0:
			body = _comms_assignments()
			hints = "[Enter] accept    [X] abandon (no penalty)    " + hints
		1:
			body = _comms_store()
			hints = "[O] order the selected part" + ("    [L] lease a loaner ROV" if rov.state == RovPilot.State.LOST else "") + "    " + hints
		2:
			body = _comms_cargo()
		3:
			body = _comms_ledger()
	panel.show_page("comms", "COMMS CONSOLE 通信  ·  " + clock.text(), tabs + "\n" + funds_line() + "\n\n" + body, hints)


func _comms_assignments() -> String:
	var l := comms_list()
	_comms_sel = clampi(_comms_sel, 0, maxi(0, l.size() - 1))
	var t := ""
	if l.is_empty():
		t += "No assignments on offer at this site right now.\n"
	for i in l.size():
		var o := assignments.offer(l[i].id)
		var mark := ">" if i == _comms_sel else " "
		var tag := "[color=#8fe3ff]ACTIVE[/color]" if l[i].active else "offer "
		t += "%s %s  %-5s %s  [color=#9fe8b8]%s[/color]\n" % [mark, tag, o.id, String(o.title).left(28), Economy.credits(assignments.reward_of(o.id))]
	if assignments.shipping.size() > 0:
		t += "[color=#8aa0a0]%d completed, awaiting shipment (Cargo page)[/color]\n" % assignments.shipping.size()
	if l.size() > 0:
		var sel: Dictionary = l[_comms_sel]
		var o := assignments.offer(sel.id)
		t += "\n[b]%s  %s[/b]  ·  %s\n" % [o.title, o.get("jp", ""), AssignmentCatalog.TEMPLATES.get(o.template, "")]
		t += "[color=#8aa0a0]%s[/color]\n%s\n" % [o.contact, o.brief]
		if sel.active:
			for line in assignments.progress_lines(sel.a):
				t += ("[color=#9fe8b8]%s%s[/color]\n" if line[0] == "[x] " else "%s%s\n") % [line[0].replace("[", "[lb]"), line[1]]
		else:
			for ob in o.objectives:
				t += "  · %s\n" % ob.text
		var pay := "paid on completion" if not o.get("physical", false) else "paid when the items ship topside"
		t += "Reward %s, %s%s\n" % [Economy.credits(assignments.reward_of(o.id)), pay, "  ·  routine, repeatable" if o.get("repeatable", false) else ""]
		if o.has("bonus"):
			t += "[color=#8aa0a0]Bonus %s if seen: %s (never required)[/color]\n" % [Economy.credits(int(o.bonus.reward)), o.bonus.text]
	t += "\n[color=#6f8a8a]Active %d / %d  ·  no deadlines[/color]" % [assignments.active.size(), Assignments.MAX_ACTIVE]
	return t


func _comms_store() -> String:
	var l := store_list()
	_comms_sel = clampi(_comms_sel, 0, maxi(0, l.size() - 1))
	var t := "Replacement parts travel with the next transport.\n\n"
	for i in l.size():
		var id: String = l[i]
		var it := equipment.item(id)
		var state := ""
		if it.part:
			state = "on board"
		elif float(it.due) >= 0.0:
			state = "ordered"
		t += "%s %-26s %s  %s\n" % [">" if i == _comms_sel else " ", String(it.name).left(26), replace_offer_text(id), state]
	t += "\n[color=#8aa0a0]The CO2 scrubber can always be ordered: when the funds fall short the supplier advances it against future earnings.[/color]\n"
	if rov.state == RovPilot.State.LOST:
		t += "[color=#ffd27a]The ROV is lost: buy a new one (%s) or lease a loaner [L] (free; slower, dimmer, 2-sample basket, no zoom; %d %% of payouts deducted until you buy a new ROV).[/color]\n" % [Economy.credits(int(Economy.num("new_rov"))), int(Economy.num("lease_deduction") * 100.0)]
	elif economy.lease:
		t += "[color=#ffd27a]Loaner ROV on lease: ordering the ROV buys a new vehicle (%s) and ends the lease.[/color]\n" % Economy.credits(int(Economy.num("new_rov")))
	return t


func _comms_cargo() -> String:
	var t := "[b]Aboard, awaiting the next transport[/b]\n"
	if cargo.is_empty():
		t += "Nothing - recovered samples are listed here.\n"
	var total := 0
	for c in cargo:
		var k: Dictionary = Journal.SAMPLES.get(c.kind, {"name": c.kind})
		t += "  %-30s %10s%s\n" % [String(k.name).left(30), Economy.credits(int(c.value)), ("  for " + String(c.aid)) if String(c.aid) != "" else ""]
		total += int(c.value)
	for sh in assignments.shipping:
		t += "  [color=#9fe8b8]%-30s %10s[/color]  results\n" % [("%s %s" % [sh.id, sh.title]).left(30), Economy.credits(int(sh.reward))]
		total += int(sh.reward)
	t += "\nValue on shipment: %s%s\n" % [Economy.credits(total), "  (less %d %% while the loaner ROV is leased)" % int(Economy.num("lease_deduction") * 100.0) if economy.lease else ""]
	t += "\n" + transport_text()
	return t


func transport_text() -> String:
	var now := clock.minutes
	match logistics.phase(now):
		"docked":
			return "Transport TS-3 docked at bay 4 - leaves in %s. Load outbound cargo at the logistics panel in the wet porch." % EquipmentSet.eta_text(logistics.depart_at - now)
		"inbound":
			return "Transport TS-3 inbound - docking in %s." % EquipmentSet.eta_text(logistics.next_arrival - now)
	return "Next transport docks in %s (every %s)." % [EquipmentSet.eta_text(logistics.next_arrival - now), EquipmentSet.eta_text(logistics.interval())]


func _comms_ledger() -> String:
	var t := "Earned %s   ·   spent %s\n" % [Economy.credits(economy.earned), Economy.credits(economy.spent)]
	if economy.owed > 0:
		t += "Advance to repay from earnings: %s\n" % Economy.credits(economy.owed)
	t += "\n"
	for e in economy.ledger.slice(-16):
		var a := int(e.amount)
		var c := GameClock.new()
		c.minutes = float(e.t)
		t += "%-14s [color=%s]%11s[/color]  %s\n" % [c.text().left(14), "#9fe8b8" if a > 0 else ("#ffd27a" if a < 0 else "#8aa0a0"), (("+" if a > 0 else "") + Economy.credits(a)) if a != 0 else "-", String(e.text).left(34)]
	return t


# --- O002 D: the supply transport --------------------------------------------------

func _logistics_event(ev: String) -> void:
	match ev:
		"announce":
			main.sound.topside_message("Haldane, Meridian operations, Sato speaking. Transport TS-3 Wadatsumi is on its way down to you, docking at module bay four in about %d minutes. Over." % int(round((logistics.next_arrival - clock.minutes))))
			var free := mode == "" and not panel.is_open() and not menu.is_open()
			event.emit("transport_inbound", {"minutes": logistics.next_arrival - clock.minutes, "offer": free})
		"dock":
			main.sound.play("structure/groan", main.station.to_global(TransportVessel.dock_local()), -6.0)
			var n := 0
			for id in equipment.ids:
				if float(equipment.item(id).due) >= 0.0 and float(equipment.item(id).due) <= clock.minutes:
					n += 1
			event.emit("transport_docked", {"crates": n, "hours": (logistics.depart_at - clock.minutes) / 60.0})
		"depart":
			_ship()
	save()


## Departure: the loaded items and the completed physical assignments whose
## items have all left the rig are paid - once per sailing.
func _ship() -> void:
	if logistics.paid_trip >= logistics.trip:
		logistics.loaded = []
		return
	logistics.paid_trip = logistics.trip
	var total := 0
	for c in logistics.loaded:
		total += int(c.value)
	var paid := 0
	if total > 0:
		paid += economy.earn(total, "Shipment: %d item%s" % [logistics.loaded.size(), "" if logistics.loaded.size() == 1 else "s"], clock.minutes)
	for sh in assignments.shipping.duplicate():
		var waiting := false
		for c in cargo:
			if String(c.aid) == String(sh.id):
				waiting = true
		if not waiting:
			paid += economy.earn(int(sh.reward), "Assignment %s results: %s" % [sh.id, sh.title], clock.minutes)
			assignments.shipping.erase(sh)
	var n := logistics.loaded.size()
	logistics.loaded = []
	main.sound.play("structure/creak", main.station.to_global(TransportVessel.dock_local()), -8.0, "Exterior")
	event.emit("transport_departed", {"items": n, "paid": paid})


func _tick_transport() -> void:
	var now := clock.minutes
	var ph := logistics.phase(now)
	main.transport.set_state(ph, logistics.path_u(now))
	var parts := 0
	for id in equipment.ids:
		if equipment.item(id).part:
			parts += 1
	main.station.set_crates(parts)
	match ph:
		"docked":
			main.station.set_logistics_status("TS-3 DOCKED · LEAVES %s\nOUTBOUND %d · ABOARD %d" % [_clock_at(logistics.depart_at), logistics.loaded.size(), cargo.size()], Color(0.4, 1.0, 0.55))
		"inbound":
			main.station.set_logistics_status("TS-3 INBOUND\nDOCKING %s" % _clock_at(logistics.next_arrival), Color(1.0, 0.82, 0.42))
		_:
			main.station.set_logistics_status("NEXT TRANSPORT\nDAY %d %s" % [int(logistics.next_arrival / 1440.0) + 1, _clock_at(logistics.next_arrival)], Color(0.6, 0.8, 0.8))


static func _clock_at(minutes: float) -> String:
	var c := GameClock.new()
	c.minutes = minutes
	return c.hm()


## Optional exterior cinematic of the approach (offered, never forced).
## Waits (a short time skip) until the shuttle is in sight, then follows it
## to the dock. Esc / Space skip it; the shuttle docks either way.
func watch_arrival() -> void:
	if mode != "" or logistics.phase(clock.minutes) != "inbound":
		return
	close_panel()
	var start := logistics.next_arrival - logistics.approach()
	if clock.minutes < start:
		_time_skip((start - clock.minutes) / 60.0, "Waiting for the transport")
	var st: Station = main.station
	var d := TransportVessel.dock_local()
	var g := func(v: Vector3) -> Vector3: return st.to_global(d + v)
	var secs := logistics.approach() * 60.0 / maxf(GameConfig.num("time", "ratio", 10.0), 0.1)
	var shots := [
		# alongside the descending shuttle (its path is fixed), then the bay
		{"from": st.to_global(TransportVessel.path_point(false, smoothstep(0.0, 1.0, 0.12)) + Vector3(5.0, 1.5, 4.0)), "to": st.to_global(TransportVessel.path_point(false, smoothstep(0.0, 1.0, 0.4)) + Vector3(4.5, 1.0, 4.0)), "seconds": secs * 0.35},
		{"from": g.call(Vector3(6.0, 1.2, -5.0)), "to": g.call(Vector3(5.0, 0.6, 1.5)), "seconds": secs * 0.35},
		{"from": g.call(Vector3(2.8, 1.5, 3.2)), "to": g.call(Vector3(2.4, 1.1, 2.4)), "seconds": secs * 0.3 + 3.0},
	]
	mode = "cine"
	main.player.frozen = true
	main.hud.show_status("TRANSPORT ARRIVAL  ·  [Esc] / [Space] skip")
	main.cine.finished.connect(_cine_done, CONNECT_ONE_SHOT)
	main.cine.play(shots, main.transport, st.to_global(d))


func _cine_done() -> void:
	if mode == "cine":
		mode = ""
		main.player.frozen = panel.is_open()


func open_logistics() -> void:
	main.player.frozen = true
	panel.show_page("logistics", "", "", "")
	_refresh_logistics()


func _logistics_key(code: int) -> bool:
	var now := clock.minutes
	match code:
		KEY_L:
			if not logistics.docked():
				main.hud.show_status("No transport docked - outbound cargo is loaded while TS-3 is at bay 4.")
			elif cargo.is_empty():
				main.hud.show_status("Nothing aboard to ship.")
			else:
				logistics.loaded.append_array(cargo)
				main.hud.show_status("%d item%s loaded for shipment" % [cargo.size(), "" if cargo.size() == 1 else "s"])
				cargo = []
				main.sound.play("foley/winch", main.station.to_global(Station.BAY_C + Vector3(0, 1.0, 0)), -8.0)
				save()
		KEY_D:
			if logistics.dispatch(now):
				main.hud.show_status("TS-3 dispatched")
				for ev in logistics.update(now):
					_logistics_event(ev)
		KEY_E:
			close_panel()
			return true
		KEY_F1, KEY_F12:
			return false
	_refresh_logistics()
	return true


func _refresh_logistics() -> void:
	if panel.kind != "logistics":
		return
	var now := clock.minutes
	var t := transport_text() + "\n\n"
	var inbound := ""
	for id in equipment.ids:
		var it := equipment.item(id)
		if float(it.due) >= 0.0:
			inbound += "  %s  (%s)\n" % [it.name, "this transport" if absf(float(it.due) - logistics.next_arrival) < 1.0 else "arrives in " + EquipmentSet.eta_text(float(it.due) - now)]
	t += "[b]INBOUND[/b]\n" + (inbound if inbound != "" else "  Nothing ordered\n")
	var crates := 0
	for id in equipment.ids:
		if equipment.item(id).part:
			crates += 1
	if crates > 0:
		t += "  %d crate%s in the wet porch - install from the inspection panels\n" % [crates, "" if crates == 1 else "s"]
	t += "\n[b]OUTBOUND - LOADED[/b]\n"
	var tl := 0
	for c in logistics.loaded:
		t += "  %-30s %10s\n" % [String(Journal.SAMPLES.get(c.kind, {"name": c.kind}).name).left(30), Economy.credits(int(c.value))]
		tl += int(c.value)
	if logistics.loaded.is_empty():
		t += "  Nothing loaded\n"
	t += "\n[b]ABOARD THE RIG[/b]\n"
	var ta := 0
	for c in cargo:
		t += "  %-30s %10s\n" % [String(Journal.SAMPLES.get(c.kind, {"name": c.kind}).name).left(30), Economy.credits(int(c.value))]
		ta += int(c.value)
	if cargo.is_empty():
		t += "  Nothing\n"
	for sh in assignments.shipping:
		t += "  [color=#9fe8b8]Results %s %s  %s[/color]\n" % [sh.id, String(sh.title).left(22), Economy.credits(int(sh.reward))]
	t += "\nLoaded %s  ·  aboard %s%s\n" % [Economy.credits(tl), Economy.credits(ta), "  ·  loaner lease -%d %%" % int(Economy.num("lease_deduction") * 100.0) if economy.lease else ""]
	var hints := "[E] / [Esc] close"
	if logistics.docked():
		hints = "[L] load everything aboard    [D] dispatch now    " + hints
	panel.show_page("logistics", "LOGISTICS 物流  ·  BAY 4  ·  " + clock.text(), t, hints)


## OBS-006: the rig schematic page of the manual, with the operator marked.
func open_schematic() -> void:
	close_panel()
	menu.schematic.set_player(main.player.global_position, main.player.camera.global_rotation.y)
	menu.open_manual_only(menu.schematic_tab())


## Interactable actions handled here ("panel:<group>", "manual").
func do_action(action: String) -> bool:
	if action.begins_with("panel:"):
		open_group(action.substr(6))
		main.sound.play("foley/button", main.player.global_position + Vector3(0, 1.2, 0), -8.0)
		return true
	if action == "manual":
		menu.schematic.set_player(main.player.global_position, main.player.camera.global_rotation.y)
		menu.open_manual_only()
		main.sound.play("foley/switch", main.player.global_position + Vector3(0, 1.2, 0), -12.0)
		return true
	match action:
		"logistics":
			open_logistics()
			main.sound.play("foley/button", main.player.global_position + Vector3(0, 1.2, 0), -8.0)
			return true
		"radio":
			open_comms()
			main.sound.play("foley/button", main.player.global_position + Vector3(0, 1.2, 0), -8.0)
			return true
		"power_breaker":
			toggle_supply()
			return true
		"rov_pilot":
			pilot()
			return true
		"winch", "launch_panel":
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
			var cost := " (%s)" % Economy.credits(int(data.get("price", 0))) if int(data.get("price", 0)) > 0 else ""
			if data.get("advance", false):
				cost = " (%s, advanced against future earnings)" % Economy.credits(int(data.price))
			var thing := "Replacement %s" % nm.to_lower()
			match String(data.get("vehicle", "")):
				"new":
					thing = "New ROV"
				"loaner":
					thing = "Loaner ROV (free lease)"
			return "%s ordered%s - with the transport in %s" % [thing, cost, EquipmentSet.eta_text(float(data.days) * 1440.0)]
		"order_unaffordable":
			return ""
		"transport_inbound":
			return "TRANSPORT TS-3 INBOUND - docking at bay 4 in %d min" % int(data.minutes) + ("  ·  [X] watch the arrival" if data.get("offer", false) else "")
		"transport_docked":
			return "TS-3 DOCKED AT BAY 4" + ("  ·  %d crate%s unloaded to the wet porch" % [int(data.crates), "" if int(data.crates) == 1 else "s"] if int(data.crates) > 0 else "") + "  ·  outbound cargo: logistics panel (%s)" % _hours_text(float(data.hours))
		"transport_departed":
			return "TS-3 departed" + ("  ·  payment received %s" % Economy.credits(int(data.paid)) if int(data.paid) > 0 else "")
		"assignment_accepted":
			return "ASSIGNMENT ACCEPTED: %s" % data.title
		"assignment_progress":
			return "Assignment progress: %s" % {"species": "species photographed", "feature": "feature photographed", "station": "station reading logged"}.get(String(data.type), "objective")
		"assignment_complete":
			if data.physical:
				return "ASSIGNMENT COMPLETE: %s  ·  %s when the items ship topside" % [data.title, Economy.credits(int(data.reward))]
			return "ASSIGNMENT COMPLETE: %s  ·  +%s" % [data.title, Economy.credits(int(data.reward))]
		"feature_documented":
			return "Photographed: %s" % data.name
		"station_reading":
			return "STATION %s: reading logged  ·  %.2f °C" % [data.id, float(data.temp)]
		"gas_sample":
			return "Gas sampler: bottle filled (%s)  ·  %d / %d" % [Journal.SAMPLES[data.kind].name, rov.gas_count(), int(GameConfig.num("rov", "gas_bottles", 2.0))]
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
			if data.get("diver", false):
				return "Sample bagged: %s  ·  bag %d / %d" % [Journal.SAMPLES[data.kind].name, diver.bag.size(), int(GameConfig.num("dive", "samples", 2.0))]
			return "Sample taken: %s  ·  basket %d / %d" % [Journal.SAMPLES[data.kind].name, rov.basket_count(), rov.basket_size()]
		"documented":
			var sp: Dictionary = Journal.SPECIES[data.id]
			return ("NEW JOURNAL ENTRY: %s (%s)" if data.get("new", false) else "Photographed again: %s (%s)") % [sp.name, sp.latin]
		"dive_start":
			return "Diving  ·  stay within %d m of the hatch  ·  [E] at the hatch to lock in" % int(diver.range_m)
		"dive_range":
			return "DIVE RANGE LIMIT - turn back towards the hatch"
		"dive_end":
			return "Back aboard" + ("  ·  %d sample%s logged" % [int(data.samples), "" if int(data.samples) == 1 else "s"] if int(data.get("samples", 0)) > 0 else "")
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
		KEY_V:
			_gas_sample()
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
	if main.geology:
		var dep: String = main.geology.sample_at(p)
		if dep != "":
			return dep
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
	if kind in Journal.RARE_SAMPLES:
		main.geology.take_rare(kind)
	main.sound.play("exterior/sediment", p, -6.0, "SFX", true)
	event.emit("sample", {"kind": kind})


## O002 B: the ROV's gas sampler (two bottles per dive) at a seep or vent.
func _gas_sample() -> void:
	if rov.state != RovPilot.State.OUT:
		return
	if rov.gas_count() >= int(GameConfig.num("rov", "gas_bottles", 2.0)):
		main.hud.show_status("Both gas sampler bottles are full - recover the ROV [R]")
		return
	var p := rov.claw_point()
	var kind: String = main.geology.gas_at(p) if main.geology else ""
	if kind == "":
		main.hud.show_status("No gas source at the sampler nozzle - bring it within 2 m of a seep or vent orifice")
		return
	rov.samples.append({"kind": kind, "depth": site_depth_at(p), "time": clock.text(), "gas": true})
	main.sound.play("rov/servo", p, -4.0, "SFX", true, 0.8)
	main.sound.play("exterior/bubbles", p, -8.0, "SFX", true)
	event.emit("gas_sample", {"kind": kind})


## O002 B: a diver takes a sample by hand at a marked stake (100 m site).
func _dive_sample() -> void:
	var cap := int(GameConfig.num("dive", "samples", 2.0))
	if diver.bag.size() >= cap:
		main.hud.show_status("Sample bag full (%d) - lock in to bring them aboard" % cap)
		return
	var p := diver.global_position
	var kind: String = main.geology.sample_at(p - Vector3(0, 0.3, 0)) if main.geology else ""
	if kind == "":
		main.hud.show_status("No marked sampling location here - swim to a yellow stake and settle near the bottom")
		return
	diver.bag.append({"kind": kind, "depth": site_depth_at(p), "time": clock.text()})
	if kind in Journal.RARE_SAMPLES:
		main.geology.take_rare(kind)
	main.sound.play("exterior/sediment", p, -8.0, "SFX", true)
	event.emit("sample", {"kind": kind, "diver": true})


## Recovered samples come aboard: the sample log, the cargo awaiting the next
## transport (with their value) and the assignments.
func samples_aboard(list: Array) -> void:
	for smp in list:
		var kind := String(smp.kind)
		journal.add_sample(kind, float(smp.depth), String(smp.time), site)
		var r := assignments.note("recover", kind)
		cargo.append({"kind": kind, "value": Economy.item_value(kind, hash(String(smp.time) + kind + str(cargo.size()))), "aid": r.took, "time": String(smp.time)})
		_assignments_completed(r.completed)


func _assignments_completed(list: Array) -> void:
	for c in list:
		var total := int(c.reward) + int(c.bonus)
		if c.physical:
			event.emit("assignment_complete", {"id": c.id, "title": c.title, "reward": total, "physical": true})
		else:
			var net := economy.earn(total, "Assignment %s: %s" % [c.id, c.title], clock.minutes)
			event.emit("assignment_complete", {"id": c.id, "title": c.title, "reward": net, "physical": false})


## Note progress of a non-sample kind (species / feature / station).
func note_progress(type: String, key: String) -> void:
	var before := _progress_count()
	var r := assignments.note(type, key)
	if r.completed.is_empty() and _progress_count() > before:
		event.emit("assignment_progress", {"type": type, "key": key})
	_assignments_completed(r.completed)


func _progress_count() -> int:
	var n := 0
	for a in assignments.active:
		for keys in a.progress:
			n += (keys as Array).size()
	return n


## O002 B: monitoring stations log a reading when the ROV or the diver holds
## within 3 m for 3 seconds.
func _tick_stations(dt: float) -> void:
	if main.geology == null:
		return
	var at := Vector3.INF
	if mode == "rov" and rov.state == RovPilot.State.OUT:
		at = rov.body.global_position
	elif mode == "dive":
		at = diver.global_position
	for st in main.geology.stations():
		var id := String(st.id)
		var near := at != Vector3.INF and at.distance_to(st.pos) < 3.0
		var t := float(_station_t.get(id, 0.0))
		if not near:
			if t != 0.0 and (at == Vector3.INF or at.distance_to(st.pos) > 6.0):
				_station_t[id] = 0.0
			elif t > 0.0:
				_station_t[id] = 0.0
			continue
		if t < 0.0:
			continue
		t += dt
		_station_t[id] = t
		if t >= 3.0:
			_station_t[id] = -1.0
			main.sound.play("foley/button", st.pos, -6.0, "SFX", true, 1.4)
			event.emit("station_reading", {"id": id, "temp": _station_temp(id)})
			note_progress("station", id)
			save()


func _station_temp(id: String) -> float:
	var base: float = Scenario.get_data(site).get("temp", 2.0)
	return base + (0.35 if id == "M1" and site == Scenario.DEEP else 0.0) + fmod(clock.minutes * 0.0007 + id.hash() % 7 * 0.013, 0.08)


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
		"tether_snag", "tether_strain":
			# O002 feedback: the cable groans as it takes up strain (heard on the feed)
			var strain := float(data.get("strain", 0.1))
			main.sound.play("structure/creak", rov.body.global_position, lerpf(-12.0, -2.0, strain), "SFX", mode == "rov", lerpf(1.25, 0.8, strain))
		"rov_recovered":
			samples_aboard(data.get("samples", []))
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
	var bag := diver.bag.duplicate()
	diver.bag = []
	diver.leave()
	mode = ""
	main.player.frozen = false
	main.player.place(Transform3D(Basis(Vector3.UP, PI * 0.5), main.station.to_global(Station.BAY_C + Vector3(0.9, 0.05, 0.55))))
	main.player.camera.make_current()
	main.hud.set_feed("")
	main.sound.play("foley/hatch_close", main.player.global_position + Vector3(0, 1, 0), -4.0)
	event.emit("dive_end", {"samples": bag.size()})
	samples_aboard(bag)
	save()


func _dive_key(code: int) -> bool:
	match code:
		KEY_E:
			if diver.near_hatch():
				end_dive()
			else:
				main.hud.show_status("Swim back to the diver hatch (%d m) to lock in" % int(diver.distance_to_hatch()))
		KEY_G:
			_dive_sample()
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


func _reach(method: String) -> float:
	var daylight := site == Scenario.SHELF
	var reach := 26.0 if daylight else 18.0
	match method:
		"ROV camera":
			return minf(reach, 22.0) * rov.zoom * 0.6 + 4.0 if rov.light_level > 0 or daylight else 3.0
		"diving":
			return reach if (daylight or diver.lamp.visible) else 3.0
	return reach if (daylight or main.director.floods_on) else 4.0


func _view_score(cam: Camera3D, org: Dictionary) -> float:
	var v: Vector3 = org.pos - cam.global_position
	return maxf((-cam.global_basis.z).angle_to(v) - atan2(float(org.size) * 0.5, v.length()), 0.0) + v.length() * 0.004


## O002 B: a geological feature in frame (for the survey assignments).
func find_feature(cam: Camera3D, method: String) -> Dictionary:
	if main.geology == null:
		return {}
	var reach := _reach(method)
	var half := deg_to_rad(cam.fov * 0.5) * 0.6
	var best := {}
	for f in main.geology.features():
		var v: Vector3 = f.pos - cam.global_position
		var d := v.length()
		if d > reach + float(f.size):
			continue
		var ang := (-cam.global_basis.z).angle_to(v) - atan2(float(f.size) * 0.5, d)
		if ang > half:
			continue
		var sc := maxf(ang, 0.0) + d * 0.004
		if best.is_empty() or sc < float(best.score):
			best = f.duplicate()
			best.score = sc
	return best


## Q: photograph the view and enter the organism in the journal.
func document(cam: Camera3D, method: String) -> void:
	if _capturing:
		return
	var org := find_organism(cam, method)
	main.sound.play("foley/button", cam.global_position, -10.0, "SFX", true, 1.6)
	var feat := find_feature(cam, method)
	if not feat.is_empty() and (org.is_empty() or float(feat.score) < _view_score(cam, org)):
		main.hud.flash()
		event.emit("feature_documented", {"id": feat.id, "name": feat.name})
		note_progress("feature", String(feat.id))
		save()
		return
	if org.is_empty():
		main.hud.show_status("Nothing catalogued in frame - centre the organism or feature, get closer, light it")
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
	if first:
		var rare := id in ["minke", "sixgill"]
		var pay := int(Economy.num("rare_wildlife" if rare else "new_species"))
		if pay > 0:
			economy.earn(pay, ("Rare discovery: %s" if rare else "Catalogue contribution: %s") % Journal.SPECIES[id].name, clock.minutes)
	note_progress("species", id)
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
	if not main.deck.shutters_open():
		main.hud.show_status("The viewport shutters are not open yet: the overlay needs the open dome.")
		event.emit("overlay_shutters", {})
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
	if overlay_on and (not main.player.seated or mode != "" or not main.deck.shutters_open()):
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
