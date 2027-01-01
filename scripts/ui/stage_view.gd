class_name StageView
extends Control
## The window onto the craft table: the whole screen, or a felt frame beside a tray. Owns the 3D world, the
## camera and the tilt-shift, and turns screen points into points on the table.

const FRAME := 13.0
const LENS := 17.0 # A long lens from far away flattens the set like a photo of a toy.

var camera := Camera3D.new()
var world := Node3D.new()
var film: Film
var _portrait := CameraAttributesPractical.new()
var light := StageLight.new()
var _glide: Tween
var activity: Activity:
	set(value):
		activity = value
		zoom = 1.0 # Nobody inherits the last activity's close-up.
		pan = Vector2.ZERO
		explore.reset()
		feel.lift()

var explore := Explore.new(self)
var feel := Feel.new()
## Where the camera is before anybody looks around.
var home := Transform3D.IDENTITY:
	set(value):
		home = value
		place_camera()
## Where the mouse, finger or highlight is over the picture, or INF.
var hand := Vector2.INF
var _fingers := {}
var _two := false # Two fingers are down, or just were.
var _turning := Vector2.INF
var _dragged := 0.0
var _port := SubViewport.new()
var _tilt := ColorRect.new()
var _tilt_look := ShaderMaterial.new()
var _focus := Vector3.ZERO
var _tags := {}
var _sharp := 0.42
var _frame := Control.new()
## Off when the play set fills the screen.
var framed := true
## Room to keep clear for notches and floating buttons: left, top, right, bottom.
var inset := Vector4.ZERO
## Leans in on part of the picture without moving the camera, like cropping a
## photo, so nothing slides behind anything else. Pan is in pictures, from -0.5
## to 0.5 across and up.
var zoom := 1.0:
	set(value):
		zoom = value
		_crop()
var pan := Vector2.ZERO:
	set(value):
		var most := (1.0 - 1.0 / maxf(zoom, 1.0)) / 2.0
		pan = value.clamp(-Vector2.ONE * most, Vector2.ONE * most)
		_crop()


func _init() -> void:
	focus_mode = FOCUS_ALL
	accessibility_name = "Craft table"
	_port.own_world_3d = true
	_port.msaa_3d = Viewport.MSAA_2X
	_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_port.gui_disable_input = true
	add_child(_port)
	_port.add_child(world)
	world.add_child(camera)
	camera.fov = LENS
	camera.far = 90.0
	world.add_child(light)
	var layer := CanvasLayer.new()
	_port.add_child(layer)
	_tilt_look.shader = preload("res://shaders/tilt_shift.gdshader")
	_tilt.material = _tilt_look
	_tilt.mouse_filter = MOUSE_FILTER_IGNORE
	_tilt.set_anchors_preset(PRESET_FULL_RECT)
	layer.add_child(_tilt)
	film = Film.new(camera, _tilt)
	film.light = light
	world.add_child(film)
	add_child(Steady.new(_port, light))
	add_child(explore)
	feel.view = self
	add_child(feel)
	mouse_exited.connect(func() -> void: hand = Vector2.INF)
	_frame.mouse_filter = MOUSE_FILTER_IGNORE
	_frame.texture_repeat = TEXTURE_REPEAT_ENABLED
	_frame.z_index = 1
	_frame.set_anchors_preset(PRESET_FULL_RECT)
	add_child(_frame)
	_frame.draw.connect(_draw_frame)
	focus_entered.connect(_frame.queue_redraw)
	focus_exited.connect(_frame.queue_redraw)
	Controls.device_changed.connect(_frame.queue_redraw)
	resized.connect(_fit)


func refresh() -> void:
	_tilt.visible = Party.settings.tilt or film.rolling
	_fit()
	queue_redraw()
	_frame.queue_redraw()


## Renders at the screen's real sharpness, up to a limit that phones can afford.
func _fit() -> void:
	var sharp := get_viewport().get_screen_transform().get_scale().x if is_inside_tree() else 1.0
	var tallest := 1000.0 if OS.has_feature("mobile") else 1600.0
	sharp = minf(sharp, tallest / maxf(size.y, 1.0))
	_port.size = Vector2i((size * sharp).max(Vector2.ONE * 16.0))
	frame(0.0)
	queue_redraw()
	_frame.queue_redraw()


