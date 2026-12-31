class_name FeltButton
extends FeltPatch
## Thick felt that sinks under a finger and springs back.

signal pressed

var disabled := false:
	set(value):
		if disabled == value:
			return
		disabled = value
		focus_mode = FOCUS_NONE if value else FOCUS_ALL
		_dress()
## Marked with marigold and a bound edge, as the current choice.
var chosen := false:
	set(value):
		chosen = value
		_dress()
## The named action that also presses this button, shown as a prompt on it.
var shortcut: StringName = &""

var _ready_cloth: StringName
var _ready_lift := 5.0
var _spring: Tween
var _down := false


func _init(of_cloth := &"sky") -> void:
	super(of_cloth)
	_ready_cloth = of_cloth
	mouse_filter = MOUSE_FILTER_STOP
	focus_mode = FOCUS_ALL
	mouse_entered.connect(_float.bind(-2.0))
	mouse_exited.connect(_float.bind(0.0))
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	Controls.device_changed.connect(queue_redraw)


## A button with words and maybe an icon.
static func make(text: String, of_cloth := &"sky", icon := "", action := &"", style := &"label") -> FeltButton:
	var button := FeltButton.new(of_cloth)
	button.shortcut = action
	button.padding = Vector4(18, 8, 18, 10) if Cloth.compact else Vector4(22, 12, 22, 14)
	button.custom_minimum_size = Vector2(52, 52)
	button.write(text, icon, style)
	return button


## A square button with only an icon. Say what it does in `spoken`.
static func small(icon: String, spoken: String, action := &"") -> FeltButton:
	var button := FeltButton.new(&"sky")
	button.shortcut = action
	button.padding = Vector4(8, 6, 8, 8)
	button.custom_minimum_size = Vector2(54, 54)
	button.tooltip_text = spoken
	button.accessibility_name = spoken
	var row := Cloth.row(6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(Cloth.icon(icon, 28))
	row.add_child(Glyph.new(action, 26))
	button.fill(row)
	return button


func write(text: String, icon := "", style := &"label") -> void:
	var row := Cloth.row(10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	if icon != "":
		row.add_child(Cloth.icon(icon, 30 if style == &"big" else 26))
	if text != "":
		row.add_child(Cloth.label(text, style, Cloth.on(cloth)))
	if shortcut != &"":
		row.add_child(Glyph.new(shortcut, 28))
	accessibility_name = text
	fill(row)


func press() -> void:
	if disabled or not is_visible_in_tree():
		return
	_squish()
	Sounds.play(&"deep_pat" if cloth == &"marigold" and lift > 6.0 else &"pat")
	pressed.emit()


## A gentle no: rocks four times.
func wobble() -> void:
	pivot_offset = size / 2.0
	if Party.settings.calm:
		return
	var tween := create_tween()
	for angle: float in [3.0, -3.0, 2.0, -1.0, 0.0]:
		tween.tween_property(self, "rotation_degrees", angle, 0.07)


func _dress() -> void:
	if disabled:
		lift = 0.0
		look(&"tissue", &"baste")
	else:
		lift = _ready_lift
		look(&"marigold" if chosen else _ready_cloth, &"blanket" if chosen else &"running")
	refresh()


## Changes into another cloth, for a button that is used in several places.
func wear(new_cloth: StringName, new_lift: float) -> void:
	_ready_cloth = new_cloth
	_ready_lift = new_lift
	cloth = new_cloth
	_dress()


func set_lift(value: float) -> FeltButton:
	_ready_lift = value
	lift = value
	refresh()
	return self


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if event.pressed and not disabled:
			_down = true
			_move(lift - 1.0, 0.07)
		elif _down:
			_down = false
			if Rect2(Vector2.ZERO, size).grow(10.0).has_point(event.position):
				press()
			else:
				_float(0.0)


func _squish() -> void:
	if Party.settings.calm:
		sink = 0.0
		return
	if _spring:
		_spring.kill()
	sink = lift - 1.0
	_spring = create_tween()
	_spring.tween_property(self, "sink", 0.0, 0.42).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _float(to: float) -> void:
	if not disabled and not _down and Controls.family == Controls.Family.MOUSE:
		_move(to, 0.12)


func _move(to: float, seconds: float) -> void:
	if _spring:
		_spring.kill()
	_spring = create_tween()
	_spring.tween_property(self, "sink", to, 0.0 if Party.settings.calm else seconds)


func _draw() -> void:
	super()
	if has_focus() and Controls.steers():
		var ring := StyleBoxFlat.new()
		ring.draw_center = false
		ring.border_color = Cloth.color(&"ink")
		ring.set_border_width_all(4)
		ring.set_corner_radius_all(int(minf(corner, size.y / 2.0) + 6.0))
		draw_style_box(ring, Rect2(Vector2.ZERO, size + Vector2(0, lift)).grow(7.0))
