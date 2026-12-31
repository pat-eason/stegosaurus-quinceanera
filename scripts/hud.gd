class_name Hud
extends CanvasLayer
## Plain stand-in controls. The felt and patchwork UI will replace these.

signal play_pressed
signal undo_pressed
signal reset_pressed
signal tilt_toggled(on: bool)
signal fuzz_changed(layers: int)
signal pace_changed(poses_per_second: int)

const INK := Color("4a3038")
const CREAM := Color("fdf4e3")
const PINK := Color("f3cdcf")
const MARIGOLD := Color("f3b63f")
const GUESTS := {
	&"cake": ["Cake", "Its table only fits against the right wall."],
	&"cousins": ["Little cousins", "Must be beside Abuela. They eat any cake they can see in a straight line."],
	&"abuela": ["Abuela", "Needs a clear, straight view of the twirl."],
	&"tio": ["Tío Ankylosaurus", "Baked the cake, so he stands beside it. Snores, so not beside Abuela. The tail can't hurt him."],
}

var _margin: MarginContainer
var _rows := {}
var _play: Button
var _undo: Button
var _reset: Button
var _message: Label
var _message_box: PanelContainer
var _speed: Label
var _fuzz_level := 0


func _ready() -> void:
	layer = 10
	_margin = MarginContainer.new()
	_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_margin)
	get_viewport().size_changed.connect(_fit_safe_area)
	_fit_safe_area()
	_build_side_panel()
	_build_message()
	_build_corner()


func _process(_delta: float) -> void:
	_speed.text = "%d fps" % Engine.get_frames_per_second()


## Width of the side panel as a share of the screen, so the camera can avoid it.
func panel_share() -> float:
	return 356.0 / get_viewport().get_visible_rect().size.x


func say(text: String) -> void:
	_message.text = text
	_message_box.visible = text != ""


func set_playing(playing: bool, can_play: bool, can_undo: bool) -> void:
	_play.disabled = playing or not can_play
	_play.text = "Rehearsing…" if playing else ("Rehearse the party" if can_play else "Place everyone first")
	_undo.disabled = playing or not can_undo
	_reset.disabled = playing or not can_undo


## Marks guests as happy or not. An empty dictionary clears the marks.
func mark(results: Dictionary) -> void:
	for piece: StringName in _rows:
		var patch: Label = _rows[piece]
		patch.visible = results.has(piece)
		if results.has(piece):
			patch.text = "Happy" if results[piece] else "Not yet"
			patch.add_theme_color_override("font_color", Color("3c7a4a") if results[piece] else Color("b8433f"))


func _build_side_panel() -> void:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 332
	panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	panel.add_theme_stylebox_override("panel", _patch(CREAM, 18, 16))
	_margin.add_child(panel)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 9)
	panel.add_child(list)
	list.add_child(_label("Estela's big twirl", 27))
	list.add_child(_label("Drag everyone into the room. Estela walks up the gold tiles and twirls. Her tail sweeps the eight tiles around her.", 17))
	for piece: StringName in GUESTS:
		var heading := HBoxContainer.new()
		var guest_name := _label(GUESTS[piece][0], 20)
		guest_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		heading.add_child(guest_name)
		var result := _label("", 17)
		result.autowrap_mode = TextServer.AUTOWRAP_OFF
		result.visible = false
		heading.add_child(result)
		_rows[piece] = result
		list.add_child(heading)
		var habit := _label(GUESTS[piece][1], 16)
		habit.modulate.a = 0.85
		list.add_child(habit)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.add_child(gap)
	_play = _button("", MARIGOLD, 22)
	_play.custom_minimum_size.y = 62
	_play.pressed.connect(play_pressed.emit)
	list.add_child(_play)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	list.add_child(row)
	_undo = _button("Undo", PINK, 18)
	_undo.pressed.connect(undo_pressed.emit)
	_reset = _button("Start over", PINK, 18)
	_reset.pressed.connect(reset_pressed.emit)
	for button: Button in [_undo, _reset]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(button)


