class_name RigData
extends RefCounted
## Shared live values for the rig's displays (set by Main / LightingDirector /
## Soundscape; read by DisplayPanel). Prototype data only: no simulation.

static var depth := 1500.0
static var water_temp := 2.6
static var altitude := 3.1
static var heading := 214.0
static var power := 1.0
static var clock := 0.0
static var sonar_range := 100
static var rov_deployed := false
static var tether_out := 0.0
static var rov_state := "STOWED"
static var rov_depth := 0.0
static var rov_heading := 0.0
static var radio_active := false
static var sample_id := "B-0417"
static var site_code := "B2"
static var position_text := "N 12 31.8  W 041 07.2"
# Operation 001: the shift's state for the systems console
static var clock_text := ""
static var day := 1
static var supply_text := ""
static var reserves := 100.0
static var co2 := 820.0
static var systems_rows: Array = []    ## [name, wear, tear, risk level]
static var log_lines: Array[String] = ["LINK ESTABLISHED", "DIVE LOG OPEN"]


static func log_line(s: String) -> void:
	log_lines.append(s)
	if log_lines.size() > 30:
		log_lines.remove_at(0)
