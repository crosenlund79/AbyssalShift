class_name InfoPanel
extends CanvasLayer
## A translucent console-style panel on the right of the screen: the systems
## overview (Tab), the equipment inspection panels and the research journal.
## Text only (BBCode) plus an optional photo; the caller owns the content and
## the keys, so the mouse stays captured and the world stays visible.

var _panel: PanelContainer
var _title: Label
var _body: RichTextLabel
var _photo: TextureRect
var _hints: Label
var card: InspectCard   ## OBS-005: graphical equipment inspection
var kind := ""          ## what is shown: "overview", "inspect:<group>", "journal", ""


func _ready() -> void:
	layer = 12
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_panel.offset_left = -560
	_panel.offset_top = 40
	_panel.offset_bottom = -40
	_panel.offset_right = -30
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.01, 0.025, 0.03, 0.82)
	sb.border_color = Color(0.25, 0.55, 0.5, 0.8)
	sb.set_border_width_all(1)
	sb.set_content_margin_all(16)
	_panel.add_theme_stylebox_override("panel", sb)
	add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(v)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 19)
	_title.add_theme_color_override("font_color", Color(0.55, 1.0, 0.8))
	v.add_child(_title)
	_photo = TextureRect.new()
	_photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_photo.custom_minimum_size = Vector2(500, 260)
	_photo.visible = false
	v.add_child(_photo)
	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.fit_content = false
	_body.scroll_active = false
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_font_override("normal_font", DisplayPanel.mono())
	_body.add_theme_font_size_override("normal_font_size", 15)
	_body.add_theme_color_override("default_color", Color(0.82, 0.9, 0.86))
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_body)
	card = InspectCard.new()
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.visible = false
	v.add_child(card)
	_hints = Label.new()
	_hints.add_theme_font_size_override("font_size", 15)
	_hints.add_theme_color_override("font_color", Color(1.0, 0.85, 0.5))
	_hints.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_hints)
	visible = false


func show_page(p_kind: String, title: String, bbcode: String, hints: String, photo: Texture2D = null) -> void:
	kind = p_kind
	_title.text = title
	_body.text = bbcode
	_hints.text = hints
	_photo.texture = photo
	_photo.visible = photo != null
	_body.visible = true
	card.visible = false
	visible = true


## The graphical inspection card in place of the text body.
func show_card(p_kind: String, title: String, items: Array, footer: Array, hints: String) -> void:
	kind = p_kind
	_title.text = title
	_hints.text = hints
	_photo.visible = false
	_body.visible = false
	card.visible = true
	card.set_items(items, footer)
	visible = true


func hide_panel() -> void:
	kind = ""
	visible = false


func is_open() -> bool:
	return visible
