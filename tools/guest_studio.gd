extends "res://tools/girl_studio.gd"
## Studio pictures of guests: front, turned, side and back in a row, for each name.
## godot --path . --fixed-fps 12 --script res://tools/guest_studio.gd -- <folder> <names...>


func _initialize() -> void:
	root.msaa_3d = Viewport.MSAA_4X
	root.scaling_3d_scale = 1.5
	_studio()
	var cam := Camera3D.new()
	root.add_child(cam)
	await process_frame
	var args := OS.get_cmdline_user_args()
	for kind in args.slice(1):
		var row: Array[Puppet] = []
		for i in 4:
			var guest: Puppet = Cousin.create(int(kind.right(1))) if kind.begins_with("cousin") else load("res://scripts/%s.gd" % kind).new()
			root.add_child(guest)
			guest.position = Vector3((i - 1.5) * 0.78, 0, 0)
			guest.rotation.y = [PI, PI * 0.78, PI / 2.0, -PI * 0.15][i]
			guest.look_at_point(Vector3(guest.position.x, 0.9, 6))
			row.append(guest)
		var small := kind.begins_with("cousin") or kind == "pepita"
		cam.position = Vector3(0, 1.3, 7.5)
		cam.look_at(Vector3(0, 0.36 if small else 0.56, 0))
		cam.fov = 11.5
		RenderingServer.render_loop_enabled = false # Let them settle. This needs --fixed-fps.
		for i in 16:
			await process_frame
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [args[0], kind])
		for guest in row:
			guest.free()
	quit()
