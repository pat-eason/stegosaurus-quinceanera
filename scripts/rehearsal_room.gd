class_name RehearsalRoom
extends Node3D
## Plan the party by dragging guests onto tiles, then watch it play out.

signal show_finished(mishaps: Array[StringName])

enum State { PLANNING, PLAYING }

const START := Vector3(-0.5, 0, 3.3)
const LINES := {
	&"snoring": "Tío is snoring right in Abuela's ear.",
	&"tio_far": "Tío can't admire his cake from all the way over there.",
	&"cake_eaten": "The cousins spotted the cake. There is no more cake.",
	&"cousins_loose": "Nobody is minding the cousins!",
	&"cousins_bonked": "Estela's tail sent the cousins flying.",
	&"abuela_bonked": "Estela's tail got Abuela. Abuela is not amused.",
	&"abuela_cannot_see": "Abuela couldn't see the twirl.",
}
## Whose wish each mishap breaks.
const UPSETS := {
	&"snoring": [&"abuela", &"tio"], &"tio_far": [&"tio"], &"cake_eaten": [&"cake"],
	&"cousins_loose": [&"cousins"], &"cousins_bonked": [&"cousins"],
	&"abuela_bonked": [&"abuela"], &"abuela_cannot_see": [&"abuela"],
}

var state := State.PLANNING
## Piece name to tile, only for pieces in the room.
var plan := {}
var guests := {}
var estela: Estela
var camera: Camera3D
var hud: Hud

var _history: Array[Dictionary] = []
var _dragging: StringName = &""
var _drag_from := Vector2i(-1, -1)
var _highlight: MeshInstance3D
var _tilt: ColorRect
var _tilt_material: ShaderMaterial
var _focus := Vector2.ZERO # Middle and half height of the sharp band.
var _confetti: CPUParticles3D


func _ready() -> void:
	Felt.clear()
	_build_light()
	add_child(PlaySet.new())
	estela = Estela.new()
	estela.position = START
	add_child(estela)
	for piece in RoomRules.PIECES:
		var guest := Guest.create(piece)
		guest.position = _tray_spot(piece)
		guest.rotation.y = PI
		add_child(guest)
		guests[piece] = guest
	_build_highlight()
	_build_confetti()
	_build_tilt_shift()
	hud = Hud.new()
	add_child(hud)
	hud.play_pressed.connect(play)
	hud.undo_pressed.connect(undo)
	hud.reset_pressed.connect(reset)
	hud.tilt_toggled.connect(set_tilt_shift)
	hud.fuzz_changed.connect(Felt.set_fuzz)
	hud.pace_changed.connect(func(poses: int) -> void: Pace.poses_per_second = poses)
	get_viewport().size_changed.connect(frame_room)
	frame_room()
	_refresh()


func _process(delta: float) -> void:
	_focus_tilt_shift(delta)
	_aim_eyes()


## While planning, the whole floor stays sharp. During the show the sharp band
## narrows and follows Estela.
func _focus_tilt_shift(delta: float) -> void:
	var view := get_viewport().get_visible_rect().size
	var top := camera.unproject_position(Vector3(0, 0.55, -2.0)).y / view.y
	var bottom := camera.unproject_position(Vector3(0, 0, 2.0)).y / view.y
	var want := Vector2((top + bottom) / 2, (bottom - top) / 2)
	if state == State.PLAYING:
		var spot := estela.position + Vector3(0, 0.45, 0)
		spot.z = minf(spot.z, 1.6)
		want = Vector2(camera.unproject_position(spot).y / view.y, 0.17)
	_focus = want if _focus == Vector2.ZERO else _focus.lerp(want, 1.0 - exp(-3.0 * delta))
	_tilt_material.set_shader_parameter(&"focus", _focus.x)
	_tilt_material.set_shader_parameter(&"sharp_half_height", _focus.y)


func _unhandled_input(event: InputEvent) -> void:
	if state != State.PLANNING:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pick_up(event.position)
		elif _dragging != &"":
			_put_down(event.position)
	elif event is InputEventMouseMotion and _dragging != &"":
		_drag(event.position)


# --- Planning ---------------------------------------------------------------

## Puts a piece on a tile, swapping with whoever is there. False if it can't go.
func place(piece: StringName, cell: Vector2i) -> bool:
	if not RoomRules.can_place(piece, cell):
		return false
	_remember()
	var from: Variant = plan.get(piece)
	for other: StringName in plan.keys():
		if other != piece and plan[other] == cell:
			if from != null and RoomRules.can_place(other, from):
				plan[other] = from
			else:
				plan.erase(other)
	plan[piece] = cell
	_refresh()
	return true


func undo() -> void:
	if state == State.PLANNING and not _history.is_empty():
		plan = _history.pop_back()
		_refresh()


