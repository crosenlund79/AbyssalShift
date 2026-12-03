class_name MainMenu
extends CanvasLayer
## Operation 001 menus over the running world (no scene change, no autoload):
##   main  - New Shift (choose the research site; warns before overwriting
##           the autosave), Continue (when a save exists), Operating Manual,
##           Quit
##   pause - Resume, Operating Manual, Save and return to menu, Quit
## The manual page is shared with the in-game manual binder.

signal new_shift(site: int)
signal continue_shift
signal resume
signal save_and_menu
signal quit_game

var mode := "main"
var _root: Control
var _box: VBoxContainer
var _title: Label
var _note: Label
var _manual: Control
var _manual_text: RichTextLabel
var _has_save := false


func _ready() -> void:
	layer = 20
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var shade := ColorRect.new()
	shade.color = Color(0, 0.01, 0.015, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(shade)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	col.position = Vector2(90, -230)
	col.custom_minimum_size = Vector2(460, 460)
	col.add_theme_constant_override("separation", 14)
	_root.add_child(col)
	_title = _label("ABYSSAL SHIFT", 44, Color(0.9, 0.91, 0.86))
	col.add_child(_title)
	var sub := _label("Operation 001  ·  First Research Shift\nMRV-1 Haldane  ·  mobile deep-sea research rig", 17, Color(0.62, 0.72, 0.72))
	col.add_child(sub)
	col.add_child(Control.new())
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 8)
	col.add_child(_box)
	_note = _label("", 15, Color(1.0, 0.78, 0.45))
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size = Vector2(460, 60)
	col.add_child(_note)
	# the manual page
	_manual = PanelContainer.new()
	_manual.set_anchors_preset(Control.PRESET_FULL_RECT)
	_manual.offset_left = 80
	_manual.offset_top = 50
	_manual.offset_right = -80
	_manual.offset_bottom = -50
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.035, 0.04, 0.94)
	sb.border_color = Color(0.3, 0.45, 0.45)
	sb.set_border_width_all(1)
	sb.set_content_margin_all(22)
	_manual.add_theme_stylebox_override("panel", sb)
	var mv := VBoxContainer.new()
	_manual.add_child(mv)
	_manual_text = RichTextLabel.new()
	_manual_text.bbcode_enabled = true
	_manual_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_manual_text.add_theme_font_size_override("normal_font_size", 16)
	_manual_text.add_theme_font_size_override("bold_font_size", 17)
	_manual_text.text = ManualText.TEXT
	mv.add_child(_manual_text)
	var close := Button.new()
	close.text = "Close manual  (Esc)"
	close.pressed.connect(close_manual)
	mv.add_child(close)
	_manual.visible = false
	_root.add_child(_manual)
	visible = false


func _label(t: String, size: int, c: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	return l


func _button(t: String, cb: Callable, enabled := true) -> void:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(380, 40)
	b.add_theme_font_size_override("font_size", 18)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.disabled = not enabled
	b.pressed.connect(cb)
	_box.add_child(b)


func _clear() -> void:
	for c in _box.get_children():
		c.queue_free()
	_note.text = ""


func is_open() -> bool:
	return visible


func open_main(has_save: bool, save_info := "") -> void:
	_has_save = has_save
	mode = "main"
	visible = true
	_clear()
	_button("New Shift", _choose_site)
	_button("Continue" + ("   ·   " + save_info if save_info != "" else ""), func() -> void: continue_shift.emit(), has_save)
	_button("Operating Manual", open_manual)
	_button("Quit", func() -> void: quit_game.emit())
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func open_pause() -> void:
	mode = "pause"
	visible = true
	_clear()
	_button("Resume", func() -> void: resume.emit())
	_button("Operating Manual", open_manual)
	_button("Save and return to main menu", func() -> void: save_and_menu.emit())
	_button("Quit (progress is saved)", func() -> void: quit_game.emit())
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	visible = false
	_manual.visible = false


func _choose_site() -> void:
	_clear()
	_note.text = "Choose the research site for this shift."
	for site in [Scenario.SHELF, Scenario.DEEP, Scenario.ABYSSAL]:
		var sd := Scenario.get_data(site)
		var label := "%s  ·  %s  ·  %s m" % [sd.key, String(sd.name).capitalize(), DisplayPanel._thousands(sd.depth).split(".")[0]]
		_button(label, _confirm_site.bind(site))
	_button("Back", open_main.bind(_has_save))


func _confirm_site(site: int) -> void:
	if not _has_save:
		new_shift.emit(site)
		return
	_clear()
	_note.text = "Starting a new shift overwrites the saved shift: equipment, time, journal and deliveries. Journal photos are discarded."
	_button("Overwrite and start the new shift", func() -> void: new_shift.emit(site))
	_button("Back", open_main.bind(_has_save))


func open_manual() -> void:
	visible = true
	_manual.visible = true
	_manual_text.scroll_to_line(0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close_manual() -> void:
	_manual.visible = false
	if mode == "manual":
		visible = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func manual_open() -> bool:
	return visible and _manual.visible


## The in-game binder: the manual alone, over the running game.
func open_manual_only() -> void:
	mode = "manual"
	_clear()
	open_manual()
