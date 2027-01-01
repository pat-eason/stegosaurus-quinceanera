class_name DecorBox
extends Control
## The box of decorations along the bottom of the screen, one page at a time,
## with the tools for whatever was touched last above it.

signal wanted(kind: String)
## Dragged up out of the box, still under the finger. Then where it goes.
signal pulled(kind: String, at: Vector2)
signal dragged(at: Vector2)
signal dropped(at: Vector2)
signal tool_used(tool: StringName)

const TALL := 104.0
const TOOLS := [[&"turn", "Turn", "turn"], [&"color", "Colors", "colors"], [&"copy", "One more", "copy"], [&"away", "Put away", "away"], [&"snap", "Snap", "snap"]]

static var _pictures := {}

var kinds: Array = []
var page := 0

var _tray := FeltPatch.new(&"milk")
var _tools := Cloth.row(8)
var _buttons := {}
var _pulling := ""
var _fresh := {}


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_tray)
	add_child(_tools)
	_tools.mouse_filter = MOUSE_FILTER_IGNORE
	for tool: Array in TOOLS:
		var button := FeltButton.make("" if Cloth.compact else tool[1], &"milk", tool[2], &"", &"small")
		button.padding = Vector4(13, 7, 13, 9)
		button.custom_minimum_size = Vector2(48, 48)
		button.pressed.connect(func() -> void: tool_used.emit(tool[0]))
		button.accessibility_name = tool[1]
		button.tooltip_text = tool[1]
		_buttons[tool[0]] = button
		_tools.add_child(button)


static func tall() -> float:
	return 84.0 if Cloth.compact else TALL


func fill(with: Array, fresh := {}) -> void:
	kinds = with
	_fresh = fresh
	_show()


func show_tools(on: bool, snapping: bool) -> void:
	for tool: StringName in _buttons:
		(_buttons[tool] as Control).visible = on or tool == &"snap"
	_buttons[&"snap"].write("" if Cloth.compact else "Snap: on" if snapping else "Snap: off", "snap", &"small")
	_buttons[&"snap"].chosen = snapping
	_place()


## Fits the box into a stretch of the bottom of the screen.
func fit(area: Rect2) -> void:
	position = area.position
	if size != area.size:
		size = area.size
		_show()


func _side() -> float:
	return tall() - 30.0


func _per_page() -> int:
	return maxi(int((size.x - 28.0 - 2.0 * 60.0) / (_side() + 8.0)), 2)


func _show() -> void:
	if size.x < 50.0:
		return
	var pages := ceili(kinds.size() / float(_per_page()))
	page = clampi(page, 0, maxi(pages - 1, 0))
	var row := Cloth.row(8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(_arrow("<", "Earlier decorations", -1, page > 0))
	for i in _per_page():
		var at := page * _per_page() + i
		if at < kinds.size():
			row.add_child(_choice(kinds[at]))
		else:
			var gap := Control.new()
			gap.custom_minimum_size = Vector2.ONE * _side()
			row.add_child(gap)
	row.add_child(_arrow(">", "More decorations", 1, page < pages - 1))
	_tray.padding = Vector4(10, 8, 10, 10)
	_tray.fill(row)
	_tray.refresh()
	_place()


func _arrow(sign_text: String, spoken: String, way: int, on: bool) -> FeltButton:
	var button := FeltButton.make(sign_text, &"sky", "", &"", &"big")
	button.padding = Vector4(10, 6, 10, 8)
	button.custom_minimum_size = Vector2(48, 48)
	button.size_flags_vertical = SIZE_SHRINK_CENTER
	button.accessibility_name = spoken
	button.disabled = not on
	button.pressed.connect(func() -> void:
		page += way
		_show.call_deferred())
	return button


func _choice(kind: String) -> FeltButton:
	var button := FeltButton.new(&"petal")
	button.padding = Vector4.ONE * 3.0
	button.custom_minimum_size = Vector2.ONE * _side()
	var named: String = Things.facts(Things.family_of(kind), kind).name
	button.accessibility_name = named
	button.tooltip_text = named
	if _pictures.has(kind):
		button.fill(Cloth.picture(_pictures[kind], Vector2.ONE * (_side() - 8.0)))
	else:
		button.fill(Cloth.label(named, &"small"))
	button.chosen = _fresh.has(kind)
	button.set_meta(&"kind", kind)
	button.pressed.connect(func() -> void:
		if _pulling == "":
			wanted.emit(kind))
	button.gui_input.connect(_pull.bind(button, kind))
	return button


## A finger that presses a picture and slides up takes the thing along.
func _pull(event: InputEvent, button: FeltButton, kind: String) -> void:
	if not event is InputEventMouse:
		return
	var at: Vector2 = button.get_global_transform() * event.position
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		if _pulling == "" and at.y < global_position.y + size.y - tall():
			_pulling = kind
			pulled.emit(kind, at)
		elif _pulling != "":
			dragged.emit(at)
	elif event is InputEventMouseButton and not event.pressed and _pulling != "":
		dropped.emit(at)
		_done_pulling.call_deferred() # After the button has had its say.


func _done_pulling() -> void:
	_pulling = ""


func _place() -> void:
	_tray.size = _tray.get_combined_minimum_size()
	_tray.position = Vector2(0, size.y - _tray.size.y)
	_tools.size = _tools.get_combined_minimum_size()
	_tools.position = Vector2(4, _tray.position.y - _tools.size.y - 12.0)


func first() -> Control:
	return _tray.find_children("*", "FeltButton", true, false).filter(
		func(b: FeltButton) -> bool: return b.has_meta(&"kind")).front()


## Everything the box could ever hold.
func pictured() -> Array:
	return Decor.LIST.keys()


## Photographs every piece once, a few each frame, for the pictures in the box.
func take_pictures() -> void:
	if DisplayServer.get_name() == "headless" or pictured().all(func(kind: String) -> bool: return _pictures.has(kind)):
		return
	var studio := SubViewport.new()
	studio.size = Vector2i(176, 176)
	studio.own_world_3d = true
	studio.transparent_bg = true
	studio.msaa_3d = Viewport.MSAA_4X
	studio.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(studio)
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = Vector3(-50, -38, 0)
	studio.add_child(lamp)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("e6e0ee")
	air.environment.ambient_light_energy = 0.5
	studio.add_child(air)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	studio.add_child(camera)
	for kind: String in pictured():
		if _pictures.has(kind):
			continue
		var family := Things.family_of(kind)
		var size_of: Vector3 = Things.facts(family, kind).size
		var piece := Things.make(family, kind, 0)
		studio.add_child(piece)
		var on_wall := Things.on_wall(family, kind)
		var middle := Vector3.ZERO if on_wall else Vector3(0, size_of.y / 2 * (-1.0 if Things.hangs(family, kind) else 1.0), 0)
		camera.rotation_degrees = Vector3(0, 0, 0) if on_wall else Vector3(-55 if size_of.y < 0.1 else -24, 18, 0)
		camera.position = middle + camera.basis.z * 5.0
		camera.size = maxf(size_of.x, maxf(size_of.y, size_of.z * 0.7)) * 1.22
		if on_wall and size_of.x > size_of.y * 2.2: # A garland shows its middle, or it would be a hair.
			camera.size = maxf(size_of.y * 1.9, size_of.x * 0.42)
			camera.position.y += (size_of.y - camera.size * 0.5) * 0.1
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		if not is_inside_tree():
			return
		_pictures[kind] = ImageTexture.create_from_image(studio.get_texture().get_image())
		piece.free()
	studio.queue_free()
	_show()
