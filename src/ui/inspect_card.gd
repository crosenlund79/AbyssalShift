class_name InspectCard
extends Control
## OBS-005: graphical equipment inspection card. Draws one block per item:
## name and status chip, wear and tear bars with their thresholds, risk
## level, recommendation, time to breakdown, and the service / replacement
## actions with their time, cost and delivery. The caller (Operation) builds
## the item dictionaries; the card only draws them.
##
## item: {name, wear, tear, wear_moderate, wear_high, tear_replace, risk
##        (0 low .. 3 failed), rec, rec_key, ttf, service, replace, part,
##        selected}
## footer: extra lines below the items (state of the group).

const RISK_COL := [Color(0.55, 0.92, 0.66), Color(1.0, 0.82, 0.42), Color(1.0, 0.52, 0.32), Color(1.0, 0.27, 0.2)]
const RISK_NAME := ["LOW RISK", "MODERATE RISK", "HIGH RISK", "FAILED"]
const TEXT := Color(0.84, 0.9, 0.87)
const DIM := Color(0.5, 0.6, 0.6)
const KEY := Color(1.0, 0.85, 0.5)

var items: Array = []
var footer: Array = []


func set_items(p_items: Array, p_footer: Array = []) -> void:
	items = p_items
	footer = p_footer
	queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	var w := size.x
	var y := 4.0
	for it in items:
		var sel: bool = it.get("selected", false)
		var risk: int = clampi(int(it.risk), 0, 3)
		var rc: Color = RISK_COL[risk]
		var h := 196.0 if sel else 70.0
		draw_rect(Rect2(0, y, w, h), Color(0.03, 0.07, 0.08, 0.9 if sel else 0.55))
		draw_rect(Rect2(0, y, 4, h), rc)
		if sel:
			draw_rect(Rect2(0, y, w, h), Color(0.35, 0.7, 0.65, 0.7), false, 1.0)
		# title and status chip
		draw_string(font, Vector2(14, y + 22), String(it.name).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, w - 150, 16, TEXT)
		var chip: String = RISK_NAME[risk]
		var cw := font.get_string_size(chip, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 16.0
		draw_rect(Rect2(w - cw - 10, y + 8, cw, 20), Color(rc, 0.22))
		draw_rect(Rect2(w - cw - 10, y + 8, cw, 20), rc, false, 1.0)
		draw_string(font, Vector2(w - cw - 2, y + 23), chip, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, rc)
		# bars
		var bx := 70.0
		var bw := w - bx - 70.0
		_bar(font, Vector2(14, y + 42), bx, bw, "WEAR", float(it.wear), [float(it.wear_moderate), float(it.wear_high)], rc)
		var tc: Color = RISK_COL[1] if float(it.tear) >= float(it.tear_replace) else Color(0.55, 0.75, 0.9)
		_bar(font, Vector2(14, y + 62), bx, bw, "TEAR", float(it.tear), [float(it.tear_replace)], tc)
		if sel:
			var ly := y + 92.0
			draw_string(font, Vector2(14, ly), "Recommendation", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, DIM)
			draw_string(font, Vector2(130, ly), String(it.rec), HORIZONTAL_ALIGNMENT_LEFT, w - 140, 14, rc if it.rec_key != "none" else TEXT)
			ly += 20.0
			draw_string(font, Vector2(14, ly), "Breakdown", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, DIM)
			draw_string(font, Vector2(130, ly), String(it.ttf), HORIZONTAL_ALIGNMENT_LEFT, w - 140, 14, TEXT)
			ly += 20.0
			draw_string(font, Vector2(14, ly), "Replacement", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, DIM)
			draw_string(font, Vector2(130, ly), String(it.part), HORIZONTAL_ALIGNMENT_LEFT, w - 140, 14, TEXT)
			ly += 30.0
			# actions as key caps
			var ax := 14.0
			for a in [["S", "Service", String(it.service)], ["O", "Order part", String(it.replace)], ["I", "Install", "when delivered"]]:
				var aw := (w - 28.0 - 16.0) / 3.0
				var hot: bool = (a[0] == "S" and it.rec_key in ["service", "service_now"]) or (a[0] == "O" and it.rec_key == "replace") or (a[0] == "I" and it.rec_key == "install")
				draw_rect(Rect2(ax, ly - 16, aw, 42), Color(0.05, 0.1, 0.11) if not hot else Color(rc, 0.18))
				draw_rect(Rect2(ax, ly - 16, aw, 42), KEY if hot else Color(0.3, 0.42, 0.42), false, 1.0)
				draw_rect(Rect2(ax + 6, ly - 11, 20, 20), Color(0, 0, 0, 0.6))
				draw_string(font, Vector2(ax + 6, ly + 4), a[0], HORIZONTAL_ALIGNMENT_CENTER, 20, 14, KEY)
				draw_string(font, Vector2(ax + 32, ly + 4), a[1], HORIZONTAL_ALIGNMENT_LEFT, aw - 36, 14, TEXT)
				draw_string(font, Vector2(ax + 8, ly + 21), a[2], HORIZONTAL_ALIGNMENT_LEFT, aw - 12, 11, DIM)
				ax += aw + 8.0
		y += h + 10.0
	for line in footer:
		y += 20.0
		draw_string(font, Vector2(4, y), String(line), HORIZONTAL_ALIGNMENT_LEFT, w - 8, 14, TEXT)


func _bar(font: Font, at: Vector2, bx: float, bw: float, label: String, v: float, marks: Array, c: Color) -> void:
	draw_string(font, at + Vector2(0, 4), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, DIM)
	var r := Rect2(at.x + bx - 14, at.y - 6, bw, 10)
	draw_rect(r, Color(0.1, 0.14, 0.15))
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(v / 100.0, 0.0, 1.0), r.size.y)), c)
	for m in marks:
		var x := r.position.x + r.size.x * clampf(float(m) / 100.0, 0.0, 1.0)
		draw_line(Vector2(x, r.position.y - 3), Vector2(x, r.end.y + 3), Color(1, 1, 1, 0.55), 1.0)
	draw_string(font, Vector2(r.end.x + 8, at.y + 4), "%d %%" % int(v), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, TEXT)
