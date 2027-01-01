extends SceneTree
## Her plain body from the four sides of her turnaround, at the drawing's own scale.
## godot --path . --resolution 800x670 --fixed-fps 24 --script res://tools/turnaround.gd -- <folder> [mood]
## tools/turnaround_board.py puts them under the drawing.

const PX := 0.00155 * 1.28
## Her turn in degrees, then how far along the middle of the picture is.
const VIEWS := {"side": [-80.0, 400.0], "front": [0.0, 392.0], "back": [180.0, 392.0], "three-quarter": [-35.0, 392.0]}
const LENS := 14.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	root.msaa_3d = Viewport.MSAA_4X
	root.scaling_3d_scale = 2.0
	load("res://tools/girl_studio.gd").light(root)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	cam.fov = LENS
	await process_frame
	var girl := Estela.new()
	girl.posing = true
	girl.gown = false
	root.add_child(girl)
	girl.face.mood = args[1] if args.size() > 1 else "delighted"
	RenderingServer.render_loop_enabled = false # Needs --fixed-fps.
	for view: String in VIEWS:
		var turn := deg_to_rad(VIEWS[view][0])
		var middle := Vector3(0, 301 * PX, (VIEWS[view][1] - 392.0) * PX)
		var far := 335 * PX / tan(deg_to_rad(LENS / 2.0))
		cam.position = middle + Vector3(0, 0, -far).rotated(Vector3.RIGHT, deg_to_rad(4.0)).rotated(Vector3.UP, -turn)
		cam.look_at(middle)
		girl.face.watching = cam.position + Vector3(0, 0, -3)
		for i in 20: await process_frame
		RenderingServer.render_loop_enabled = true
		for i in 3: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/turn-%s.png" % [args[0], view])
		RenderingServer.render_loop_enabled = false
	quit()
