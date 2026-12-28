class_name Ui
extends CanvasLayer
## Menu, HUD e risultati. Margini di sicurezza TV del 5% e navigazione con D-pad.

signal chosen(action: String)

const NIGHT := Color("10251f")
const FERN := Color("2f5a43")
const HAZE := Color("e3e8cf")
const LICHEN := Color("a9bb9a")
const RESIN := Color("e8a33d")
const MARGIN := Vector2(96, 54)

var _bold: Font = preload("res://fonts/BarlowCondensed-SemiBold.ttf")
var _medium: Font = preload("res://fonts/BarlowCondensed-Medium.ttf")
var _screen: Control
var _fps: Label
var _pad: Label
var _input: Label


func show_menu(focus := "play") -> void:
	var box := _panel(690)
	var title := _label("Mesozoic", 132, HAZE, _bold)
	box.add_child(title)
	var gap := Control.new()
	gap.custom_minimum_size.y = 90
	box.add_child(gap)
	for key in ["play", "measure", "language", "quit"]:
		_button(box, key, key == focus)
	_stretch(box)
	box.add_child(_label(Text.t("version") % ProjectSettings.get_setting("application/config/version"), 26, LICHEN))


func show_hud() -> void:
	_reset()
	_fps = _label("", 48, HAZE, _bold)
	_pad = _label("", 30, HAZE)
	_input = _label("", 30, HAZE)
	var top := VBoxContainer.new()
	top.position = MARGIN
	for label: Label in [_fps, _pad, _input]:
		top.add_child(_shaded(label))
	_screen.add_child(top)
	_footer(Text.t("hud_controls"))


func update_hud(fps: int, lines: int, pad: String, last_input: String) -> void:
	_fps.text = Text.t("fps") % [fps, lines]
	_pad.text = Text.t("no_pad") if pad == "" else Text.t("pad") % pad
	_input.text = Text.t("last_input") % last_input
	_input.get_parent().visible = last_input != ""


func show_measuring(index: int, total: int, key: String) -> void:
	_reset()
	var box := VBoxContainer.new()
	box.position = MARGIN
	box.add_child(_shaded(_label(Text.t("measuring") % [index, total, Text.t(key)], 48, HAZE, _bold)))
	box.add_child(_shaded(_label(Text.t("measuring_hint"), 30, HAZE)))
	_screen.add_child(box)


func show_results(report: Dictionary) -> void:
	var box := _panel(1240)
	box.add_child(_label(Text.t("results"), 84, HAZE, _bold))
	box.add_child(_label(Text.t("photo"), 34, LICHEN))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 56)
	grid.add_theme_constant_override("v_separation", 6)
	for key in ["col_test", "col_avg", "col_low"]:
		grid.add_child(_label(Text.t(key), 30, LICHEN))
	for row: Dictionary in report["results"]:
		grid.add_child(_label(Text.t(row["key"]), 42, HAZE))
		for value: float in [row["avg"], row["low"]]:
			var cell := _label("%.1f" % value, 46, HAZE if value >= 30.0 else RESIN, _bold)
			cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			grid.add_child(cell)
	box.add_child(grid)
	box.add_child(HSeparator.new())
	for line in describe(report):
		var label := _label(line, 30, HAZE)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(label)
	_stretch(box)
	_button(box, "back", true)


static func describe(report: Dictionary) -> PackedStringArray:
	return PackedStringArray([
		"%s, %s, %s" % [report["model"], report["system"], report["arch"]],
		"CPU x%d" % report["cores"],
		"GPU %s, %s" % [report["gpu"], report["gl"]],
		"RAM %d MB (%d MB free), storage %d MB free" % [report["ram_mb"][0], report["ram_mb"][1], report["storage_mb"]],
		"Video %s" % report["window"],
		Text.t("no_pad") if report["pads"] == "" else Text.t("pad") % report["pads"],
		"Mesozoic %s" % report["version"],
	])


func _reset() -> void:
	if _screen != null:
		_screen.free()
	_screen = Control.new()
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_screen)


func _panel(width: float) -> VBoxContainer:
	_reset()
	var back := ColorRect.new()
	back.color = Color(NIGHT, 0.93)
	back.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	back.offset_right = width + MARGIN.x
	_screen.add_child(back)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	box.offset_left = MARGIN.x
	box.offset_top = MARGIN.y
	box.offset_right = width + MARGIN.x - 48
	box.offset_bottom = -MARGIN.y
	box.add_theme_constant_override("separation", 10)
	_screen.add_child(box)
	return box


func _footer(text: String) -> void:
	var holder := _shaded(_label(text, 28, HAZE))
	holder.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	holder.grow_vertical = Control.GROW_DIRECTION_BEGIN
	holder.offset_left = MARGIN.x
	holder.offset_bottom = -MARGIN.y
	_screen.add_child(holder)


func _shaded(label: Label) -> PanelContainer:
	var holder := PanelContainer.new()
	holder.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	holder.add_theme_stylebox_override("panel", _box(Color(NIGHT, 0.75), 16, 4))
	holder.add_child(label)
	return holder


func _button(box: Container, key: String, focused: bool) -> void:
	var button := Button.new()
	button.name = key
	button.text = Text.t(key)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_override("font", _medium)
	button.add_theme_font_size_override("font_size", 52)
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(state, HAZE)
	button.add_theme_color_override("font_focus_color", NIGHT)
	button.add_theme_color_override("font_hover_pressed_color", NIGHT)
	button.add_theme_stylebox_override("normal", _box(Color.TRANSPARENT, 24, 10))
	button.add_theme_stylebox_override("hover", _box(FERN, 24, 10))
	button.add_theme_stylebox_override("pressed", _box(RESIN, 24, 10))
	button.add_theme_stylebox_override("focus", _box(RESIN, 24, 10))
	# Il riquadro del focus deve stare dietro al testo.
	button.focus_entered.connect(func() -> void: button.add_theme_stylebox_override("normal", _box(RESIN, 24, 10)))
	button.focus_exited.connect(func() -> void: button.add_theme_stylebox_override("normal", _box(Color.TRANSPARENT, 24, 10)))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	# Differito: la schermata non deve eliminare il pulsante mentre sta ancora emettendo il segnale.
	button.pressed.connect(func() -> void: chosen.emit.call_deferred(key))
	box.add_child(button)
	if focused:
		button.grab_focus()


func _stretch(box: Container) -> void:
	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(space)


func _box(color: Color, x: float, y: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(4)
	style.content_margin_left = x
	style.content_margin_right = x
	style.content_margin_top = y
	style.content_margin_bottom = y
	return style


func _label(text: String, size: int, color: Color, font: Font = null) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", _medium if font == null else font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label