func reset() -> void:
	if state == State.PLANNING and not plan.is_empty():
		_remember()
		plan = {}
		_refresh()


func _remember() -> void:
	_history.append(plan.duplicate())


func _refresh() -> void:
	for piece: StringName in guests:
		var guest: Guest = guests[piece]
		var spot := _spot(piece)
		if not guest.position.is_equal_approx(spot):
			var tween := guest.create_tween()
			tween.tween_property(guest, "position", spot, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			tween.tween_callback(guest.boing)
	_show_moods()
	hud.mark({})
	hud.set_playing(state == State.PLAYING, plan.size() == RoomRules.PIECES.size(), not _history.is_empty())


## Guests react to where they stand as soon as anything moves.
func _show_moods() -> void:
	for piece: StringName in guests:
		var guest: Guest = guests[piece]
		if not plan.has(piece):
			guest.feel(Puppet.Mood.WAITING)
			continue
		var trouble := &""
		match piece:
			&"abuela":
				if not RoomRules.can_see(plan[piece], RoomRules.TWIRL, plan):
					trouble = &"twirl"
			&"cousins":
				if plan.has(&"cake") and RoomRules.can_see(plan[piece], plan[&"cake"], plan):
					trouble = &"cake"
			&"tio":
				if plan.has(&"abuela") and RoomRules.beside(plan[piece], plan[&"abuela"]):
					trouble = &"abuela"
		if trouble == &"":
			guest.feel(Puppet.Mood.MET)
		else:
			guest.feel(Puppet.Mood.UNMET, PlaySet.tile_center(plan.get(trouble, RoomRules.TWIRL)))


func _spot(piece: StringName) -> Vector3:
	return PlaySet.tile_center(plan[piece]) if plan.has(piece) else _tray_spot(piece)


func _tray_spot(piece: StringName) -> Vector3:
	return Vector3(-3.15, -0.28, -1.65 + RoomRules.PIECES.find(piece) * 1.15)


func _floor_point(screen: Vector2) -> Vector3:
	var from := camera.project_ray_origin(screen)
	var along := camera.project_ray_normal(screen)
	return from - along * (from.y / along.y)


func _pick_up(screen: Vector2) -> void:
	# Grab by how close the finger is to the guest's middle, which is generous.
	var best := 62.0 * get_viewport().get_visible_rect().size.y / 720.0
	for piece: StringName in guests:
		var middle := camera.unproject_position(guests[piece].position + Vector3(0, 0.38, 0))
		if middle.distance_to(screen) < best:
			best = middle.distance_to(screen)
			_dragging = piece
	if _dragging == &"":
		return
	_drag_from = plan.get(_dragging, Vector2i(-1, -1))
	guests[_dragging].boing(2.5)
	guests[_dragging].carried = true
	hud.say("")
	hud.mark({})
	_drag(screen)


func _drag(screen: Vector2) -> void:
	var point := _floor_point(screen)
	guests[_dragging].position = Vector3(point.x, 0.4, point.z + 0.25)
	var cell := PlaySet.tile_at(point)
	_highlight.visible = RoomRules.in_room(cell)
	_highlight.position = PlaySet.tile_center(cell) + Vector3(0, 0.02, 0)
	var ok := RoomRules.can_place(_dragging, cell)
	(_highlight.material_override as StandardMaterial3D).albedo_color = Color(0.35, 0.75, 0.45, 0.6) if ok else Color(0.85, 0.25, 0.25, 0.5)


func _put_down(screen: Vector2) -> void:
	var piece := _dragging
	var cell := PlaySet.tile_at(_floor_point(screen))
	guests[piece].carried = false
	_dragging = &""
	_highlight.visible = false
	if cell == _drag_from:
		_refresh()
	elif RoomRules.in_room(cell):
		if not place(piece, cell):
			hud.say("Keep the gold tiles clear for Estela." if cell in RoomRules.PATH
				else "The cake table only fits against the right wall.")
			_refresh()
	elif plan.has(piece):
		_remember()
		plan.erase(piece)
		_refresh()
	else:
		_refresh()


# --- The show ---------------------------------------------------------------

## Acts out the plan. The same plan always goes the same way.
func play() -> void:
	if state == State.PLAYING or plan.size() < RoomRules.PIECES.size():
		return
	state = State.PLAYING
	hud.say("")
	_refresh()
	var found := RoomRules.mishaps(plan)
	for piece: StringName in guests:
		_face(guests[piece], PlaySet.tile_center(RoomRules.TWIRL))

	if &"snoring" in found:
		guests[&"tio"].asleep = true
		guests[&"abuela"].boing(4.0)
		await _tell(&"snoring")
	if &"tio_far" in found:
		guests[&"tio"].sulking = true
		await _tell(&"tio_far")
	if &"cake_eaten" in found:
		await _eat_cake()
	if &"cousins_loose" in found:
		guests[&"cousins"].running = true
		await _tell(&"cousins_loose")

	await _enter()
	await _twirl(found)
	if &"abuela_cannot_see" in found:
		for i in 3:
			await _hop(guests[&"abuela"], guests[&"abuela"].position, 0.45, 0.3)
		await _tell(&"abuela_cannot_see")
	if found.is_empty():
		await _celebrate()
	else:
		hud.say("Good rehearsal! Move a few things and try again." if found.size() < 3
			else "What a rehearsal! Let's never speak of it.")
		await _wait(1.6)
	await _go_home()
	state = State.PLANNING
	_refresh()
	hud.mark(_results(found))
	show_finished.emit(found)


func _results(found: Array[StringName]) -> Dictionary:
	var results := {}
	for piece in RoomRules.PIECES:
		results[piece] = true
	for mishap in found:
		for piece: StringName in UPSETS[mishap]:
			results[piece] = false
	return results


func _tell(mishap: StringName) -> void:
	hud.say(LINES[mishap])
	await _wait(2.0)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _face(node: Node3D, point: Vector3) -> void:
	var away := point - node.position
	# Turn toward the point, but keep some face toward the player.
	var angle := atan2(-away.x, -away.z)
	node.create_tween().tween_property(node, "rotation:y", lerp_angle(PI, angle, 0.6), 0.3)


func _hop(node: Node3D, to: Vector3, height: float, seconds: float) -> void:
	var from := node.position
	var tween := node.create_tween()
	tween.tween_method(func(t: float) -> void:
		node.position = from.lerp(to, t) + Vector3(0, sin(t * PI) * height, 0), 0.0, 1.0, seconds)
	await tween.finished
	if node is Guest:
		node.boing()


func _eat_cake() -> void:
	var cousins: Guest = guests[&"cousins"]
	var cake: Guest = guests[&"cake"]
	cousins.running = true
	var tween := cousins.create_tween()
	var beside := cake.position + (cousins.position - cake.position).normalized() * 0.55
	tween.tween_property(cousins, "position", beside, 0.7).set_trans(Tween.TRANS_QUAD)
	await tween.finished
	for i in 3:
		cake.boing()
		await _wait(0.18)
	cake.get_eaten()
	await _tell(&"cake_eaten")
	cousins.running = false


func _enter() -> void:
	hud.say("")
	estela.rotation.y = 0.0
	var tween := estela.create_tween()
	tween.tween_property(estela, "position", PlaySet.tile_center(RoomRules.TWIRL), 2.6)
	await tween.finished
	await _wait(0.4)


func _twirl(found: Array[StringName]) -> void:
	# The tail points at +Z and swings round toward +X. Guests in the way are
	# hit as it passes them.
	var due: Array = []
	for hit: Array in [[&"cousins", &"cousins_bonked"], [&"abuela", &"abuela_bonked"]]:
		if hit[1] in found:
			var offset: Vector2i = plan[hit[0]] - RoomRules.TWIRL
			due.append([fposmod(atan2(offset.x, offset.y), TAU), hit[0], hit[1]])
	if RoomRules.in_tail_sweep(plan[&"tio"]): # Armor: he only wobbles.
		var offset: Vector2i = plan[&"tio"] - RoomRules.TWIRL
		due.append([fposmod(atan2(offset.x, offset.y), TAU), &"tio", &""])
	var told: Array[StringName] = []
	var tween := estela.create_tween()
	tween.tween_method(func(angle: float) -> void:
		estela.rotation.y = angle
		estela.tail_swing = -0.22 * sin(clampf(angle / (TAU * 2.0 + PI), 0.0, 1.0) * PI)
		for hit: Array in due.duplicate():
			if angle >= hit[0]:
				due.erase(hit)
				_bonk(hit[1])
				if hit[2] != &"":
					told.append(hit[2]),
		0.0, TAU * 2.0 + PI, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	estela.tail_swing = 0.0
	await _wait(0.7) # Let everything settle and flop.
	for mishap in told:
		await _tell(mishap)


func _bonk(piece: StringName) -> void:
	var guest: Guest = guests[piece]
	if piece == &"tio":
		guest.boing(3.0)
		return
	guest.running = false
	guest.feel(Puppet.Mood.LIMP)
	var home := guest.position
	var tumble := guest.create_tween()
	tumble.tween_property(guest, "rotation:x", -TAU, 0.9)
	tumble.tween_callback(func() -> void:
		guest.rotation.x = 0.0
		_show_moods())
	_hop(guest, home, 1.5, 0.9)


func _celebrate() -> void:
	hud.say("The twirl was perfect. Abuela is crying happy tears!")
	_confetti.restart()
	estela.cheering = true
	for guest: Guest in guests.values():
		guest.dancing = true
	await _wait(5.0)


func _go_home() -> void:
	estela.cheering = false
	for guest: Guest in guests.values():
		guest.calm()
		guest.create_tween().tween_property(guest, "rotation:y", PI, 0.3)
	var tween := estela.create_tween()
	tween.tween_property(estela, "position", START, 1.6)
	await tween.finished
	tween = estela.create_tween()
	tween.tween_property(estela, "rotation:y", TAU * 3.0, 0.4)
	await tween.finished
	estela.rotation.y = 0.0


## Eyes show the rules: guests look at what they can see or want.
func _aim_eyes() -> void:
	var cake: Vector3 = guests[&"cake"].global_position + Vector3(0, 0.5, 0)
	var twirl := estela.global_position + Vector3(0, 0.9, 0)
	if state == State.PLANNING:
		twirl = PlaySet.tile_center(RoomRules.TWIRL) + Vector3(0, 0.5, 0)
	var abuela: Guest = guests[&"abuela"]
	guests[&"tio"].look_at_point(Vector3.INF if guests[&"tio"].asleep else cake)
	var viewed: bool = plan.has(&"abuela") and RoomRules.can_see(plan[&"abuela"], RoomRules.TWIRL, plan)
	abuela.look_at_point(twirl if viewed else camera.global_position)
	var tempted: bool = plan.has(&"cousins") and plan.has(&"cake") and RoomRules.can_see(plan[&"cousins"], plan[&"cake"], plan)
	guests[&"cousins"].look_at_point(cake if tempted else abuela.global_position + Vector3(0, 0.6, 0))
	estela.look_at_point(camera.global_position if estela.cheering else Vector3.INF)


# --- Scenery ----------------------------------------------------------------

func _build_light() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -38, 0)
	sun.light_color = Color("ffe9cc")
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	sun.shadow_blur = 1.4
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("caa27c")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("d9d3e6")
	environment.ambient_light_energy = 0.30
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	camera = Camera3D.new()
	camera.far = 80.0
	add_child(camera)


func set_tilt_shift(on: bool) -> void:
	_tilt.visible = on


## Fits the room and the waiting guests beside the panel on any screen shape.
func frame_room() -> void:
	var view := get_viewport().get_visible_rect().size
	var free := 1.0 - hud.panel_share()
	camera.fov = 17.0 # A long lens from far away flattens the room like a photo of a toy.
	var half := tan(deg_to_rad(camera.fov / 2.0))
	var aspect := view.x / view.y
	var distance := maxf(5.65 / (2.0 * half), 6.5 / (2.0 * half * aspect * free))
	var turn := Basis.from_euler(Vector3(deg_to_rad(-43), deg_to_rad(-7), 0))
	var middle := Vector3(-0.55, 0.15, 0.25)
	var shift := (1.0 - free) * half * aspect * distance
	camera.transform = Transform3D(turn, middle + turn.z * distance + turn.x * shift)


func _build_tilt_shift() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5 # Above the 3D room, below the controls, so text stays sharp.
	add_child(layer)
	_tilt_material = ShaderMaterial.new()
	_tilt_material.shader = preload("res://shaders/tilt_shift.gdshader")
	_tilt = ColorRect.new()
	_tilt.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tilt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tilt.material = _tilt_material
	layer.add_child(_tilt)


func _build_highlight() -> void:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_highlight = Felt.add(self, Felt.box(Vector3(0.94, 0.02, 0.94)), mat)
	_highlight.visible = false


func _build_confetti() -> void:
	_confetti = CPUParticles3D.new()
	_confetti.emitting = false
	_confetti.one_shot = true
	_confetti.amount = 160
	_confetti.lifetime = 4.0
	_confetti.explosiveness = 0.8
	_confetti.position = Vector3(0, 2.6, 0)
	_confetti.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_confetti.emission_box_extents = Vector3(1.8, 0.4, 1.8)
	_confetti.gravity = Vector3(0, -1.0, 0)
	_confetti.spread = 180.0
	_confetti.initial_velocity_max = 0.6
	_confetti.angular_velocity_max = 300.0
	_confetti.particle_flag_rotate_y = true
	_confetti.mesh = Felt.box(Vector3(0.07, 0.01, 0.07))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_confetti.material_override = mat
	var colors := Gradient.new()
	colors.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	colors.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75])
	colors.colors = PackedColorArray([Color("e8788a"), Color("f2b63f"), Color("58b3b0"), Color("8a6bb8")])
	_confetti.color_initial_ramp = colors
	add_child(_confetti)
