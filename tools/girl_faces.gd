extends SceneTree
## One birthday girl from four sides, then the eight faces on her sheet.
## godot --path . --resolution 480x480 --fixed-fps 24 --script res://tools/girl_faces.gd -- <class file> <folder> [turn of the faces]
## tools/kin_board.py puts them under the drawings.

const VIEWS := [-78.0, 0.0, 180.0, -30.0]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	root.msaa_3d = Viewport.MSAA_4X
	load("res://tools/girl_studio.gd").light(root)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	await process_frame
	var she = load("res://scripts/%s.gd" % args[0]).new()
	she.posing = true
	she.set("composed", true)
	root.add_child(she)
	RenderingServer.render_loop_enabled = false # Needs --fixed-fps.
	for i in 30: await process_frame
	var board := Image.create(480 * 4, 480 * 3, false, Image.FORMAT_RGB8)
	var tall: float = she.eyes[0].global_position.y * 1.14
	var at := 0
	cam.fov = 17.0
	for view: float in VIEWS:
		var middle := Vector3(0, tall * 0.49, 0.02)
		cam.position = middle + Vector3(0, 0.25, -tall * 4.3).rotated(Vector3.UP, -deg_to_rad(view))
		cam.look_at(middle)
		at = await _shoot(board, at)
	cam.fov = 14.0
	var middle: Vector3 = (she.eyes[0].global_position + she.eyes[1].global_position) / 2.0 + Vector3(0, -0.07, 0)
	var turned := deg_to_rad(float(args[2]) if args.size() > 2 else 30.0)
	cam.position = middle + Vector3(0, 0.10, -3.2).rotated(Vector3.UP, turned)
	cam.look_at(middle)
	for look: Dictionary in she.LOOKS:
		she.face.mood = look.mood
		she.face.hold = look.get("hold", {})
		at = await _shoot(board, at)
	board.save_png(args[1] + "/%s.png" % args[0])
	quit()


func _shoot(board: Image, at: int) -> int:
	for i in 24: await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 2: await process_frame
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	RenderingServer.render_loop_enabled = false
	shot.convert(Image.FORMAT_RGB8)
	board.blit_rect(shot, Rect2i(0, 0, 480, 480), Vector2i(at % 4 * 480, at / 4 * 480))
	return at + 1
