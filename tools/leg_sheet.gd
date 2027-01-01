extends SceneTree
## Legs at their limits: a full step, a deep crouch, hips dropped 0.12, a fall and a kick, from the front and the side.
## godot --path . --resolution 400x400 --fixed-fps 24 --script res://tools/leg_sheet.gd -- <class file or cousinN> <file.png>

const TESTS := [
	{}, # Standing.
	{"hips": Vector3(0, -0.02, 0), "feet": [Vector3(0, 0, 0.15), Vector3(0, 0.0, -0.17)], "toes": [-0.5, 0.35]},
	{"hips": Vector3(0, -0.03, 0), "feet": [Vector3.ZERO, Vector3(0, 0.11, -0.09)], "toes": [0.0, 0.2]},
	{"hips": Vector3(0, -0.08, 0.02), "feet": [Vector3.ZERO, Vector3.ZERO], "toes": [0.0, 0.0]},
	{"hips": Vector3(0, -0.12, 0.03), "feet": [Vector3(-0.03, 0, 0), Vector3(0.03, 0, 0)], "toes": [0.0, 0.0]},
	{"hips": Vector3(0, -0.14, 0.10), "lean": 0.5, "feet": [Vector3(0, 0.05, -0.14), Vector3(0.05, 0.14, -0.20)], "toes": [0.8, 1.2]},
]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	root.msaa_3d = Viewport.MSAA_4X
	load("res://tools/girl_studio.gd").light(root)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	cam.fov = 15.0
	await process_frame
	var who = Cousin.create(int(args[0].right(1))) if args[0].begins_with("cousin") else load("res://scripts/%s.gd" % args[0]).new()
	who.posing = true
	root.add_child(who)
	RenderingServer.render_loop_enabled = false # Needs --fixed-fps.
	for i in 20: await process_frame
	var board := Image.create(400 * TESTS.size(), 800, false, Image.FORMAT_RGB8)
	for n in TESTS.size():
		var test: Dictionary = TESTS[n]
		who.shift("hips", test.get("hips", Vector3.ZERO))
		if test.has("feet"):
			for i in 2:
				who.step([-1, 1][i], test.feet[i], Vector3(test.toes[i], 0, 0))
		for view in 2:
			cam.position = Vector3(0, 0.34, 0) + Vector3(0, 0.12, -3.4).rotated(Vector3.UP, [0.35, 1.45][view])
			cam.look_at(Vector3(0, 0.34, 0))
			for k in 8:
				who.turn("hips", Vector3(test.get("lean", 0.0), 0, 0))
				await process_frame
			RenderingServer.render_loop_enabled = true
			for k in 2: await process_frame
			await RenderingServer.frame_post_draw
			var shot := root.get_texture().get_image()
			RenderingServer.render_loop_enabled = false
			shot.convert(Image.FORMAT_RGB8)
			board.blit_rect(shot, Rect2i(0, 0, 400, 400), Vector2i(400 * n, 400 * view))
	board.save_png(args[1])
	quit()
