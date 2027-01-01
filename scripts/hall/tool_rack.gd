class_name ToolRack
extends Strip
## The cleaning tools, one for each kind of mess. A finished job's tool gets a
## small check.

signal picked(which: int)

## Picture, name, and what it does, for the button prompts.
const TOOLS := [["bag", "Trash bag", "Trash"], ["broom", "Broom", "Sweep"], ["vacuum", "Vacuum", "Vacuum"], ["mop", "Mop", "Mop"], ["duster", "Duster", "Dust"]]

static var _pictures := {}

var _row := Cloth.row(0)
var _buttons: Array[FeltButton] = []
var _shares: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]


func _init() -> void:
	super()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_tray.padding = Vector4(22, 0, 22, 0)
	_tray.fill(_row)
	_show()


func _wide() -> float:
	return 376.0 if Cloth.compact else 500.0


func fit(area: Rect2) -> void:
	size = area.size
	position = area.position
	_lie(_wide())
	_shoulders(Rect2(_tray.position, _tray.size), true)


func show_state(now: int, shares: Array) -> void:
	for i in _buttons.size():
		_buttons[i].marked = i == now
		_shares[i] = shares[i]
		_buttons[i].queue_redraw()
		(_buttons[i].get_meta(&"check") as Control).visible = shares[i] >= 1.0


func button(which: int) -> FeltButton:
	return _buttons[which]


func _show() -> void:
	var was := _buttons.map(func(b: FeltButton) -> bool: return b.marked)
	for old in _row.get_children():
		_row.remove_child(old)
		old.queue_free()
	_buttons.clear()
	var side := 48.0 if Cloth.compact else 62.0
	for i in TOOLS.size():
		var kind: String = TOOLS[i][0]
		var held := Control.new()
		held.custom_minimum_size = Vector2.ONE * side
		held.mouse_filter = MOUSE_FILTER_IGNORE
		if _pictures.has(kind):
			var photo := Cloth.picture(_pictures[kind], Vector2.ONE * side)
			photo.size = Vector2.ONE * side
			held.add_child(photo)
		var check := Cloth.icon("done", side * 0.42)
		check.position = Vector2(side * 0.62, side * 0.56)
		check.size = check.custom_minimum_size
		check.visible = _shares[i] >= 1.0
		held.add_child(check)
		var button := FeltButton.item(held, TOOLS[i][1], Vector2((_wide() - 56.0) / TOOLS.size(), tall()))
		button.focus_mode = FOCUS_NONE # The shoulder buttons change tools.
		button.set_meta(&"check", check)
		button.marked = was[i] if i < was.size() else false
		button.pressed.connect(func() -> void: picked.emit(i))
		_row.add_child(button)
		_buttons.append(button)


func take_pictures() -> void:
	var make := func(kind: String) -> Node3D:
		return HallThings.make(StringName(kind)) if kind in ["broom", "duster"] else CleaningThings.build(kind)
	var aim := func(kind: String, camera: Camera3D) -> void:
		var high := 0.56 if kind in ["bag", "vacuum"] else 0.98
		camera.rotation_degrees = Vector3(-18, 24, 0)
		camera.position = Vector3(0.05, high * 0.47, 0) + camera.basis.z * 5.0
		camera.size = high * 1.15
	if await Studio.take(self, _pictures, TOOLS.map(func(t: Array) -> String: return t[0]), make, aim):
		_show()