func _build_message() -> void:
	_message_box = PanelContainer.new()
	_message_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_message_box.size_flags_vertical = Control.SIZE_SHRINK_END
	_message_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_message_box.add_theme_stylebox_override("panel", _patch(CREAM, 16, 14))
	var holder := MarginContainer.new() # Keeps the message clear of the panel.
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_theme_constant_override("margin_right", 344)
	_margin.add_child(holder)
	holder.add_child(_message_box)
	_message = _label("", 22)
	_message.custom_minimum_size.x = 520
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_box.add_child(_message)
	_message_box.visible = false


func _build_corner() -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	row.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_theme_constant_override("separation", 10)
	_margin.add_child(row)
	var tilt := _button("Tilt-shift: on", PINK, 16)
	tilt.toggle_mode = true
	tilt.button_pressed = true
	tilt.toggled.connect(func(on: bool) -> void:
		tilt.text = "Tilt-shift: on" if on else "Tilt-shift: off"
		tilt_toggled.emit(on))
	row.add_child(tilt)
	var names := ["Fuzz: off", "Fuzz: light", "Fuzz: full"]
	var fuzz := _button(names[_fuzz_level], PINK, 16)
	fuzz.pressed.connect(func() -> void:
		_fuzz_level = (_fuzz_level + 1) % names.size()
		fuzz.text = names[_fuzz_level]
		fuzz_changed.emit(Felt.FUZZ_LEVELS[_fuzz_level]))
	row.add_child(fuzz)
	var stepped := Pace.poses_per_second == Pace.ON_TWOS
	var pace := _button("Motion: on twos" if stepped else "Motion: smooth", PINK, 16)
	pace.toggle_mode = true
	pace.set_pressed_no_signal(stepped)
	pace.toggled.connect(func(on: bool) -> void:
		pace.text = "Motion: on twos" if on else "Motion: smooth"
		pace_changed.emit(Pace.ON_TWOS if on else Pace.SMOOTH))
	row.add_child(pace)
	_speed = _label("", 16)
	_speed.autowrap_mode = TextServer.AUTOWRAP_OFF
	_speed.add_theme_color_override("font_color", CREAM)
	_speed.add_theme_color_override("font_outline_color", INK)
	_speed.add_theme_constant_override("outline_size", 6)
	row.add_child(_speed)


## Keep clear of the notch and the home bar on phones.
func _fit_safe_area() -> void:
	var window := Vector2(DisplayServer.window_get_size())
	var view := get_viewport().get_visible_rect().size
	var left := 0.0
	var top := 0.0
	var right := 0.0
	var bottom := 0.0
	if OS.has_feature("mobile") and window.x > 0.0:
		var safe := Rect2(DisplayServer.get_display_safe_area())
		var ratio := view / window
		left = safe.position.x * ratio.x
		top = safe.position.y * ratio.y
		right = (window.x - safe.end.x) * ratio.x
		bottom = (window.y - safe.end.y) * ratio.y
	_margin.add_theme_constant_override("margin_left", int(maxf(left, 12)))
	_margin.add_theme_constant_override("margin_top", int(maxf(top, 12)))
	_margin.add_theme_constant_override("margin_right", int(maxf(right, 12)))
	_margin.add_theme_constant_override("margin_bottom", int(maxf(bottom, 12)))


func _label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", INK)
	return label


func _button(text: String, color: Color, size: int) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 46
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", size)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, INK)
	button.add_theme_color_override("font_disabled_color", Color(INK, 0.5))
	button.add_theme_stylebox_override("normal", _patch(color, 14, 10))
	button.add_theme_stylebox_override("hover", _patch(color.lightened(0.15), 14, 10))
	button.add_theme_stylebox_override("pressed", _patch(color.darkened(0.08), 14, 10))
	button.add_theme_stylebox_override("hover_pressed", _patch(color.darkened(0.04), 14, 10))
	button.add_theme_stylebox_override("disabled", _patch(color.lerp(CREAM, 0.55), 14, 10))
	return button


func _patch(color: Color, corner: int, padding: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(corner)
	box.set_content_margin_all(padding)
	box.border_color = color.darkened(0.16)
	box.set_border_width_all(2)
	box.border_width_bottom = 5
	return box
