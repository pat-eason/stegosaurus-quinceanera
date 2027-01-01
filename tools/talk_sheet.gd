extends SceneTree
## Everybody's mouth on every sound, then their angriest brows.
## godot --path . --resolution 400x400 --fixed-fps 24 --script res://tools/talk_sheet.gd -- <class file or cousinN> <file.png> <turn> [mood while talking]

const SOUNDS := [" ", "m", "f", "e", "a", "o", "u", "s"]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	root.msaa_3d = Viewport.MSAA_4X
	load("res://tools/girl_studio.gd").light(root)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	cam.fov = 13.0
	await process_frame
	var who = Cousin.create(int(args[0].right(1))) if args[0].begins_with("cousin") else load("res://scripts/%s.gd" % args[0]).new()
	who.posing = true
	root.add_child(who)
	RenderingServer.render_loop_enabled = false # Needs --fixed-fps.
	if who is Cousin:
		who.scale = Vector3.ONE
	for i in 30: await process_frame
	var middle: Vector3 = (who.eyes[0].global_position + who.eyes[1].global_position) / 2.0 + Vector3(0, -0.06, 0)
	var turned := deg_to_rad(float(args[2]))
	var board := Image.create(1600, 1200, false, Image.FORMAT_RGB8)
	for i in 12:
		who.face.mood = StringName(args[3]) if args.size() > 3 else &"rest"
		if i < 8:
			who.face._speech.assign(range(99).map(func(_n: int) -> String: return SOUNDS[i]))
			who.face._spoken = 0.0
			who.face._voice = 11.0
		else:
			who.face._speech.clear()
			who.face.mood = &"cross"
		var angle: float = [0.0, turned, -1.2, 0.0][i - 8] if i >= 8 else turned
		who.face.hold = {"inner": -0.4, "up": -0.3} if i == 11 else {}
		cam.position = middle + Vector3(0, 0.06, -2.5).rotated(Vector3.UP, angle)
		cam.look_at(middle)
		for k in 20: await process_frame
		RenderingServer.render_loop_enabled = true
		for k in 2: await process_frame
		await RenderingServer.frame_post_draw
		var shot := root.get_texture().get_image()
		RenderingServer.render_loop_enabled = false
		shot.convert(Image.FORMAT_RGB8)
		board.blit_rect(shot, Rect2i(0, 0, 400, 400), Vector2i(i % 4 * 400, i / 4 * 400))
	board.save_png(args[1])
	quit()
