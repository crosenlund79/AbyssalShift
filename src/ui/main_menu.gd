class_name MainMenu
extends CanvasLayer
## The menus (no scene change, no autoload):
##   main    - over a static backdrop before any world exists (OBS-001):
##             New Shift (choose the research site; warns before overwriting
##             the autosave), Continue (when a save exists), Operating
##             Manual, Quit
##   loading - while the world is built after New Shift / Continue
##   pause   - over the running game: Resume, Operating Manual, Save and
##             return to menu, Quit
## The manual (OBS-003) has one tab per topic plus the rig schematic
## (OBS-006); the in-game binder and the M key open it directly.

signal new_shift(site: int)
signal continue_shift
signal resume
signal save_and_menu
signal quit_game
signal graphics_changed

var mode := "main"
var schematic: RigSchematic
var _root: Control
var _backdrop: TextureRect
var _shade: ColorRect
var _col: VBoxContainer
var _box: VBoxContainer
var _title: Label
var _note: Label
var _loading: Label
var _manual: Control
var _tabs: TabContainer
var _has_save := false
var _save_info := ""


func _ready() -> void:
	layer = 20
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	_backdrop = TextureRect.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_backdrop.texture = AssetResolver.shared().get_texture("ui/menu_backdrop")
	if _backdrop.texture == null:
		var g := Gradient.new()
		g.set_color(0, Color(0.02, 0.05, 0.07))
		g.set_color(1, Color(0.0, 0.004, 0.008))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill_from = Vector2(0.7, 0.3)
		gt.fill_to = Vector2(0.0, 1.0)
		gt.fill = GradientTexture2D.FILL_RADIAL
		_backdrop.texture = gt
	_root.add_child(_backdrop)
	_shade = ColorRect.new()
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_shade)
	_col = VBoxContainer.new()
	_col.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	_col.position = Vector2(90, -230)
	_col.custom_minimum_size = Vector2(460, 460)
	_col.add_theme_constant_override("separation", 14)
	_root.add_child(_col)
	_title = _label("ABYSSAL SHIFT", 44, Color(0.9, 0.91, 0.86))
	_col.add_child(_title)
	var sub := _label("Operation 002  ·  A Purpose Beneath\nMRV-1 Haldane  ·  Izu-Ogasawara survey area", 17, Color(0.62, 0.72, 0.72))
	_col.add_child(sub)
	_col.add_child(Control.new())
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 8)
	_col.add_child(_box)
	_note = _label("", 15, Color(1.0, 0.78, 0.45))
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size = Vector2(460, 60)
	_col.add_child(_note)
	_loading = _label("", 20, Color(0.78, 0.86, 0.86))
	_loading.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_loading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading.position = Vector2(-500, -120)
	_loading.size = Vector2(1000, 60)
	_loading.visible = false
	_root.add_child(_loading)
	_build_manual()
	visible = false


func _build_manual() -> void:
	_manual = PanelContainer.new()
	_manual.set_anchors_preset(Control.PRESET_FULL_RECT)
	_manual.offset_left = 60
	_manual.offset_top = 36
	_manual.offset_right = -60
	_manual.offset_bottom = -36
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.035, 0.04, 0.96)
	sb.border_color = Color(0.3, 0.45, 0.45)
	sb.set_border_width_all(1)
	sb.set_content_margin_all(18)
	_manual.add_theme_stylebox_override("panel", sb)
	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 8)
	_manual.add_child(mv)
	mv.add_child(_label(ManualText.TITLE, 24, Color(0.9, 0.91, 0.86)))
	mv.add_child(_label(ManualText.SUBTITLE, 14, Color(0.55, 0.65, 0.65)))
	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.add_theme_font_size_override("font_size", 16)
	mv.add_child(_tabs)
	for t in ManualText.TABS:
		var rt := RichTextLabel.new()
		rt.name = t[0]
		rt.bbcode_enabled = true
		rt.add_theme_font_size_override("normal_font_size", 16)
		rt.add_theme_font_size_override("bold_font_size", 17)
		rt.add_theme_constant_override("line_separation", 3)
		rt.text = t[1]
		_tabs.add_child(rt)
	schematic = RigSchematic.new()
	schematic.name = "Rig schematic"
	_tabs.add_child(schematic)
	var close := Button.new()
	close.text = "Close manual  (Esc)    ·    Q / E or the tabs change page"
	close.pressed.connect(close_manual)
	mv.add_child(close)
	_manual.visible = false
	_root.add_child(_manual)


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


