class_name LogicChecks
extends RefCounted
## Operation 001: headless checks of the gameplay logic (no rendering).
## Part of `--smoke`; `--smoke=logic` runs only these. `ok` is
## func(condition: bool, label: String).

static func run(ok: Callable) -> void:
	_config(ok)
	_clock(ok)
	_equipment(ok)
	_power(ok)
	_save(ok)
	_tether(ok)
	_journal(ok)
	_emma(ok)


static func _config(ok: Callable) -> void:
	ok.call(GameConfig.num("rov", "tether_length", 0.0) == 150.0 and GameConfig.num("rov", "depth_rating", 0.0) == 6500.0, "config: tether 150 m, ROV rated 6,500 m")
	ok.call(GameConfig.num("time", "ratio", 0.0) == 10.0 and GameConfig.num("overlay", "seconds", 0.0) == 90.0, "config: time 1:10, overlay 90 s")
	ok.call(GameConfig.num("nope", "missing", 7.0) == 7.0, "config: missing keys fall back to defaults")


static func _clock(ok: Callable) -> void:
	var c := GameClock.new()
	var m0 := c.minutes
	var h := c.tick(60.0)
	ok.call(is_equal_approx(c.minutes - m0, 10.0) and is_equal_approx(h, 10.0 / 60.0), "clock: one real minute is ten game minutes")
	c.minutes = 0.0
	c.advance_hours(26.5)
	ok.call(c.day() == 2 and c.text() == "DAY 2  02:30", "clock: advancing time crosses days (%s)" % c.text())


static func _equipment(ok: Callable) -> void:
	var e := EquipmentSet.new()
	e.setup(false)
	ok.call(e.ids.size() == 5 and e.supply_id() == "heat_exchanger" and e.item("power_tether").name == "Thermal feed tether", "equipment: five tracked items, geothermal site")
	var s := EquipmentSet.new()
	s.setup(true)
	ok.call(s.supply_id() == "solar_platform" and s.item("power_tether").name == "Solar power umbilical", "equipment: solar platform at the shelf")
	ok.call(e.recommendation("heat_exchanger") == "replace" and e.risk_level("heat_exchanger") == 1, "equipment: worn heat exchanger -> replace, moderate risk")
	# tear alone never breaks anything, but speeds wear up
	var it := e.item("rov")
	it.wear = 10.0
	it.tear = 100.0
	ok.call(not e.is_failed("rov") and e.wear_rate("rov") > float(it.cfg.wear_rate) * 1.5, "equipment: tear causes no failure, raises the wear rate")
	var fails := [0]
	e.failed.connect(func(_id: String) -> void: fails[0] += 1)
	e.item("scrubber").wear = 99.0
	e.tick(1.0, {"rov": false, "rov_tether": false})
	ok.call(e.is_failed("scrubber") and fails[0] == 1 and e.risk_level("scrubber") == 3, "equipment: fails exactly at 100 % wear")
	var w_rov := float(e.item("rov").wear)
	ok.call(is_equal_approx(w_rov, 10.0), "equipment: idle items do not wear")
	e.item("heat_exchanger").tear = 95.0
	var hrs := e.service("scrubber")
	e.service("heat_exchanger")
	ok.call(hrs > 0.0 and float(e.item("scrubber").wear) == 0.0 and not e.is_failed("scrubber") and float(e.item("heat_exchanger").wear) == 0.0 and float(e.item("heat_exchanger").tear) == 95.0, "equipment: servicing restores wear fully, tear stays")
	ok.call(e.order("heat_exchanger", 0.0) and not e.order("heat_exchanger", 0.0), "equipment: one replacement order at a time")
	ok.call(e.update_deliveries(1440.0).is_empty() and e.update_deliveries(3.0 * 1440.0) == ["heat_exchanger"], "equipment: part arrives after the 3-day window")
	e.item("heat_exchanger").wear = 40.0
	e.install("heat_exchanger")
	ok.call(float(e.item("heat_exchanger").wear) == 0.0 and float(e.item("heat_exchanger").tear) == 0.0 and not e.item("heat_exchanger").part, "equipment: installing the replacement resets wear and tear")


static func _power(ok: Callable) -> void:
	var e := EquipmentSet.new()
	e.setup(false)
	var p := PowerSystem.new()
	ok.call(p.supply_ok(e) and p.supply_kw(e) > 0.0, "power: geothermal supply online")
	p.connected = false
	ok.call(not p.supply_ok(e) and p.supply_fault(e) == "disconnected", "power: disconnect switch takes the supply down")
	p.connected = true
	e.item("power_tether").wear = 100.0
	ok.call(not p.supply_ok(e) and p.supply_fault(e) == "tether failed", "power: failed feed tether takes the supply down")
	p.overlay = 10.0
	p.tick_overlay(5.0, true, true)
	var after_run := p.overlay
	p.tick_overlay(60.0, false, false)
	var no_supply := p.overlay
	p.tick_overlay(60.0, false, true)
	ok.call(is_equal_approx(after_run, 5.0) and is_equal_approx(no_supply, 5.0) and p.overlay > 20.0, "power: overlay drains in use, recharges only on supplemental power")
	p.primary = false
	p.tick_hours(2.0)
	ok.call(p.reserves < 100.0 and p.reserves > 50.0, "power: reserves drain only without primary (%d %%)" % int(p.reserves))


