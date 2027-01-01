extends SceneTree
## The background crowd close up: every shape (across) in every outfit (down).
## godot --path . --resolution 1200x900 --fixed-fps 24 --script res://tools/crowd_sheet.gd -- <file.png> [turn] [act number] [close]

func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	root.msaa_3d = Viewport.MSAA_4X
	load("res://tools/girl_studio.gd").light(root)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	RenderingServer.render_loop_enabled = false # Needs --fixed-fps.
	await process_frame
	var act := int(words[2]) if words.size() > 2 else 0
	var turn := Basis(Vector3.UP, deg_to_rad(float(words[1]) if words.size() > 1 else 0.0))
	var close := words.has("close")
	var random := RandomNumberGenerator.new()
	for row in CrowdPuppet.OUTFITS:
		var crowd := Crowd.new()
		root.add_child(crowd)
		crowd._prepare()
		for shape in CrowdPuppet.SHAPES.size():
			var one := MultiMesh.new()
			one.transform_format = MultiMesh.TRANSFORM_3D
			one.use_custom_data = true
			one.mesh = Crowd._cast[shape][row]
			one.instance_count = 1
			one.set_instance_transform(0, Transform3D(turn, Vector3((shape - 2.5) * 0.82, -row * 1.42, 0)))
			var style := (shape % 4) if row == 1 else (shape % 2 if row == 0 else 0)
			one.set_instance_custom_data(0, Color(shape * 5 + row, CrowdPuppet.Act.GASP, (shape + row * 3) % 10 + 10 * (row + 1) + 100 * style, act))
			var node := MultiMeshInstance3D.new()
			node.multimesh = one
			node.material_override = crowd._material(shape)
			node.material_override.set_shader_parameter(&"interest", Vector3(0.4, -1.5, -8))
			root.add_child(node)
			if row == 0:
				print(CrowdPuppet.SHAPES[shape].name, " ", one.mesh.surface_get_array_index_len(0) / 3, " triangles")
	var middle := Vector3(0, -1.62, 0)
	cam.fov = 16.0
	cam.position = middle + Vector3(0, 1.6, -21.0)
	if close:
		middle = Vector3(float(words[4]) if words.size() > 4 else 0.0, -0.66, 0)
		cam.position = middle + Vector3(0, 0.8, -12.0)
	cam.look_at(middle)
	for i in 6: await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(words[0])
	quit()
