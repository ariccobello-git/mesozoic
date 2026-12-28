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
const BAR_WIDTH := 240.0

var _bold: Font = preload("res://fonts/BarlowCondensed-SemiBold.ttf")
var _medium: Font = preload("res://fonts/BarlowCondensed-Medium.ttf")
var _screen: Control
var _fps: Label
var _prompt: Label
var _help: Control
var _bars := {}
var _confirming := false


func show_menu(can_continue: bool, focus := "") -> void:
	var box := _panel(690)
	box.add_child(_label("Mesozoic", 132, HAZE, _bold))
	_gap(box, 90)
	var keys := ["continue", "new"] if can_continue else ["play"]
	keys.append_array(["measure", "language", "quit"])
	for key: String in keys:
		_button(box, key, key == (keys[0] if focus == "" else focus))
	_stretch(box)
	box.add_child(_label(Text.t("version") % ProjectSettings.get_setting("application/config/version"), 26, LICHEN))


## Prima di sostituire una partita salvata. Il focus parte dalla scelta che non cancella nulla.
func show_confirm() -> void:
	var box := _panel(690)
	_confirming = true
	box.add_child(_label(Text.t("confirm_title"), 84, HAZE, _bold))
	box.add_child(_label(Text.t("confirm_text"), 36, LICHEN))
	_gap(box, 60)
	_button(box, "back", true)
	_button(box, "play", false, "confirm_yes")


func is_confirming() -> bool:
	return _confirming


func show_death(cause: String, seconds: float) -> void:
	var box := _panel(690)
	box.add_child(_label(Text.t(cause), 84, HAZE, _bold))
	box.add_child(_label(Text.t("lived") % [int(seconds) / 60, int(seconds) % 60], 36, LICHEN))
	_gap(box, 60)
	_button(box, "play", true, "new")
	_button(box, "back", false)


func clear() -> void:
	_reset()


func show_hud() -> void:
	_reset()
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	column.grow_vertical = Control.GROW_DIRECTION_BEGIN
	column.offset_left = MARGIN.x
	column.offset_bottom = -MARGIN.y
	column.add_theme_constant_override("separation", 14)
	_screen.add_child(column)
	_prompt = _label("", 40, HAZE, _bold)
	column.add_child(_shaded(_prompt))
	_help = _shaded(_label(Text.t("help"), 28, HAZE))
	column.add_child(_help)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 36)
	column.add_child(row)
	_bars.clear()
	for key in ["health", "energy", "food", "water"]:
		row.add_child(_bar(key))
	_fps = _label("", 26, HAZE)
	var corner := _shaded(_fps)
	corner.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	corner.offset_right = -MARGIN.x
	corner.offset_top = MARGIN.y
	_screen.add_child(corner)


func update_hud(vitals: Vitals, action: String, scent: Array, fps: int, lines: int, help: bool) -> void:
	for key: String in _bars:
		var value: float = vitals.get(key)
		var fill: ColorRect = _bars[key]
		fill.size.x = BAR_WIDTH * value / 100.0
		fill.color = RESIN if value < 25.0 else HAZE
	var line := ""
	if action != "" and action != "roar":
		line = Text.t("do_" + action)
	elif not scent.is_empty():
		line = Text.t(scent[0]) % [Text.t(scent[1]), scent[2]]
	_prompt.get_parent().visible = line != ""
	_prompt.text = line
	_help.visible = help
	_fps.text = Text.t("fps") % [fps, lines]


func _bar(key: String) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	var title := _label(Text.t(key), 30, HAZE)
	title.add_theme_color_override("font_outline_color", NIGHT)
	title.add_theme_constant_override("outline_size", 8)
	box.add_child(title)
	var back := ColorRect.new()
	back.color = Color(HAZE, 0.28)
	back.custom_minimum_size = Vector2(BAR_WIDTH, 12)
	box.add_child(back)
	var fill := ColorRect.new()
	fill.size = Vector2(BAR_WIDTH, 12)
	back.add_child(fill)
	_bars[key] = fill
	return box


func _gap(box: Container, height: float) -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = height
	box.add_child(gap)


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
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 56)
	grid.add_theme_constant_override("v_separation", 6)
	for key in ["col_test", "col_avg", "col_low", "col_cpu"]:
		grid.add_child(_label(Text.t(key), 30, LICHEN))
	for row: Dictionary in report["results"]:
		grid.add_child(_label(Text.t(row["key"]), 42, HAZE))
		for column in ["avg", "low", "cpu"]:
			var value: float = row[column]
			var fine := value < 25.0 if column == "cpu" else value >= 29.0
			var cell := _label("%.1f" % value, 46, HAZE if fine else RESIN, _bold)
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
		"Storage %d MB free" % report["storage_mb"],
		"Video %s" % report["window"],
		Text.t("no_pad") if report["pads"] == "" else Text.t("pad") % report["pads"],
		"Mesozoic %s" % report["version"],
	])


func _reset() -> void:
	_confirming = false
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


func _shaded(label: Label) -> PanelContainer:
	var holder := PanelContainer.new()
	holder.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	holder.add_theme_stylebox_override("panel", _box(Color(NIGHT, 0.75), 16, 4))
	holder.add_child(label)
	return holder


func _button(box: Container, key: String, focused: bool, title := "") -> void:
	var button := Button.new()
	button.name = key
	button.text = Text.t(key if title == "" else title)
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
