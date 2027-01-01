extends SceneTree
## Pictures and checks of one finished character. tools/make_character.py runs it and lays the pictures beside the drawings.
## godot --path . --resolution 400x400 --fixed-fps 24 --script res://tools/character_sheet.gd -- <name> <folder> <looks|talk|move>

const SOUNDS := [" ", "m", "f", "e", "a", "o", "u", "s"]
const N := 400
## Hips down, then each foot: how far, and how much the toes lift.
const STEPS := [[Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, 0.0], [Vector3(0, -0.02, 0), Vector3(0, 0, 0.15), Vector3(0, 0, -0.17), 0.35], [Vector3(0, -0.03, 0), Vector3.ZERO, Vector3(0, 0.11, -0.09), 0.2], [Vector3(0, -0.11, 0.03), Vector3.ZERO, Vector3.ZERO, 0.0]]

var _who: Relative
var _name := ""
var _cam := Camera3D.new()
var _board: Image
var _at := 0
var _wide := 4
var _bad: Array[String] = []


static func make(name_: String) -> Relative:
	if name_.begins_with("cousin"):
		return Cousin.create(int(name_.right(1)))
	if ResourceLoader.exists("res://scripts/%s.gd" % name_):
		return load("res://scripts/%s.gd" % name_).new()
	return Character.create(name_)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	root.msaa_3d = Viewport.MSAA_4X
	load("res://tools/girl_studio.gd").light(root)
	root.add_child(_cam)
	_cam.current = true
	await process_frame
	_name = args[0]
	_who = make(args[0])
	_who.set("posing", true)
	root.add_child(_who)
	RenderingServer.render_loop_enabled = false # Needs --fixed-fps.
	for i in 24: await process_frame
	await call("_" + args[2])
	_board.save_png("%s/%s-%s.png" % [args[1], args[0], args[2]])
	for line in _bad:
		print("PROBLEM ", line)
	print("CHECKED ", args[2])
	quit()


func _check(good: bool, problem: String) -> void:
	if not good and problem not in _bad:
		_bad.append(problem)


func _eyes() -> Vector3:
	return (_who.eyes[0].global_position + _who.eyes[1].global_position) / 2.0