static func _save(ok: Callable) -> void:
	var path := "user://logic_check_save.json"
	var e := EquipmentSet.new()
	e.setup(false)
	e.item("rov").wear = 61.5
	e.order("scrubber", 100.0)
	var c := GameClock.new()
	c.advance_hours(30.0)
	ok.call(SaveGame.write({"site": 2, "clock": c.to_dict(), "equipment": e.to_dict()}, path), "save: written")
	var d := SaveGame.read(path)
	var e2 := EquipmentSet.new()
	e2.from_dict(d.get("equipment", {}), false)
	var c2 := GameClock.new()
	c2.from_dict(d.get("clock", {}))
	ok.call(int(d.site) == 2 and is_equal_approx(float(e2.item("rov").wear), 61.5) and float(e2.item("scrubber").due) > 0.0 and is_equal_approx(c2.minutes, c.minutes), "save: equipment, deliveries and time round-trip")
	SaveGame.erase(path)
	ok.call(not SaveGame.exists(path), "save: slot erased")


static func _tether(ok: Callable) -> void:
	var t := TetherModel.new()
	t.reset(Vector3.ZERO, Vector3(0, -2, 0))
	var p := Vector3(10, -4, 0)
	ok.call(is_equal_approx(t.path_length(p), Vector3(10, -4, 0).length()) and t.length == 150.0, "tether: path length from the anchor, 150 m")
	t.update(4.0, p, true)
	ok.call(t.snags.is_empty(), "tether: no check before the interval")
	var ev := t.update(1.5, p, true)
	ok.call(t.snags.size() == 1 and "snag" in ev, "tether: low over rock at a check -> snag point")
	ev = t.update(0.1, p + Vector3(0, -2, 0), false)
	ok.call(t.risk > 0.1 and t.risk < 0.35 and ev.is_empty(), "tether: descending after a snag builds risk (%d %%)" % int(t.risk * 100.0))
	ev = t.update(0.1, p + Vector3(0, -5, 0), false)
	ok.call(t.stage == 1 and "warning" in ev, "tether: obstruction warning")
	var climbed := t.risk
	t.update(0.1, p + Vector3(0, -3, 0), false)
	ok.call(t.risk < climbed, "tether: climbing eases the risk")
	# back away from the snag point and return to it: cleared
	t.update(0.1, p + Vector3(6, -3, 0), false)
	ev = t.update(0.1, p + Vector3(0.5, -0.5, 0), false)
	ok.call(t.snags.is_empty() and "cleared" in ev, "tether: backing up over the snag point clears it")
	t.reset(Vector3.ZERO, p)
	t.snags.append(p)
	t._armed = false
	var all: Array[String] = []
	for i in 40:
		all.append_array(t.update(0.05, p + Vector3(0, -0.5 * (i + 1), 0), false))
	ok.call("damage" in all and "parted" in all and t.stage == 3, "tether: further descent -> damage, then it parts")
	var far := TetherModel.new()
	far.reset(Vector3.ZERO, Vector3.ZERO)
	ok.call(far.free_length(Vector3(149, 0, 0)) > 0.0 and far.free_length(Vector3(151, 0, 0)) < 0.0, "tether: range limited by its length")


static func _journal(ok: Callable) -> void:
	ok.call(Journal.SPECIES.size() >= 12 and Journal.SPECIES.size() <= 16, "journal: %d catalogued species" % Journal.SPECIES.size())
	var per := [Journal.species_at(0).size(), Journal.species_at(1).size(), Journal.species_at(2).size()]
	ok.call(per[0] >= 4 and per[1] >= 4 and per[2] >= 4, "journal: species at every site %s" % [per])
	var j := Journal.new()
	ok.call(j.document("cod", "diving", 101.0, "DAY 1  07:00", "user://a.png") and not j.document("cod", "observation dome", 99.0, "DAY 1  08:00", "user://b.png"), "journal: first sighting is new, repeat is not")
	ok.call(int(j.entries.cod.count) == 2 and j.entries.cod.photo == "user://b.png" and j.entries.cod.method == "diving", "journal: repeat counts, keeps the first record, newest photo")
	ok.call(not j.document("kraken", "diving", 0.0, "", ""), "journal: only catalogued species")
	j.add_sample("nodule", 5942.0, "DAY 2  10:00", 2)
	var k := Journal.new()
	k.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	ok.call(k.count() == 1 and k.samples.size() == 1 and k.page_text(1).contains("Manganese nodule") and k.page_text(0).contains("Gadus morhua"), "journal: entries and samples round-trip, pages render")


static func _emma(ok: Callable) -> void:
	var n := Emma.FRAGMENTS.size()
	var chars := 0
	var bad := []
	for id in Emma.FRAGMENTS:
		chars += String(Emma.FRAGMENTS[id]).length()
		if not String(id).begins_with("EMMA_") or String(id).split("_").size() < 3:
			bad.append(id)
	ok.call(n >= 100 and n <= 130 and bad.is_empty(), "EMMA: %d fragments named EMMA_<Category>_<Name>, %d characters of script" % [n, chars])
	var missing := []
	for sp in Journal.SPECIES:
		if not Emma.FRAGMENTS.has("EMMA_Species_" + String(Emma.SPECIES.get(sp, "?"))):
			missing.append(sp)
	for id in Emma.EQUIP:
		if not Emma.FRAGMENTS.has("EMMA_Equipment_" + String(Emma.EQUIP[id])):
			missing.append(id)
	ok.call(missing.is_empty() and Emma.FRAGMENTS.has("EMMA_System_Offline"), "EMMA: every species and equipment item can be named; offline line present %s" % [missing])
	ok.call(Emma.text_of(["EMMA_Word_Warning", "EMMA_Equipment_Scrubber", "EMMA_Condition_Failed"]) == "Warning. The CO2 scrubber has failed.", "EMMA: fragments assemble into a sentence")
