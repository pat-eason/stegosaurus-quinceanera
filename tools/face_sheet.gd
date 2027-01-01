extends SceneTree
## A sheet of faces: every mood, then every sound.
## godot --path . --fixed-fps 24 --script res://tools/face_sheet.gd -- <name> <picture> [turn in degrees] [detail]


func _initialize():
	var args := OS.get_cmdline_user_args()
	var studio: Object = load("res://tools/girl_studio.gd")
	root.msaa_3d = Viewport.MSAA_4X
	var stage := Node3D.new()
	root.add_child(stage)
	studio.light(root)
	var girl: BirthdayGirl = load("res://scripts/%s.gd" % args[0]).new()
	girl.posing = true
	stage.add_child(girl)
	girl.rotation.y = PI + deg_to_rad(float(args[2]) if args.size() > 2 else 28.0)
	var cam := Camera3D.new()
	stage.add_child(cam)
	cam.current = true
	cam.fov = 15.0
	await process_frame
	var middle := (girl.eyes[0].global_position + girl.eyes[1].global_position) / 2.0
	cam.position = middle + Vector3(0, 0.02, 2.35)
	cam.look_at(middle + Vector3(0, -0.055, 0))
	var face: FaceRig = girl.face
	var shots: Array[Image] = []
	for mood: StringName in FaceRig.MOODS:
		face.mood = mood
		shots.append(await _shoot())
	face.mood = &"rest"
	for sound: String in ["m", "f", "e", "a", "o", "u"]:
		var set_: Dictionary = FaceRig.SOUNDS[sound].duplicate()
		face.hold = set_
		shots.append(await _shoot())
	if args.size() > 3 and args[3] == "detail":
		# Add the small consonant and check both brow folds and both
		# closed lids head-on. Keep the original sixteen poses in order.
		face.hold = FaceRig.SOUNDS["s"].duplicate()
		shots.append(await _shoot())
		face.hold = {}
		girl.rotation.y = PI
		await process_frame
		middle = (girl.eyes[0].global_position + girl.eyes[1].global_position) / 2.0
		cam.position = middle + Vector3(0, 0.02, 2.35)
		cam.look_at(middle + Vector3(0, -0.055, 0))
		for mood: StringName in [&"apologetic", &"cross", &"laughing"]:
			face.mood = mood
			shots.append(await _shoot())
	var wide := shots[0].get_width()
	var tall := shots[0].get_height()
	var sheet := Image.create(wide * 4, tall * ceili(shots.size() / 4.0), false, shots[0].get_format())
	for i in shots.size():
		sheet.blit_rect(shots[i], Rect2i(0, 0, wide, tall), Vector2i(i % 4 * wide, i / 4 * tall))
	sheet.save_png(args[1])
	quit()


func _shoot() -> Image:
	RenderingServer.render_loop_enabled = false # Needs --fixed-fps.
	for i in 30: await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()