## main: opaque backdrop (no world behind it); pause: the game shows through
func _set_look(main_look: bool) -> void:
	_backdrop.visible = main_look
	_shade.color = Color(0, 0.01, 0.015, 0.35 if main_look else 0.55)
	_col.visible = true
	_loading.visible = false


func is_open() -> bool:
	return visible


func open_main(has_save: bool, save_info := "") -> void:
	_has_save = has_save
	_save_info = save_info
	mode = "main"
	visible = true
	_set_look(true)
	_clear()
	_button("New Shift", _choose_site)
	_button("Continue" + ("   ·   " + save_info if save_info != "" else ""), func() -> void: continue_shift.emit(), has_save)
	_button("Operating Manual", open_manual)
	_graphics_button()
	_button("Quit", func() -> void: quit_game.emit())
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## The world is being built: the backdrop stays, the buttons go.
func show_loading(text: String) -> void:
	mode = "loading"
	visible = true
	_set_look(true)
	_manual.visible = false
	_col.visible = false
	_loading.visible = true
	_loading.text = text + "\n[ preparing the rig ]"


func open_pause() -> void:
	mode = "pause"
	visible = true
	_set_look(false)
	_clear()
	_button("Resume", func() -> void: resume.emit())
	_button("Operating Manual", open_manual)
	_graphics_button()
	_button("Save and return to main menu", func() -> void: save_and_menu.emit())
	_button("Quit (progress is saved)", func() -> void: quit_game.emit())
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## O002 A2: Low / Medium / High, stored in user://settings.cfg.
func _graphics_button() -> void:
	_button("Graphics: " + GraphicsSettings.NAMES[GraphicsSettings.load_settings()], func() -> void:
		GraphicsSettings.cycle()
		graphics_changed.emit()
		_note.text = "Graphics preset: %s. School sizes and seabed detail follow when a shift is next loaded; F3 shows the frame rate." % GraphicsSettings.NAMES[GraphicsSettings.preset]
		for b in _box.get_children():
			if b is Button and (b as Button).text.begins_with("Graphics:"):
				(b as Button).text = "Graphics: " + GraphicsSettings.NAMES[GraphicsSettings.preset])


func close() -> void:
	visible = false
	_manual.visible = false


func _choose_site() -> void:
	_clear()
	_note.text = "Choose the research site for this shift."
	for site in [Scenario.SHELF, Scenario.DEEP, Scenario.ABYSSAL]:
		var sd := Scenario.get_data(site)
		var label := "%s  ·  %s  ·  %s m  ·  %s" % [sd.key, String(sd.name).capitalize(), DisplayPanel._thousands(sd.depth).split(".")[0], sd.get("area", "")]
		_button(label, _confirm_site.bind(site))
		_box.get_child(_box.get_child_count() - 1).custom_minimum_size.x = 560
	_button("Back", open_main.bind(_has_save, _save_info))


func _confirm_site(site: int) -> void:
	if not _has_save:
		new_shift.emit(site)
		return
	_clear()
	_note.text = "Starting a new shift overwrites the saved shift: equipment, time, journal and deliveries. Journal photos are discarded."
	_button("Overwrite and start the new shift", func() -> void: new_shift.emit(site))
	_button("Back", open_main.bind(_has_save, _save_info))


func open_manual(tab := -1) -> void:
	visible = true
	_manual.visible = true
	if tab >= 0:
		_tabs.current_tab = tab
	var page := _tabs.get_current_tab_control()
	if page is RichTextLabel:
		(page as RichTextLabel).scroll_to_line(0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close_manual() -> void:
	_manual.visible = false
	if mode == "manual":
		visible = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func manual_open() -> bool:
	return visible and _manual.visible


## page through the manual's tabs (-1 / +1)
func manual_page(step: int) -> void:
	_tabs.current_tab = wrapi(_tabs.current_tab + step, 0, _tabs.get_tab_count())


func schematic_tab() -> int:
	return _tabs.get_tab_count() - 1


## The in-game binder: the manual alone, over the running game. With
## `tab` set (the M key: the schematic) it opens on that page.
func open_manual_only(tab := -1) -> void:
	mode = "manual"
	_clear()
	_col.visible = false
	_backdrop.visible = false
	_shade.color = Color(0, 0.01, 0.015, 0.55)
	open_manual(tab)
