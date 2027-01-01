class_name ToolRack
extends Control
## The cleaning tools along the bottom of the screen, one for each kind of
## mess, each with a row of stitches that fills up as its job gets done.

signal picked(which: int)

const TOOLS := [["bag", "Trash"], ["broom", "Sweep"], ["vacuum", "Vacuum"], ["mop", "Mop"], ["duster", "Dust"]]

static var _pictures := {}

var _row := Cloth.row(10)
var _buttons: Array[FeltButton] = []
var _bars: Array[Control] = []
var _shares: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_row)
	_row.mouse_filter = MOUSE_FILTER_IGNORE
	for i in TOOLS.size():
		var button := FeltButton.new(&"milk")
		button.padding = Vector4(6, 4, 6, 8)
		button.custom_minimum_size = Vector2.ONE * side()
		button.focus_mode = FOCUS_NONE # The shoulder buttons change tools.
		button.accessibility_name = TOOLS[i][1]
		button.tooltip_text = TOOLS[i][1]
		button.pressed.connect(func() -> void: picked.emit(i))
		_row.add_child(button)
		_buttons.append(button)
		var bar := Control.new()
		bar.mouse_filter = MOUSE_FILTER_IGNORE
		bar.set_anchors_preset(PRESET_FULL_RECT)
		bar.draw.connect(_stitch.bind(bar, i))
		button.add_child(bar)
		_bars.append(bar)
	_show()


static func side() -> float:
	return 62.0 if Cloth.compact else 88.0


func fit(area: Rect2) -> void:
	size = area.size
	position = area.position
	_row.size = _row.get_combined_minimum_size()
	_row.position = Vector2(0, size.y - _row.size.y)


func show_state(now: int, shares: Array) -> void:
	for i in _buttons.size():
		_buttons[i].chosen = i == now
		_shares[i] = shares[i]
		_bars[i].queue_redraw()


func button(which: int) -> FeltButton:
	return _buttons[which]


func _show() -> void:
	for i in _buttons.size():
		var kind: String = TOOLS[i][0]
		var list := Cloth.column(0)
		list.mouse_filter = MOUSE_FILTER_IGNORE
		if _pictures.has(kind):
			list.add_child(Cloth.picture(_pictures[kind], Vector2.ONE * (side() - 30.0)))
		var words := Cloth.label(TOOLS[i][1], &"small")
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_child(words)
		_buttons[i].fill(list)


## Blanket stitch along the top edge: rosa for what is done.
func _stitch(bar: Control, i: int) -> void:
	var many := 9
	var wide := (bar.size.x - 20.0) / many
	for n in many:
		var on := _shares[i] > 0.0 and n < ceili(_shares[i] * many - 0.001)
		var color := Cloth.color(&"leaf" if _shares[i] >= 1.0 else &"rosa") if on else Color(Cloth.color(&"ink-soft"), 0.25)
		bar.draw_line(Vector2(10.0 + wide * n + 1.0, 8.0), Vector2(10.0 + wide * (n + 1) - 3.0, 8.0), color, 4.0, true)


func take_pictures() -> void:
	if DisplayServer.get_name() == "headless" or not _pictures.is_empty():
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
	for tool: Array in TOOLS:
		var kind: String = tool[0]
		var piece := HallThings.make(StringName(kind)) if kind in ["broom", "duster"] else CleaningThings.build(kind)
		studio.add_child(piece)
		var tall := 0.56 if kind in ["bag", "vacuum"] else 0.98
		camera.rotation_degrees = Vector3(-18, 24, 0)
		camera.position = Vector3(0.05, tall * 0.47, 0) + camera.basis.z * 5.0
		camera.size = tall * 1.15
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		if not is_inside_tree():
			return
		_pictures[kind] = ImageTexture.create_from_image(studio.get_texture().get_image())
		piece.free()
	studio.queue_free()
	_show()
