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

## How the chosen one shows when it lies bare on a quiet patch: "line" gets an
## arrow and a thread under its words, "item" is lifted with a thread beneath,
## "icon" only gets the thread. Empty for a button of its own felt.
var manner: StringName = &""
## Its neighbors on the same patch. Only one of them is marked at a time.
var group: Array[FeltButton] = []
var marked := false:
	set(value):
		marked = value
		_settle()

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
	mouse_entered.connect(_point_out)
	focus_entered.connect(_point_out)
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


## Words lying straight on a quiet patch, one of a few to choose from.
static func line(text: String, style := &"big") -> FeltButton:
	var button := FeltButton.new(&"milk")
	button.lay_bare(&"line")
	button.padding = Vector4(34, 6, 14, 9) if Cloth.compact else Vector4(36, 7, 16, 10)
	button.custom_minimum_size = Vector2(52, 44)
	button.say_line(text, style)
	return button


func say_line(text: String, style := &"big") -> void:
	accessibility_name = text
	var words := Cloth.label(text, style, Cloth.color(&"words"))
	words.size_flags_horizontal = SIZE_SHRINK_BEGIN
	fill(words)


## A picture lying on a strip.
static func item(picture: Control, spoken: String, area: Vector2, how := &"item") -> FeltButton:
	var button := FeltButton.new(&"milk")
	button.lay_bare(how)
	button.padding = Vector4.ZERO
	button.custom_minimum_size = area
	button.accessibility_name = spoken
	picture.size_flags_horizontal = SIZE_SHRINK_CENTER
	picture.size_flags_vertical = SIZE_SHRINK_CENTER
	button.fill(picture)
	return button


## A round button on its own small patch.
static func disc(picture: Control, spoken: String, side: float) -> FeltButton:
	var button := FeltButton.new(&"milk")
	button.soften()
	button.padding = Vector4.ZERO
	button.custom_minimum_size = Vector2.ONE * side
	button.accessibility_name = spoken
	picture.size_flags_horizontal = SIZE_SHRINK_CENTER
	picture.size_flags_vertical = SIZE_SHRINK_CENTER
	button.fill(picture)
	return button


func lay_bare(how: StringName) -> FeltButton:
	manner = how
	bare = true
	return self


## Its own felt, but the quiet kind.
func soften() -> FeltButton:
	hush()
	_ready_lift = 2.0
	return self


## Marks the first of several neighbors, or whichever was chosen.
static func gather(buttons: Array[FeltButton], first := 0) -> void:
	for i in buttons.size():
		buttons[i].group = buttons
		buttons[i].marked = i == first


func _point_out() -> void:
	if group.is_empty() or manner not in [&"line", &"icon"] and not (has_focus() and Controls.steers()):
		return
	for other in group:
		if is_instance_valid(other):
			other.marked = other == self


func write(text: String, icon := "", style := &"label") -> void:
	var row := Cloth.row(10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	if shortcut != &"":
		row.add_child(Glyph.new(shortcut, 29))
	if icon != "":
		row.add_child(Cloth.icon(icon, 30 if style == &"big" else 26))
	if text != "":
		row.add_child(Cloth.label(text, style, Cloth.on(cloth)))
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


func _settle() -> void:
	if not bare:
		return
	sink = _rest()
	if manner == &"line" and not Party.settings.clear:
		_inside.modulate.a = 1.0 if marked or group.is_empty() else 0.82
	_face.queue_redraw()
	queue_redraw()


## Where the top layer lies when nobody touches it.
func _rest() -> float:
	return (-9.0 if Cloth.compact else -12.0) if manner == &"item" and (marked or chosen) else 0.0


func _dress() -> void:
	if bare or quiet:
		modulate.a = 0.4 if disabled else 1.0
		refresh()
		_settle()
		return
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
			_move(_rest() + lift - 1.0, 0.07)
		elif _down:
			_down = false
			if Rect2(Vector2.ZERO, size).grow(10.0).has_point(event.position):
				press()
			else:
				_float(0.0)


func _squish() -> void:
	if Party.settings.calm:
		sink = _rest()
		return
	if _spring:
		_spring.kill()
	sink = _rest() + lift - 1.0
	_spring = create_tween()
	_spring.tween_property(self, "sink", _rest(), 0.42).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _float(to: float) -> void:
	if not disabled and not _down and Controls.family == Controls.Family.MOUSE:
		_move(_rest() + (0.0 if manner in [&"line", &"icon"] else to), 0.12)


func _move(to: float, seconds: float) -> void:
	if _spring:
		_spring.kill()
	_spring = create_tween()
	_spring.tween_property(self, "sink", to, 0.0 if Party.settings.calm else seconds)


func _draw() -> void:
	super()
	if bare:
		_draw_mark()
		return
	if has_focus() and Controls.steers():
		if quiet: # Thread means "this one".
			var around := FeltShape.new(size + Vector2.ONE * 12.0, 400.0)
			draw_set_transform(-Vector2.ONE * 6.0)
			draw_multiline(around.stitches(&"running", 0.0, 3, false), Cloth.color(&"marigold"), 3.5, true)
			draw_set_transform(Vector2.ZERO)
			return
		var ring := StyleBoxFlat.new()
		ring.draw_center = false
		ring.border_color = Cloth.color(&"ink")
		ring.set_border_width_all(4)
		ring.set_corner_radius_all(int(minf(corner, size.y / 2.0) + 6.0))
		draw_style_box(ring, Rect2(Vector2.ZERO, size + Vector2(0, lift)).grow(7.0))


func _draw_mark() -> void:
	if not marked:
		return
	var gold := Cloth.color(&"ink" if Party.settings.clear else &"marigold")
	if manner == &"line":
		var middle := size.y / 2.0 - 1.0
		var tip := PackedVector2Array([Vector2(7, middle - 8), Vector2(20, middle), Vector2(7, middle + 8)])
		draw_colored_polygon(tip, gold)
		tip.append(tip[0])
		draw_polyline(tip, gold, 4.0, true)
		Threads.dashes(self, Vector2(padding.x, size.y - 4.0), Vector2(padding.x + _inside.get_child(0).get_combined_minimum_size().x, size.y - 4.0), gold, 4.0, 11.0, 8.0)
		return
	var wide := minf(52.0, size.x - 4.0) if manner == &"item" else minf(38.0, size.x)
	var down := size.y - (15.0 if manner == &"item" else 3.0)
	Threads.dashes(self, Vector2((size.x - wide) / 2.0 + 2.0, down), Vector2((size.x + wide) / 2.0 - 2.0, down), gold, 4.5 if manner == &"item" else 4.0, 10.0, 8.0)