## A portrait lens: whoever is talking is sharp and the room behind is not.
func _open_lens() -> void:
	if film.rolling:
		return
	var on: bool = activity.depth > 0.0 and Party.settings.tilt
	camera.attributes = _portrait if on else null
	if not on:
		return
	var away := (_focus - camera.position).dot(-camera.basis.z)
	_portrait.dof_blur_far_enabled = true
	_portrait.dof_blur_far_distance = away + 0.6
	_portrait.dof_blur_far_transition = 1.6
	_portrait.dof_blur_amount = 0.16 * activity.depth


func _crop() -> void:
	if zoom <= 1.001:
		camera.set_perspective(LENS, 0.05, 90.0)
		return
	const NEAR := 1.0
	var tall := 2.0 * NEAR * tan(deg_to_rad(LENS / 2.0))
	camera.set_frustum(tall / zoom, Vector2(pan.x * tall * size.x / maxf(size.y, 1.0), pan.y * tall), NEAR, 90.0)


## The picture as it is now, for the scrapbook.
func photo() -> Image:
	if DisplayServer.get_name() == "headless":
		return null
	return _port.get_texture().get_image()


func _process(delta: float) -> void:
	queue_redraw()
	if not activity:
		return
	light.reach(camera, activity.middle, maxf(activity.area().size.x, activity.area().size.y))
	_focus = _focus.lerp(explore.looking_at() if explore.away() else activity.focus_point(), 1.0 - exp(-4.0 * delta))
	_tilt_look.set_shader_parameter(&"focus", camera.unproject_position(_focus).y / _port.size.y)
	_sharp = lerpf(_sharp, activity.sharp, 1.0 - exp(-4.0 * delta))
	_tilt_look.set_shader_parameter(&"sharp_half_height", _sharp + (zoom - 1.0) * 0.5) # Up close, work anywhere on screen.
	_open_lens()
	for tag: FeltPatch in _tags:
		var spot := to_screen(_tags[tag])
		tag.position = (spot - Vector2(tag.size.x / 2.0, tag.size.y)).round()


