extends "res://tools/girl_studio.gd"
## Four of the player's gowns side by side, from the front and the back.
## godot --path . --fixed-fps 12 --script res://tools/dress_looks.gd -- <folder>


func _initialize() -> void:
	root.msaa_3d = Viewport.MSAA_4X
	_studio()
	var cam := Camera3D.new()
	root.add_child(cam)
	await process_frame
	cam.position = Vector3(0, 2.6, 13)
	cam.look_at(Vector3(0, 0.62, 0))
	cam.fov = 11.0
	var girls: Array[Estela] = []
	for i in 4:
		var girl := Estela.new()
		root.add_child(girl)
		girls.append(girl)
		girl.position.x = (i - 1.5) * 1.9
		var gown := Gown.new()
		girl.add_child(gown)
		gown.wear(girl, [{}, {"skirt": "bell", "cloth": 2, "trim": 1, "bow": 1, "crown": 1},
			{"skirt": "slim", "cloth": 3, "trim": 3, "bow": 2, "crown": 2}, {"skirt": "bell", "cloth": 1, "trim": 2, "bow": 0, "crown": 0}][i])
	for side: String in ["front", "back"]:
		for girl in girls:
			girl.rotation.y = PI * 0.8 if side == "front" else -PI * 0.25
		# Let them settle without drawing. This needs --fixed-fps.
		RenderingServer.render_loop_enabled = false
		for i in 12:
			await process_frame
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/looks_%s.png" % side)
	quit()
