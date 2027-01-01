extends SceneTree
## One relative from the four sides of their sheet, then eight faces.
## godot --path . --resolution 640x640 --fixed-fps 24 --script res://tools/kin_sheet.gd -- <class file> <folder> [turn of the faces]
## tools/kin_board.py puts them under the drawings.

const VIEWS := {"side": -78.0, "front": 0.0, "back": 180.0, "three-quarter": -30.0}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	root.msaa_3d = Viewport.MSAA_4X
	root.scaling_3d_scale = 2.0
	load("res://tools/girl_studio.gd").light(root)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	cam.fov = 17.0
	await process_frame
	var who: Kin = Cousin.create(int(args[0].right(1))) if args[0].begins_with("cousin") else load("res://scripts/%s.gd" % args[0]).new()
	who.posing = true
	root.add_child(who)
	RenderingServer.render_loop_enabled = false # Needs --fixed-fps.
	if who is Cousin:
		who.scale = Vector3.ONE
	for i in 30: await process_frame
	var board := Image.create(640 * 4, 640 * 3, false, Image.FORMAT_RGB8)
	var at := 0
	for view: String in VIEWS:
		var middle := Vector3(0, 0.60, 0.05)
		cam.position = middle + Vector3(0, 0.25, -4.6).rotated(Vector3.UP, -deg_to_rad(VIEWS[view]))
		cam.look_at(middle)
		at = await _shoot(board, at)
	cam.fov = 14.0
	var turned := deg_to_rad(float(args[2]) if args.size() > 2 else 24.0)
	var middle := (who.eyes[0].global_position + who.eyes[1].global_position) / 2.0 + Vector3(0, -0.07, 0)
	cam.position = middle + Vector3(0, 0.08, -2.6).rotated(Vector3.UP, turned)
	cam.look_at(middle)
	for look: Dictionary in who.LOOKS:
		who.face.mood = look.mood
		who.face.hold = look.get("hold", {})
		who.weeping = look.get("tears", false)
		at = await _shoot(board, at)
	board.save_png(args[1] + "/%s.png" % args[0])
	quit()


func _shoot(board: Image, at: int) -> int:
	for i in 24: await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	RenderingServer.render_loop_enabled = false
	shot.convert(Image.FORMAT_RGB8)
	board.blit_rect(shot, Rect2i(0, 0, 640, 640), Vector2i(at % 4 * 640, at / 4 * 640))
	return at + 1