## Points the camera so the activity's area fills the window on any screen shape.
func frame(seconds := 0.6) -> void:
	if not activity or size.y < 1.0 or film.rolling:
		return
	var area := activity.area()
	var half := tan(deg_to_rad(LENS / 2.0))
	var clear := (size - Vector2(inset.x + inset.z, inset.y + inset.w)).max(Vector2.ONE * 50.0)
	var distance := maxf(area.size.y / clear.y, area.size.x / clear.x) * size.y / (2.0 * half)
	var turn := Basis.from_euler(Vector3(deg_to_rad(activity.pitch), deg_to_rad(activity.turned), 0))
	var per_pixel := 2.0 * half * distance / size.y
	var aside := Vector2(inset.z - inset.x, inset.y - inset.w) / 2.0 * per_pixel
	var place := Transform3D(turn, activity.middle + turn.z * distance + turn.x * aside.x + turn.y * aside.y)
	if _glide: # One from the last activity must not drag the camera back.
		_glide.kill()
	if seconds <= 0.0 or Party.settings.calm:
		home = place
	else:
		_glide = create_tween()
		_glide.tween_property(self, "home", place, seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func place_camera() -> void:
	if not film.rolling:
		camera.transform = explore.placed()


func to_screen(point: Vector3) -> Vector2:
	return camera.unproject_position(point) * size.y / _port.size.y


## Where a screen point touches a level surface, in the world.
func to_table(point: Vector2, height := 0.0) -> Vector3:
	var sight := ray(point)
	var from: Vector3 = sight[0]
	var along: Vector3 = sight[1]
	return from - along * ((from.y - height) / along.y)


## The line of sight through a screen point, as [where it starts, its direction].
func ray(point: Vector2) -> Array:
	# Worked out here because the camera's own rays ignore zoom and pan.
	var up := tan(deg_to_rad(LENS / 2.0))
	var across := (point / size - Vector2(0.5, 0.5)) * 2.0 * Vector2(size.x / size.y, -1.0) * up / zoom
	across += pan * 2.0 * Vector2(size.x / size.y, 1.0) * up
	return [camera.global_position, (camera.global_basis * Vector3(across.x, across.y, -1.0)).normalized()]


## Hangs a small felt label over a point in the world.
func tag(text: String, at: Vector3, cloth := &"milk") -> FeltPatch:
	var patch := FeltPatch.soft(cloth)
	patch.lift = 1.0
	patch.padding = Vector4(14, 3, 14, 5) if Cloth.compact else Vector4(18, 5, 18, 7)
	patch.fill(Cloth.label(text, &"small", Cloth.on(cloth)))
	add_child(patch)
	_tags[patch] = at
	return patch


func move_tag(patch: FeltPatch, at: Vector3) -> void:
	_tags[patch] = at


func untag(patch: FeltPatch) -> void:
	_tags.erase(patch)
	patch.queue_free()


func clear_tags() -> void:
	for patch: FeltPatch in _tags.keys():
		untag(patch)


func _gui_input(event: InputEvent) -> void:
	if not activity:
		return
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		_fingered(event)
		return
	if event is InputEventMouse:
		if _two and event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		hand = event.position
	if explore.allowed() and _looked(event):
		accept_event()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if event.pressed:
			activity.game.carry_on()
			activity.press(event.position)
		else:
			activity.release(event.position)
			if event.device == InputEvent.DEVICE_ID_EMULATION:
				hand = Vector2.INF # A lifted finger isn't anywhere.
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		accept_event()
		activity.game.carry_on()
		activity.ask_about(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		accept_event()
		activity.wheel(1.0 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1.0)
	elif event is InputEventPanGesture:
		accept_event()
		activity.wheel(event.delta.y)
	elif event is InputEventMouseMotion:
		activity.drag(event.position)


## The wheel and a pinch come closer, the right button turns when it's dragged,
## and the middle one slides. A right click without a drag still asks.
func _looked(event: InputEvent) -> bool:
	if event is InputEventMagnifyGesture:
		explore.zoom_by(event.factor, event.position)
	elif event is InputEventPanGesture:
		explore.zoom_by(exp(-event.delta.y * 0.06), event.position)
	elif event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if event.pressed:
			explore.zoom_by(1.16 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.16, event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		if event.pressed:
			_turning = event.position
			_dragged = 0.0
		elif _turning != Vector2.INF:
			_turning = Vector2.INF
			if _dragged < 7.0:
				activity.game.carry_on()
				activity.ask_about(event.position)
	elif event is InputEventMouseMotion and _turning != Vector2.INF and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		var was := _dragged
		_dragged += event.relative.length()
		if _dragged >= 7.0:
			if was < 7.0:
				activity.let_go()
			explore.turn_by(-event.relative.x * 0.2, -event.relative.y * 0.1)
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
		explore.pan_by(event.relative)
	else:
		return false
	return true


## Two fingers pinch, slide and twist the whole set, and whatever the first one
## had started is let go.
func _fingered(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_fingers[event.index] = event.position
			if _fingers.size() == 2 and explore.allowed():
				_two = true
				hand = Vector2.INF
				activity.let_go()
		else:
			_fingers.erase(event.index)
			if _fingers.is_empty():
				_two = false
		return
	var was := _fingers.duplicate()
	_fingers[event.index] = event.position
	if not _two or was.size() != 2 or _fingers.size() != 2 or not explore.allowed():
		return
	var keys := _fingers.keys()
	var before: Vector2 = was[keys[1]] - was[keys[0]]
	var after: Vector2 = _fingers[keys[1]] - _fingers[keys[0]]
	var middle: Vector2 = (_fingers[keys[0]] + _fingers[keys[1]]) / 2.0
	explore.pan_by(middle - (was[keys[0]] + was[keys[1]]) / 2.0)
	if minf(before.length(), after.length()) > 20.0:
		explore.zoom_by(after.length() / before.length(), middle)
		explore.turn_by(rad_to_deg(before.angle_to(after)))


func _draw() -> void:
	draw_texture_rect(_port.get_texture(), Rect2(Vector2.ZERO, size), false)


## A ring of rosa felt with cross stitches, over the edges of the picture.
func _draw_frame() -> void:
	if not framed or size.x < 40.0:
		return
	var outer := FeltShape.new(size + Vector2.ONE * FRAME * 1.3, 34.0)
	var inner := FeltShape.new(size - Vector2.ONE * FRAME * 0.7, 20.0)
	var shift_out := -Vector2.ONE * FRAME * 0.65
	var shift_in := Vector2.ONE * FRAME * 0.35
	const STEPS := 220
	var points := PackedVector2Array()
	var grain := PackedVector2Array()
	for i in STEPS:
		var wobble := 1.1 * sin(i * 0.61) + 0.7 * sin(i * 1.7)
		var a := outer.at(i * outer.length / STEPS)
		# Match by direction so the ring's corners don't twist.
		var b := inner.at(_matching(outer, inner, i * outer.length / STEPS))
		points.append(a[0] + shift_out + a[1] * wobble)
		points.append(b[0] + shift_in + b[1] * wobble * 0.5)
	for point in points:
		grain.append(point / 190.0)
	var triangles := PackedInt32Array()
	for i in STEPS:
		var a := i * 2
		var b := (i * 2 + 2) % points.size()
		triangles.append_array([a, a + 1, b, a + 1, b + 1, b])
	var item := _frame.get_canvas_item()
	var ink := Cloth.color(&"ink")
	var ring := PackedVector2Array()
	for i in STEPS + 1:
		ring.append(points[(i % STEPS) * 2 + 1])
	_frame.draw_set_transform(Vector2(0, 4))
	_frame.draw_polyline(ring, Color(ink, 0.45), 7.0, true) # The frame's own shadow on the picture.
	_frame.draw_set_transform(Vector2.ZERO)
	RenderingServer.canvas_item_add_triangle_array(item, triangles, points, [Cloth.color(&"rosa")])
	if Party.settings.clear:
		_frame.draw_polyline(ring, ink, 2.5, true)
	else:
		RenderingServer.canvas_item_add_triangle_array(item, triangles, points, [Color.WHITE], grain,
			PackedInt32Array(), PackedFloat32Array(), Cloth.TILE.get_rid())
	var middle := FeltShape.new(size + Vector2.ONE * FRAME * 0.25, 27.0)
	var seam := middle.stitches(&"running", 0.0, 15, false)
	_frame.draw_set_transform(-Vector2.ONE * FRAME * 0.125)
	_frame.draw_multiline(seam, Color(Cloth.color(&"milk"), 0.5), 2.2)
	_frame.draw_set_transform(Vector2.ZERO)
	if has_focus() and Controls.steers():
		var edge := FeltShape.new(size + Vector2.ONE * FRAME * 1.9, 38.0).outline(&"cut", 3)
		edge.append(edge[0])
		_frame.draw_set_transform(-Vector2.ONE * FRAME * 0.95)
		_frame.draw_polyline(edge, ink, 4.0, true)
		_frame.draw_set_transform(Vector2.ZERO)


## The distance along one rounded rectangle that lines up with another's.
func _matching(from: FeltShape, to: FeltShape, along: float) -> float:
	var lengths: Array = []
	for shape: FeltShape in [from, to]:
		var across := shape.width - 2.0 * shape.radius
		var down := shape.height - 2.0 * shape.radius
		var bend := PI * shape.radius / 2.0
		lengths.append([across, bend, down, bend, across, bend, down, bend])
	var s := along
	var done := 0.0
	for i in 8:
		if s <= lengths[0][i]:
			return done + lengths[1][i] * s / lengths[0][i]
		s -= lengths[0][i]
		done += lengths[1][i]
	return done