func _looks() -> void:
	_board = Image.create(N * 4, N * 3, false, Image.FORMAT_RGB8)
	var bones := _who.skeleton
	for need: String in ["hips", "chest", "head", "jaw", "brow_in_l", "lid_l", "under_l"]:
		_check(bones.find_bone(need) >= 0, "there is no %s joint" % need)
	var shapes := {}
	var heavy := 0
	for body in bones.find_children("*", "MeshInstance3D", true, false):
		for i in body.get_blend_shape_count():
			shapes[String(body.mesh.get_blend_shape_name(i))] = true
		for i in body.mesh.get_surface_count():
			heavy += (body.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 if body.mesh is ArrayMesh else 0
	for need: String in ["smile_l", "frown_r", "round_o", "pucker", "press", "jaw", "cheek_l", "raise"]:
		_check(need in shapes, "the face has no %s shape" % need)
	print("TRIANGLES ", heavy)
	var room := _room()
	_cam.fov = 17.0
	for view: float in [-78.0, 0.0, 180.0, -30.0]:
		var middle := Vector3(0, room.y * 0.49, room.z)
		_cam.position = middle + Vector3(0, 0.25, -room.x).rotated(Vector3.UP, -deg_to_rad(view))
		_cam.look_at(middle)
		await _shoot()
	var looks: Array = _who.get("LOOKS") if _who.get("LOOKS") else []
	while looks.size() < 8:
		looks = looks + [{"mood": [&"rest", &"happy", &"embarrassed", &"hopeful", &"delighted", &"startled", &"sad", &"cross"][looks.size()]}]
	_face_to(float(OS.get_environment("FACES_TURN")) if OS.has_environment("FACES_TURN") else 30.0)
	for look: Dictionary in looks.slice(0, 8):
		_who.face.mood = look.mood
		_who.face.hold = look.get("hold", {})
		_who.face.watching = Vector3.INF if _who.face.moods[look.mood].has("look") else _cam.global_position # Looking at you, as she is drawn.
		await _shoot()


## How far back the camera goes to see all of her, how tall she is and where her middle is, front to back.
func _room() -> Vector3:
	var all := AABB()
	for body in _who.skeleton.find_children("*", "MeshInstance3D", true, false):
		if body.visible and body.skin:
			var low := Vector3.INF
			var high := -Vector3.INF
			for i in body.mesh.get_surface_count():
				for at: Vector3 in body.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
					low = low.min(at)
					high = high.max(at)
			all = all.merge(AABB(low, high - low)) if all.size else AABB(low, high - low)
	return Vector3(maxf(all.size.y, all.size.z) * 1.12 / (2.0 * tan(deg_to_rad(8.5))), all.end.y, all.get_center().z)


func _face_to(turned: float) -> void:
	var size := _who.eyes[0].global_position.distance_to(_who.eyes[1].global_position) # Heads come in all sizes.
	var far := maxf(size * 21.0, 1.9)
	var drop := size * 0.35
	var notes := "res://models/%s/%s.json" % [_name, _name]
	if ResourceLoader.exists(notes) and load(notes).data.has("head"):
		var head: float = load(notes).data.head
		far = head * 5.4
		drop = head * 0.20
	var middle := _eyes() + Vector3(0, -drop, 0)
	_cam.fov = 14.0
	_cam.position = middle + Vector3(0, 0.08, -far).rotated(Vector3.UP, deg_to_rad(turned))
	_cam.look_at(middle)


func _talk() -> void:
	_board = Image.create(N * 4, N * 3, false, Image.FORMAT_RGB8)
	_face_to(22.0)
	for i in 8:
		var rig: FaceRig = _who.face
		rig._speech.assign(range(99).map(func(_n: int) -> String: return SOUNDS[i]))
		rig._spoken = 0.0
		rig._voice = 11.0
		await _shoot()
	_who.face._speech.clear()
	_who.face.mood = &"cross"
	for turned: float in [0.0, 24.0, -70.0]:
		_face_to(turned)
		await _shoot()
	for side in 2: # Angry brows stay out of the eyes.
		var eye := _who.eyes[side]
		var bone_name: String = ["brow_in_l", "brow_in_r"][side]
		var brow := (_who.skeleton.global_transform * _who.skeleton.get_bone_global_pose(_who.skeleton.find_bone(bone_name))).origin
		_check(brow.distance_to(eye.global_position) > eye.radius * 1.0, "an angry brow goes into an eye")
	_who.face.mood = &"rest"
	_face_to(22.0)
	_cam.position.y -= 0.9 # From below, where a shallow chin gives itself away.
	_cam.look_at(_eyes() + Vector3(0, -0.06, 0))
	await _shoot()


func _move() -> void:
	_board = Image.create(N * 4, N * 2, false, Image.FORMAT_RGB8)
	var fours: bool = _who.get("on_fours") == true
	var bones := _who.skeleton
	var kind := "foot%d" if bones.find_bone("leg1") >= 0 else ""
	for other: String in ["leg%d_3", "leg%d_2", "back%d_2"]: # The girls' legs, which their own scripts move.
		if kind == "" and bones.find_bone(other % 1) >= 0:
			kind = other
	_check(kind != "", "the legs have no leg, knee and foot joints")
	var tall := maxf(_eyes().y, 0.7)
	var room := _room()
	_cam.fov = 17.0
	for view in 2:
		for step: Array in STEPS:
			var middle := Vector3(0, room.y * 0.49, room.z)
			_cam.position = middle + Vector3(0, 0.15, -room.x).rotated(Vector3.UP, [0.4, 1.4][view])
			_cam.look_at(middle)
			if kind != "" and _who is Kin:
				_who.shift("hips", step[0] * tall)
				_who.step(-1, step[1] * tall, Vector3(-step[3], 0, 0))
				_who.step(1, step[2] * tall, Vector3(step[3], 0, 0))
				if fours: # Front legs go corner to corner with the back ones.
					_who.step(1, step[1] * tall, Vector3(-step[3], 0, 0), true)
					_who.step(-1, step[2] * tall, Vector3(step[3], 0, 0), true)
			await _shoot()
			for i in bones.get_bone_count():
				_check(bones.get_bone_global_pose(i).is_finite(), "the %s joint breaks in a step" % bones.get_bone_name(i))
	var low := INF
	for side: int in [-1, 1]:
		if kind != "":
			low = minf(low, bones.get_bone_global_rest(bones.find_bone(kind % side)).origin.y)
	_check(low > 0.0 and low < tall * 0.35, "the feet aren't near the floor")


func _shoot() -> void:
	for i in 20: await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 2: await process_frame
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	RenderingServer.render_loop_enabled = false
	shot.convert(Image.FORMAT_RGB8)
	_board.blit_rect(shot, Rect2i(0, 0, N, N), Vector2i(_at % _wide * N, _at / _wide * N))
	_at += 1
